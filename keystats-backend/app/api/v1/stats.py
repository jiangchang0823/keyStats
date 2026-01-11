from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession
from datetime import datetime

from app.api.deps import get_db, get_redis
from app.models.user import User
from app.models.stats import DailyStats
from app.models.timeseries import StatsTimeseries
from app.schemas.stats import StatsUpload, StatsUploadResponse

router = APIRouter()


@router.post("/upload", response_model=StatsUploadResponse)
async def upload_stats(
    data: StatsUpload,
    db: AsyncSession = Depends(get_db),
    redis=Depends(get_redis),
):
    """Upload daily statistics (upsert operation) and timeseries data."""
    # Get user by device_id
    result = await db.execute(
        select(User).where(User.device_id == data.device_id)
    )
    user = result.scalar_one_or_none()

    if not user:
        raise HTTPException(status_code=404, detail="User not registered")

    # 1. Upsert daily stats (累计值)
    stmt = insert(DailyStats).values(
        user_id=user.id,
        date=data.date,
        key_presses=data.key_presses,
        left_clicks=data.left_clicks,
        right_clicks=data.right_clicks,
        mouse_distance=data.mouse_distance,
        scroll_distance=data.scroll_distance,
    )

    stmt = stmt.on_conflict_do_update(
        constraint="uix_user_date",
        set_={
            "key_presses": stmt.excluded.key_presses,
            "left_clicks": stmt.excluded.left_clicks,
            "right_clicks": stmt.excluded.right_clicks,
            "mouse_distance": stmt.excluded.mouse_distance,
            "scroll_distance": stmt.excluded.scroll_distance,
        },
    )

    await db.execute(stmt)

    # 2. Insert timeseries data (累计值)
    # 客户端发送的是累计值，直接存储即可
    # 查询该用户当天最近一次的记录，避免重复上传相同数据
    last_entry_result = await db.execute(
        select(StatsTimeseries)
        .where(
            StatsTimeseries.user_id == user.id,
            StatsTimeseries.timestamp >= datetime.combine(data.date, datetime.min.time()),
            StatsTimeseries.timestamp < datetime.combine(data.date, datetime.max.time()),
        )
        .order_by(StatsTimeseries.timestamp.desc())
        .limit(1)
    )
    last_entry = last_entry_result.scalar_one_or_none()

    # 只有当数据有变化时才插入新记录
    should_insert = False
    if last_entry:
        # 检查是否有任何指标发生变化
        if (data.key_presses != last_entry.key_presses or
            data.left_clicks != last_entry.left_clicks or
            data.right_clicks != last_entry.right_clicks or
            data.mouse_distance != last_entry.mouse_distance or
            data.scroll_distance != last_entry.scroll_distance):
            should_insert = True
    else:
        # 当天第一次上传，直接插入
        should_insert = True

    if should_insert:
        timeseries_entry = StatsTimeseries(
            user_id=user.id,
            timestamp=datetime.utcnow(),
            key_presses=data.key_presses,
            left_clicks=data.left_clicks,
            right_clicks=data.right_clicks,
            mouse_distance=data.mouse_distance,
            scroll_distance=data.scroll_distance,
        )
        db.add(timeseries_entry)

    await db.commit()

    # Invalidate leaderboard cache
    try:
        keys = await redis.keys("leaderboard:*")
        if keys:
            await redis.delete(*keys)
    except Exception:
        pass  # Cache invalidation failure is not critical

    return StatsUploadResponse(
        success=True,
        message="Stats updated successfully",
    )
