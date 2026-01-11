"""
数据库迁移脚本 - 创建 stats_timeseries 表

运行方式：
python -m app.migrations.create_timeseries_table
"""

import asyncio
from sqlalchemy import text

from app.database import engine


async def create_timeseries_table():
    """创建时序数据表"""

    create_table_sql = """
    CREATE TABLE IF NOT EXISTS stats_timeseries (
        id BIGSERIAL PRIMARY KEY,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        timestamp TIMESTAMP NOT NULL,
        key_presses INTEGER DEFAULT 0,
        left_clicks INTEGER DEFAULT 0,
        right_clicks INTEGER DEFAULT 0,
        mouse_distance DOUBLE PRECISION DEFAULT 0,
        scroll_distance DOUBLE PRECISION DEFAULT 0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );
    """

    create_indexes_sql = [
        "CREATE INDEX IF NOT EXISTS idx_timeseries_user_time ON stats_timeseries(user_id, timestamp);",
        "CREATE INDEX IF NOT EXISTS idx_timeseries_timestamp ON stats_timeseries(timestamp);",
    ]

    async with engine.begin() as conn:
        print("📝 Creating stats_timeseries table...")
        await conn.execute(text(create_table_sql))
        print("✅ Table created successfully")

        print("\n📝 Creating indexes...")
        for idx_sql in create_indexes_sql:
            await conn.execute(text(idx_sql))
        print("✅ Indexes created successfully")

    print("\n🎉 Migration completed!")


async def rollback_timeseries_table():
    """回滚：删除时序数据表"""

    drop_table_sql = "DROP TABLE IF EXISTS stats_timeseries CASCADE;"

    async with engine.begin() as conn:
        print("🗑️  Dropping stats_timeseries table...")
        await conn.execute(text(drop_table_sql))
        print("✅ Table dropped successfully")


if __name__ == "__main__":
    import sys

    if len(sys.argv) > 1 and sys.argv[1] == "rollback":
        print("⚠️  Rolling back migration...")
        asyncio.run(rollback_timeseries_table())
    else:
        print("🚀 Running migration...")
        asyncio.run(create_timeseries_table())
