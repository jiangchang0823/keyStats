from datetime import datetime, timedelta
from typing import Literal
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import select, func
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db
from app.models.user import User
from app.models.timeseries import StatsTimeseries
from app.schemas.stats import TimeseriesDataPoint, TimeseriesStatsResponse

router = APIRouter()


@router.get("/{user_id}/timeseries", response_model=TimeseriesStatsResponse)
async def get_user_timeseries_stats(
    user_id: int,
    start_time: datetime = Query(..., description="Start time (ISO 8601)"),
    end_time: datetime = Query(..., description="End time (ISO 8601)"),
    granularity: Literal["second", "minute", "hour"] = Query(
        default="minute", description="Time granularity"
    ),
    db: AsyncSession = Depends(get_db),
):
    """
    Get user timeseries statistics with specified granularity.

    - **second**: Raw data (max 1 hour range)
    - **minute**: Aggregated by minute (max 24 hours range)
    - **hour**: Aggregated by hour (max 30 days range)
    """
    # Verify user exists
    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()

    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    # Validate time range based on granularity
    time_diff = end_time - start_time
    if granularity == "second" and time_diff > timedelta(hours=1):
        raise HTTPException(
            status_code=400,
            detail="Second-level granularity supports max 1 hour range"
        )
    elif granularity == "minute" and time_diff > timedelta(hours=24):
        raise HTTPException(
            status_code=400,
            detail="Minute-level granularity supports max 24 hours range"
        )
    elif granularity == "hour" and time_diff > timedelta(days=30):
        raise HTTPException(
            status_code=400,
            detail="Hour-level granularity supports max 30 days range"
        )

    # Build query based on granularity
    if granularity == "second":
        # Return raw data
        period_expr = StatsTimeseries.timestamp
    elif granularity == "minute":
        period_expr = func.date_trunc("minute", StatsTimeseries.timestamp)
    else:  # hour
        period_expr = func.date_trunc("hour", StatsTimeseries.timestamp)

    # Query aggregated data
    # 使用 MAX() 因为存储的是累计值，取每个时间段的最大值（即该时间段结束时的累计值）
    query = (
        select(
            period_expr.label("timestamp"),
            func.max(StatsTimeseries.key_presses).label("key_presses"),
            func.max(StatsTimeseries.left_clicks).label("left_clicks"),
            func.max(StatsTimeseries.right_clicks).label("right_clicks"),
            func.max(StatsTimeseries.mouse_distance).label("mouse_distance"),
            func.max(StatsTimeseries.scroll_distance).label("scroll_distance"),
        )
        .where(StatsTimeseries.user_id == user_id)
        .where(StatsTimeseries.timestamp >= start_time)
        .where(StatsTimeseries.timestamp < end_time)
        .group_by(period_expr)
        .order_by(period_expr)
    )

    result = await db.execute(query)
    rows = result.all()

    # Build data points
    data_points = []
    for row in rows:
        timestamp = row.timestamp
        if hasattr(timestamp, "replace"):
            # Ensure timezone-naive datetime
            timestamp = timestamp.replace(tzinfo=None)

        data_points.append(
            TimeseriesDataPoint(
                timestamp=timestamp,
                key_presses=int(row.key_presses or 0),
                left_clicks=int(row.left_clicks or 0),
                right_clicks=int(row.right_clicks or 0),
                clicks=int((row.left_clicks or 0) + (row.right_clicks or 0)),
                mouse_distance=float(row.mouse_distance or 0),
                scroll_distance=float(row.scroll_distance or 0),
            )
        )

    return TimeseriesStatsResponse(
        user_id=user_id,
        nickname=user.nickname,
        start_time=start_time,
        end_time=end_time,
        granularity=granularity,
        data_points=data_points,
    )
