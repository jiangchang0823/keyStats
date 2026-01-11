# 时序数据功能使用指南

## 概述

时序数据功能支持秒级、分钟级、小时级的数据查询和展示，适用于实时监控和详细分析场景。

## 数据模型

### 表：stats_timeseries

存储高精度时间序列数据（**累计值** - 当天从0开始的累计值）。

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| user_id | INTEGER | 用户 ID（外键） |
| timestamp | TIMESTAMP | 精确时间戳 |
| key_presses | INTEGER | 累计按键次数 |
| left_clicks | INTEGER | 累计左键点击 |
| right_clicks | INTEGER | 累计右键点击 |
| mouse_distance | FLOAT | 累计鼠标移动距离（像素） |
| scroll_distance | FLOAT | 累计滚动距离（像素） |
| created_at | TIMESTAMP | 创建时间 |

**索引**:
- `idx_timeseries_user_time`: (user_id, timestamp) - 优化查询性能

### 数据特性

- **累计值存储**：每条记录存储的是从当天0点开始的累计值
- **单调递增**：同一天内的数值单调递增
- **每日重置**：每天0点累计值重置为0（由客户端控制）
- **高频更新**：客户端每5秒上传一次累计值

**示例数据流**：
```
时间戳          key_presses (累计值)
10:00:05  →  2
10:00:10  →  5
10:00:15  →  9
10:00:20  →  10
10:00:25  →  15
```

## 部署步骤

### 新环境部署（从0开始）

```bash
cd keystats-backend
docker-compose up -d
```

数据库表会自动创建，无需手动运行迁移脚本。

### 已有环境升级

如果是已有数据库需要添加时序表功能：

```bash
cd keystats-backend

# 创建表
python -m app.migrations.create_timeseries_table

# 如需回滚
python -m app.migrations.create_timeseries_table rollback
```

## API 使用

### 1. 数据上传（已自动集成）

现有的 `/api/v1/stats/upload` 端点已自动支持时序数据写入。

**重要**：客户端发送的是**累计值**（当天从0开始的累计值），不是增量值。

### 2. 查询时序数据

**端点**: `GET /api/v1/timeseries/{user_id}/timeseries`

**参数**:
- `user_id`: 用户 ID（路径参数）
- `start_time`: 开始时间（ISO 8601 格式）
- `end_time`: 结束时间（ISO 8601 格式）
- `granularity`: 时间粒度（可选，默认 `minute`）
  - `second`: 秒级（最多 1 小时范围）
  - `minute`: 分钟级（最多 24 小时范围）
  - `hour`: 小时级（最多 30 天范围）

**示例请求**:

```bash
# 查询最近 1 小时的分钟级数据
curl "http://localhost:8000/api/v1/timeseries/123/timeseries?start_time=2026-01-10T14:00:00&end_time=2026-01-10T15:00:00&granularity=minute"

# 查询今天的小时级数据
curl "http://localhost:8000/api/v1/timeseries/123/timeseries?start_time=2026-01-10T00:00:00&end_time=2026-01-10T23:59:59&granularity=hour"
```

**响应示例**:

```json
{
  "user_id": 123,
  "nickname": "张三",
  "start_time": "2026-01-10T14:00:00",
  "end_time": "2026-01-10T15:00:00",
  "granularity": "minute",
  "data_points": [
    {
      "timestamp": "2026-01-10T14:00:00",
      "key_presses": 45,
      "left_clicks": 12,
      "right_clicks": 3,
      "clicks": 15,
      "mouse_distance": 1250.5,
      "scroll_distance": 890.2
    },
    {
      "timestamp": "2026-01-10T14:01:00",
      "key_presses": 97,
      "left_clicks": 20,
      "right_clicks": 5,
      "clicks": 25,
      "mouse_distance": 2230.8,
      "scroll_distance": 1540.3
    }
  ]
}
```

**注意**：返回的数值是**累计值**（该时间段结束时的累计值），不是增量值。在上面的例子中：
- 14:00 这一分钟内，累计按键 45 次
- 14:01 这一分钟内，累计按键 97 次（从0点开始累计）

### 查询逻辑说明

由于存储的是累计值，查询时使用 `MAX()` 聚合函数：

```sql
-- 按分钟聚合查询
SELECT
    date_trunc('minute', timestamp) as timestamp,
    MAX(key_presses) as key_presses,
    MAX(left_clicks) as left_clicks,
    MAX(right_clicks) as right_clicks,
    MAX(mouse_distance) as mouse_distance,
    MAX(scroll_distance) as scroll_distance
FROM stats_timeseries
WHERE user_id = 123
  AND timestamp >= '2026-01-10 14:00:00'
  AND timestamp < '2026-01-10 15:00:00'
GROUP BY date_trunc('minute', timestamp)
ORDER BY timestamp;
```

