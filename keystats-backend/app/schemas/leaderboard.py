from pydantic import BaseModel
from typing import List, Optional, Dict
from enum import Enum


class MetricType(str, Enum):
    KEY_PRESSES = "key_presses"
    CLICKS = "clicks"
    MOUSE_DISTANCE = "mouse_distance"
    SCROLL_DISTANCE = "scroll_distance"
    TOTAL = "total"


class PeriodType(str, Enum):
    TODAY = "today"
    WEEK = "week"
    MONTH = "month"
    ALL = "all"


class LeaderboardEntry(BaseModel):
    rank: int
    user_id: int
    nickname: str
    value: float
    formatted_value: str


class MyRank(BaseModel):
    rank: int
    value: float
    formatted_value: str


class LeaderboardResponse(BaseModel):
    metric: str
    period: str
    total_count: int
    rankings: List[LeaderboardEntry]
    my_rank: Optional[MyRank] = None


class MetricSummary(BaseModel):
    top3: List[LeaderboardEntry]
    total_participants: int


class LeaderboardSummaryResponse(BaseModel):
    period: str
    summaries: Dict[str, MetricSummary]
