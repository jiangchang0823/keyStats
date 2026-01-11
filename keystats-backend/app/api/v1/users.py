from datetime import date, timedelta
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import select, func
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db
from app.models.user import User
from app.models.stats import DailyStats
from app.schemas.user import UserCreate, UserResponse
from app.schemas.stats import (
    GranularityType,
    UserStatsResponse,
    DataPoint,
    StatsTotals,
)

router = APIRouter()


@router.post("/register", response_model=UserResponse)
async def register_user(
    data: UserCreate,
    db: AsyncSession = Depends(get_db),
):
    """Register a new user or update existing user's nickname."""
    # Check if user exists
    result = await db.execute(
        select(User).where(User.device_id == data.device_id)
    )
    user = result.scalar_one_or_none()

    if user:
        # Update nickname
        user.nickname = data.nickname
    else:
        # Create new user
        user = User(
            device_id=data.device_id,
            nickname=data.nickname,
        )
        db.add(user)

    await db.commit()
    await db.refresh(user)

    return user


@router.get("/{device_id}", response_model=UserResponse)
async def get_user(
    device_id: str,
    db: AsyncSession = Depends(get_db),
):
    """Get user by device ID."""
    result = await db.execute(
        select(User).where(User.device_id == device_id)
    )
    user = result.scalar_one_or_none()

    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    return user


@router.get("/{user_id}/stats", response_model=UserStatsResponse)
async def get_user_stats(
    user_id: int,
    start_date: date = Query(..., description="Start date (YYYY-MM-DD)"),
    end_date: date = Query(..., description="End date (YYYY-MM-DD)"),
    granularity: GranularityType = Query(
        GranularityType.DAY, description="Time granularity"
    ),
    db: AsyncSession = Depends(get_db),
):
    """Get user statistics for a date range with specified granularity."""
    # Get user
    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()

    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    # Validate date range
    if start_date > end_date:
        raise HTTPException(
            status_code=400, detail="start_date must be before end_date"
        )

    # Build aggregation query based on granularity
    if granularity == GranularityType.DAY:
        period_expr = DailyStats.date
    elif granularity == GranularityType.WEEK:
        period_expr = func.date_trunc("week", DailyStats.date)
    else:  # MONTH
        period_expr = func.date_trunc("month", DailyStats.date)

    # Query aggregated data
    query = (
        select(
            period_expr.label("period_start"),
            func.sum(DailyStats.key_presses).label("key_presses"),
            func.sum(DailyStats.left_clicks + DailyStats.right_clicks).label("clicks"),
            func.sum(DailyStats.mouse_distance).label("mouse_distance"),
            func.sum(DailyStats.scroll_distance).label("scroll_distance"),
        )
        .where(DailyStats.user_id == user_id)
        .where(DailyStats.date >= start_date)
        .where(DailyStats.date <= end_date)
        .group_by(period_expr)
        .order_by(period_expr)
    )

    result = await db.execute(query)
    rows = result.all()

    # Build data points
    data_points = []
    for row in rows:
        period_start = row.period_start
        if isinstance(period_start, str):
            period_start = date.fromisoformat(period_start)
        elif hasattr(period_start, "date"):
            period_start = period_start.date()

        # Calculate period end based on granularity
        if granularity == GranularityType.DAY:
            period_end = period_start
        elif granularity == GranularityType.WEEK:
            period_end = period_start + timedelta(days=6)
        else:  # MONTH
            # Last day of month
            if period_start.month == 12:
                next_month = period_start.replace(year=period_start.year + 1, month=1)
            else:
                next_month = period_start.replace(month=period_start.month + 1)
            period_end = next_month - timedelta(days=1)

        data_points.append(
            DataPoint(
                period_start=period_start,
                period_end=period_end,
                key_presses=int(row.key_presses or 0),
                clicks=int(row.clicks or 0),
                mouse_distance=float(row.mouse_distance or 0),
                scroll_distance=float(row.scroll_distance or 0),
            )
        )

    # Calculate totals
    totals = StatsTotals(
        key_presses=sum(dp.key_presses for dp in data_points),
        clicks=sum(dp.clicks for dp in data_points),
        mouse_distance=sum(dp.mouse_distance for dp in data_points),
        scroll_distance=sum(dp.scroll_distance for dp in data_points),
    )

    return UserStatsResponse(
        user_id=user_id,
        nickname=user.nickname,
        start_date=start_date,
        end_date=end_date,
        granularity=granularity.value,
        data_points=data_points,
        totals=totals,
    )