**为什么使用 MAX() 而不是 SUM()？**

因为存储的是累计值（单调递增），所以：
- ✅ `MAX()` = 该时间段结束时的累计值（正确）
- ❌ `SUM()` = 把累计值加起来（错误）

**示例**：

原始数据（5秒粒度）：
```
10:00:05 → 2
10:00:10 → 5
10:00:15 → 9
10:00:20 → 10
```

按分钟聚合：
- `MAX(key_presses)` = 10 ✅（10:00 这一分钟结束时的累计值）
- `SUM(key_presses)` = 26 ❌（错误地把累计值加起来了）

## 数据维护

### 定期清理旧数据

为避免数据库无限增长，建议定期清理旧数据。

**手动清理**:

```bash
cd keystats-backend
python -m app.tasks.cleanup
```

**使用 cron 定时任务**:

```bash
# 每天凌晨 2 点清理 30 天前的数据
0 2 * * * cd /path/to/keystats-backend && python -m app.tasks.cleanup
```

**使用 APScheduler（推荐）**:

在 `app/main.py` 中添加：

```python
from apscheduler.schedulers.asyncio import AsyncIOScheduler
from app.tasks.cleanup import cleanup_old_timeseries_data

scheduler = AsyncIOScheduler()

@app.on_event("startup")
async def start_scheduler():
    # 每天凌晨 2 点执行清理
    scheduler.add_job(
        cleanup_old_timeseries_data,
        'cron',
        hour=2,
        minute=0,
        kwargs={'days_to_keep': 30}
    )
    scheduler.start()
```

### 查看数据统计

```bash
cd keystats-backend
python -m app.tasks.cleanup

# 输出示例：
# 📊 Timeseries Stats:
#    Total records: 1,234,567
#    Unique users: 1,000
#    Oldest record: 2026-01-01 00:00:00
#    Newest record: 2026-01-10 15:30:00
```

## 存储空间估算

### 单用户数据量

- 上传频率：每 5 秒一次
- 每天记录数：17,280 条
- 每条记录大小：约 60 字节
- 每天存储：约 1 MB

### 多用户数据量

| 用户数 | 保留天数 | 存储空间（含索引） |
|--------|---------|-------------------|
| 100 | 30 天 | ~3 GB |
| 1,000 | 30 天 | ~30 GB |
| 10,000 | 30 天 | ~300 GB |

## 性能优化建议

### 1. 查询优化

- 使用合适的时间粒度（避免查询过长时间范围的秒级数据）
- 利用复合索引 `(user_id, timestamp)`
- 考虑使用 Redis 缓存热点数据

### 2. 写入优化

- 批量插入（如果客户端支持）
- 使用连接池（已配置）
- 考虑异步写入（当前已是异步）

### 3. 分区表（可选）

如果数据量非常大（>1TB），可以考虑按月分区：

```sql
-- 转换为分区表
CREATE TABLE stats_timeseries_partitioned (
    LIKE stats_timeseries INCLUDING ALL
) PARTITION BY RANGE (timestamp);

-- 创建分区
CREATE TABLE stats_timeseries_2026_01 PARTITION OF stats_timeseries_partitioned
    FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');
```

## 故障排查

### 问题 1: 查询超时

**原因**: 时间范围过大或粒度过细

**解决**:
- 减小时间范围
- 使用更粗的粒度（如从 `second` 改为 `minute`）

### 问题 2: 存储空间不足

**原因**: 未定期清理旧数据

**解决**:
- 运行清理任务
- 减少数据保留天数
- 增加磁盘空间

### 问题 3: 写入性能下降

**原因**: 索引过多或数据量过大

**解决**:
- 检查索引是否合理
- 考虑分区表
- 升级硬件（SSD）

## 监控指标

建议监控以下指标：

1. **数据量**: 总记录数、增长速率
2. **查询性能**: 平均响应时间、慢查询
3. **存储空间**: 磁盘使用率
4. **写入速率**: 每秒插入数

## 后续优化方向

1. **物化视图**: 预聚合常用查询
2. **TimescaleDB**: 专业时序数据库扩展
3. **数据压缩**: 旧数据自动压缩
4. **冷热分离**: 热数据 SSD，冷数据 HDD
