from datetime import date, timedelta
from typing import Optional
from fastapi import APIRouter, Depends, Query
from sqlalchemy import select, func, desc
from sqlalchemy.ext.asyncio import AsyncSession
import json

from app.api.deps import get_db, get_redis
from app.models.user import User
from app.models.stats import DailyStats
from app.schemas.leaderboard import (
    MetricType,
    PeriodType,
    LeaderboardEntry,
    LeaderboardResponse,
    LeaderboardSummaryResponse,
    MetricSummary,
)
from app.config import settings

router = APIRouter()

METERS_PER_PIXEL = 0.000264583


def get_date_range(period: PeriodType) -> tuple[date, date]:
    """Get date range for the given period."""
    today = date.today()
    if period == PeriodType.TODAY:
        return today, today
    elif period == PeriodType.WEEK:
        return today - timedelta(days=6), today
    elif period == PeriodType.MONTH:
        return today - timedelta(days=29), today
    else:  # ALL
        return date(2020, 1, 1), today


def get_order_column(metric: MetricType):
    """Get the column to order by for the given metric."""
    if metric == MetricType.KEY_PRESSES:
        return func.sum(DailyStats.key_presses)
    elif metric == MetricType.CLICKS:
        return func.sum(DailyStats.left_clicks + DailyStats.right_clicks)
    elif metric == MetricType.MOUSE_DISTANCE:
        return func.sum(DailyStats.mouse_distance)
    elif metric == MetricType.SCROLL_DISTANCE:
        return func.sum(DailyStats.scroll_distance)
    elif metric == MetricType.TOTAL:
        # Total score: sum of all metrics (normalized)
        return (
            func.sum(DailyStats.key_presses)
            + func.sum(DailyStats.left_clicks + DailyStats.right_clicks)
            + func.sum(DailyStats.mouse_distance) / 1000  # Normalize distance
            + func.sum(DailyStats.scroll_distance) / 1000
        )
    return func.sum(DailyStats.key_presses)


def format_value(metric: MetricType, value: float) -> str:
    """Format value based on metric type."""
    if metric in (MetricType.KEY_PRESSES, MetricType.CLICKS):
        int_val = int(value)
        if int_val >= 1_000_000:
            return f"{int_val / 1_000_000:.1f}M"
        elif int_val >= 1_000:
            return f"{int_val / 1_000:.1f}K"
        return f"{int_val:,}"
    elif metric == MetricType.MOUSE_DISTANCE:
        meters = value * METERS_PER_PIXEL
        if meters >= 1000:
            return f"{meters / 1000:.2f} km"
        return f"{meters:.1f} m"
    elif metric == MetricType.SCROLL_DISTANCE:
        if value >= 10000:
            return f"{value / 1000:.1f}K px"
        return f"{int(value):,} px"
    elif metric == MetricType.TOTAL:
        # Total score formatting
        int_val = int(value)
        if int_val >= 1_000_000:
            return f"{int_val / 1_000_000:.1f}M"
        elif int_val >= 1_000:
            return f"{int_val / 1_000:.1f}K"
        return f"{int_val:,}"
    return str(int(value))


@router.get("/{metric}", response_model=LeaderboardResponse)
async def get_leaderboard(
    metric: MetricType,
    period: PeriodType = Query(default=PeriodType.TODAY),
    limit: int = Query(default=50, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    device_id: Optional[str] = Query(default=None),
    db: AsyncSession = Depends(get_db),
    redis=Depends(get_redis),
):
    """Get leaderboard for a specific metric."""
    cache_key = f"leaderboard:{metric}:{period}:{limit}:{offset}"

    # Try cache first
    try:
        cached = await redis.get(cache_key)
        if cached:
            return LeaderboardResponse(**json.loads(cached))
    except Exception:
        pass

    start_date, end_date = get_date_range(period)
    order_col = get_order_column(metric)

    # Query leaderboard
    query = (
        select(
            User.id,
            User.nickname,
            order_col.label("total_value"),
        )
        .join(DailyStats, User.id == DailyStats.user_id)
        .where(DailyStats.date >= start_date)
        .where(DailyStats.date <= end_date)
        .group_by(User.id, User.nickname)
        .order_by(desc("total_value"))
        .limit(limit)
        .offset(offset)
    )

    result = await db.execute(query)
    rows = result.all()

    rankings = [
        LeaderboardEntry(
            rank=offset + idx + 1,
            user_id=row.id,
            nickname=row.nickname,
            value=row.total_value or 0,
            formatted_value=format_value(metric, row.total_value or 0),
        )
        for idx, row in enumerate(rows)
    ]

    # Get total participants
    count_query = (
        select(func.count(func.distinct(DailyStats.user_id)))
        .where(DailyStats.date >= start_date)
        .where(DailyStats.date <= end_date)
    )
    count_result = await db.execute(count_query)
    total_count = count_result.scalar() or 0

    response = LeaderboardResponse(
        metric=metric.value,
        period=period.value,
        total_count=total_count,
        rankings=rankings,
        my_rank=None,
    )

    # Cache result
    try:
        await redis.setex(
            cache_key,
            settings.leaderboard_cache_ttl,
            response.model_dump_json(),
        )
    except Exception:
        pass

    return response


@router.get("/", response_model=LeaderboardSummaryResponse)
async def get_leaderboard_summary(
    period: PeriodType = Query(default=PeriodType.TODAY),
    db: AsyncSession = Depends(get_db),
    redis=Depends(get_redis),
):
    """Get summary of all leaderboards."""
    cache_key = f"leaderboard:summary:{period}"

    # Try cache first
    try:
        cached = await redis.get(cache_key)
        if cached:
            return LeaderboardSummaryResponse(**json.loads(cached))
    except Exception:
        pass

    start_date, end_date = get_date_range(period)
    summaries = {}

    for metric in MetricType:
        # Skip TOTAL in summary - it's not a single metric
        if metric == MetricType.TOTAL:
            continue

        order_col = get_order_column(metric)

        # Get top 3
        query = (
            select(
                User.id,
                User.nickname,
                order_col.label("total_value"),
            )
            .join(DailyStats, User.id == DailyStats.user_id)
            .where(DailyStats.date >= start_date)
            .where(DailyStats.date <= end_date)
            .group_by(User.id, User.nickname)
            .order_by(desc("total_value"))
            .limit(3)
        )

        result = await db.execute(query)
        rows = result.all()

        top3 = [
            LeaderboardEntry(
                rank=idx + 1,
                user_id=row.id,
                nickname=row.nickname,
                value=row.total_value or 0,
                formatted_value=format_value(metric, row.total_value or 0),
            )
            for idx, row in enumerate(rows)
        ]

        # Get total participants
        count_query = (
            select(func.count(func.distinct(DailyStats.user_id)))
            .where(DailyStats.date >= start_date)
            .where(DailyStats.date <= end_date)
        )
        count_result = await db.execute(count_query)
        total_participants = count_result.scalar() or 0

        summaries[metric.value] = MetricSummary(
            top3=top3,
            total_participants=total_participants,
        )

    response = LeaderboardSummaryResponse(
        period=period.value,
        summaries=summaries,
    )

    # Cache result
    try:
        await redis.setex(
            cache_key,
            settings.leaderboard_cache_ttl,
            response.model_dump_json(),
        )
    except Exception:
        pass

    return response
