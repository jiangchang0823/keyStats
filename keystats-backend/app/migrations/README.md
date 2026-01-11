# 数据库迁移说明

## 迁移历史

### 1. create_timeseries_table.py
创建 `stats_timeseries` 时序数据表。

**运行方式：**
```bash
python -m app.migrations.create_timeseries_table
```

**回滚：**
```bash
python -m app.migrations.create_timeseries_table rollback
```

---

### 2. remove_cumulative_fields.py
删除 `stats_timeseries` 表中的 `cumulative_*` 冗余字段。

**背景：**
- 旧设计：同时存储累计值（cumulative_*）和增量值
- 新设计：只存储累计值，简化数据模型

**运行方式：**
```bash
python -m app.migrations.remove_cumulative_fields
```

**回滚：**
```bash
python -m app.migrations.remove_cumulative_fields rollback
```

---

## 数据模型说明

### 当前设计（简化后）

`stats_timeseries` 表存储**累计值**（当天从0开始的累计值）：

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| user_id | INTEGER | 用户ID |
| timestamp | TIMESTAMP | 时间戳 |
| key_presses | INTEGER | 累计按键次数 |
| left_clicks | INTEGER | 累计左键点击次数 |
| right_clicks | INTEGER | 累计右键点击次数 |
| mouse_distance | DOUBLE PRECISION | 累计鼠标移动距离（像素） |
| scroll_distance | DOUBLE PRECISION | 累计滚动距离（像素） |
| created_at | TIMESTAMP | 创建时间 |

### 数据流

1. **客户端**：每5秒上传一次累计值
   - 例如：`2, 5, 9, 10, 15, 18, 19, 34`

2. **后端存储**：直接存储累计值到 `stats_timeseries` 表

3. **查询展示**：
   - **秒级粒度**：直接返回原始数据
   - **分钟/小时粒度**：使用 `MAX()` 聚合，取每个时间段的最大值（即该时间段结束时的累计值）

### 查询示例

```sql
-- 查询某用户最近10分钟的数据（按分钟聚合）
SELECT
    date_trunc('minute', timestamp) as timestamp,
    MAX(key_presses) as key_presses,
    MAX(left_clicks) as left_clicks,
    MAX(right_clicks) as right_clicks,
    MAX(mouse_distance) as mouse_distance,
    MAX(scroll_distance) as scroll_distance
FROM stats_timeseries
WHERE user_id = 1
  AND timestamp >= NOW() - INTERVAL '10 minutes'
  AND timestamp < NOW()
GROUP BY date_trunc('minute', timestamp)
ORDER BY timestamp;
```

### 为什么使用 MAX() 而不是 SUM()？

因为存储的是**累计值**（单调递增），所以：
- `MAX()` = 该时间段结束时的累计值 ✅
- `SUM()` = 把累计值加起来（错误）❌

**示例：**

原始数据（5秒粒度）：
```
10:00:05 → 2
10:00:10 → 5
10:00:15 → 9
10:00:20 → 10
```

按分钟聚合：
- `MAX(left_clicks)` = 10 ✅ 正确（10:00这一分钟结束时的累计值）
- `SUM(left_clicks)` = 26 ❌ 错误（把累计值加起来了）

---

## 运行所有迁移

如果是全新数据库，按顺序运行：

```bash
# 1. 创建时序表
python -m app.migrations.create_timeseries_table

# 2. 删除 cumulative 字段（如果表已存在且有这些字段）
python -m app.migrations.remove_cumulative_fields
```

---

## 注意事项

1. **数据兼容性**：如果已有旧数据（包含 cumulative 字段），运行迁移脚本会删除这些字段，但不会影响主字段的数据。

2. **客户端无需修改**：客户端已经在上传累计值，无需改动。

3. **每日重置**：累计值在每天0点重置为0（由客户端控制）。

4. **时区处理**：建议使用 UTC 时间存储，前端展示时转换为本地时区。
