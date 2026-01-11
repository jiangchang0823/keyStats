"""
数据清理任务

定期清理旧的时序数据，避免数据库无限增长。
建议使用 cron 或 APScheduler 定期执行。
"""

from datetime import datetime, timedelta
from sqlalchemy import delete
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import AsyncSessionLocal
from app.models.timeseries import StatsTimeseries


async def cleanup_old_timeseries_data(days_to_keep: int = 30):
    """
    删除指定天数之前的时序数据

    Args:
        days_to_keep: 保留最近多少天的数据，默认 30 天
    """
    cutoff_time = datetime.utcnow() - timedelta(days=days_to_keep)

    async with AsyncSessionLocal() as db:
        try:
            # 删除旧数据
            result = await db.execute(
                delete(StatsTimeseries).where(StatsTimeseries.timestamp < cutoff_time)
            )
            await db.commit()

            deleted_count = result.rowcount
            print(f"✅ Cleaned up {deleted_count} old timeseries records (older than {days_to_keep} days)")
            return deleted_count

        except Exception as e:
            await db.rollback()
            print(f"❌ Error cleaning up timeseries data: {e}")
            raise


async def get_timeseries_stats():
    """获取时序数据表的统计信息"""
    from sqlalchemy import func, select

    async with AsyncSessionLocal() as db:
        # 总记录数
        total_count = await db.scalar(
            select(func.count()).select_from(StatsTimeseries)
        )

        # 最早和最新的记录时间
        oldest = await db.scalar(
            select(func.min(StatsTimeseries.timestamp))
        )

        newest = await db.scalar(
            select(func.max(StatsTimeseries.timestamp))
        )

        # 用户数
        user_count = await db.scalar(
            select(func.count(func.distinct(StatsTimeseries.user_id)))
        )

        return {
            "total_records": total_count or 0,
            "oldest_record": oldest,
            "newest_record": newest,
            "unique_users": user_count or 0,
        }


# 使用示例
if __name__ == "__main__":
    import asyncio

    async def main():
        # 获取统计信息
        stats = await get_timeseries_stats()
        print(f"📊 Timeseries Stats:")
        print(f"   Total records: {stats['total_records']:,}")
        print(f"   Unique users: {stats['unique_users']}")
        print(f"   Oldest record: {stats['oldest_record']}")
        print(f"   Newest record: {stats['newest_record']}")

        # 清理 30 天前的数据
        deleted = await cleanup_old_timeseries_data(days_to_keep=30)
        print(f"\n🗑️  Deleted {deleted:,} old records")

    asyncio.run(main())
