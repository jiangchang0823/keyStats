"""
数据库迁移脚本 - 删除 stats_timeseries 表中的 cumulative_* 字段

这个迁移脚本用于清理旧的设计，删除冗余的 cumulative 字段。
新设计中，所有字段都直接存储累计值。

运行方式：
python -m app.migrations.remove_cumulative_fields
"""

import asyncio
from sqlalchemy import text

from app.database import engine


async def remove_cumulative_fields():
    """删除 cumulative_* 字段"""

    # 检查字段是否存在，如果存在则删除
    check_and_drop_sql = """
    DO $$
    BEGIN
        -- 删除 cumulative_key_presses 字段
        IF EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'stats_timeseries'
            AND column_name = 'cumulative_key_presses'
        ) THEN
            ALTER TABLE stats_timeseries DROP COLUMN cumulative_key_presses;
            RAISE NOTICE 'Dropped column: cumulative_key_presses';
        END IF;

        -- 删除 cumulative_left_clicks 字段
        IF EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'stats_timeseries'
            AND column_name = 'cumulative_left_clicks'
        ) THEN
            ALTER TABLE stats_timeseries DROP COLUMN cumulative_left_clicks;
            RAISE NOTICE 'Dropped column: cumulative_left_clicks';
        END IF;

        -- 删除 cumulative_right_clicks 字段
        IF EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'stats_timeseries'
            AND column_name = 'cumulative_right_clicks'
        ) THEN
            ALTER TABLE stats_timeseries DROP COLUMN cumulative_right_clicks;
            RAISE NOTICE 'Dropped column: cumulative_right_clicks';
        END IF;

        -- 删除 cumulative_mouse_distance 字段
        IF EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'stats_timeseries'
            AND column_name = 'cumulative_mouse_distance'
        ) THEN
            ALTER TABLE stats_timeseries DROP COLUMN cumulative_mouse_distance;
            RAISE NOTICE 'Dropped column: cumulative_mouse_distance';
        END IF;

        -- 删除 cumulative_scroll_distance 字段
        IF EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'stats_timeseries'
            AND column_name = 'cumulative_scroll_distance'
        ) THEN
            ALTER TABLE stats_timeseries DROP COLUMN cumulative_scroll_distance;
            RAISE NOTICE 'Dropped column: cumulative_scroll_distance';
        END IF;
    END $$;
    """

    async with engine.begin() as conn:
        print("📝 Removing cumulative_* fields from stats_timeseries table...")
        await conn.execute(text(check_and_drop_sql))
        print("✅ Migration completed successfully")

    print("\n🎉 Cumulative fields removed!")
    print("ℹ️  Note: All fields now store cumulative values directly.")


async def rollback_add_cumulative_fields():
    """回滚：重新添加 cumulative_* 字段"""

    add_columns_sql = """
    DO $$
    BEGIN
        -- 添加 cumulative_key_presses 字段
        IF NOT EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'stats_timeseries'
            AND column_name = 'cumulative_key_presses'
        ) THEN
            ALTER TABLE stats_timeseries ADD COLUMN cumulative_key_presses INTEGER DEFAULT 0;
            RAISE NOTICE 'Added column: cumulative_key_presses';
        END IF;

        -- 添加 cumulative_left_clicks 字段
        IF NOT EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'stats_timeseries'
            AND column_name = 'cumulative_left_clicks'
        ) THEN
            ALTER TABLE stats_timeseries ADD COLUMN cumulative_left_clicks INTEGER DEFAULT 0;
            RAISE NOTICE 'Added column: cumulative_left_clicks';
        END IF;

        -- 添加 cumulative_right_clicks 字段
        IF NOT EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'stats_timeseries'
            AND column_name = 'cumulative_right_clicks'
        ) THEN
            ALTER TABLE stats_timeseries ADD COLUMN cumulative_right_clicks INTEGER DEFAULT 0;
            RAISE NOTICE 'Added column: cumulative_right_clicks';
        END IF;

        -- 添加 cumulative_mouse_distance 字段
        IF NOT EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'stats_timeseries'
            AND column_name = 'cumulative_mouse_distance'
        ) THEN
            ALTER TABLE stats_timeseries ADD COLUMN cumulative_mouse_distance DOUBLE PRECISION DEFAULT 0;
            RAISE NOTICE 'Added column: cumulative_mouse_distance';
        END IF;

        -- 添加 cumulative_scroll_distance 字段
        IF NOT EXISTS (
            SELECT 1 FROM information_schema.columns
            WHERE table_name = 'stats_timeseries'
            AND column_name = 'cumulative_scroll_distance'
        ) THEN
            ALTER TABLE stats_timeseries ADD COLUMN cumulative_scroll_distance DOUBLE PRECISION DEFAULT 0;
            RAISE NOTICE 'Added column: cumulative_scroll_distance';
        END IF;
    END $$;
    """

    async with engine.begin() as conn:
        print("🔄 Rolling back: Adding cumulative_* fields...")
        await conn.execute(text(add_columns_sql))
        print("✅ Rollback completed successfully")


if __name__ == "__main__":
    import sys

    if len(sys.argv) > 1 and sys.argv[1] == "rollback":
        print("⚠️  Rolling back migration...")
        asyncio.run(rollback_add_cumulative_fields())
    else:
        print("🚀 Running migration...")
        asyncio.run(remove_cumulative_fields())
