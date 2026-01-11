from datetime import date, datetime
from pydantic import BaseModel, Field
from typing import Optional, List, Literal
from enum import Enum


class GranularityType(str, Enum):
    DAY = "day"
    WEEK = "week"
    MONTH = "month"


class StatsUpload(BaseModel):
    device_id: str = Field(..., min_length=1, max_length=64)
    date: date
    key_presses: int = Field(default=0, ge=0)
    left_clicks: int = Field(default=0, ge=0)
    right_clicks: int = Field(default=0, ge=0)
    mouse_distance: float = Field(default=0, ge=0)
    scroll_distance: float = Field(default=0, ge=0)


class CurrentRanks(BaseModel):
    key_presses: Optional[int] = None
    clicks: Optional[int] = None
    mouse_distance: Optional[int] = None
    scroll_distance: Optional[int] = None


class StatsUploadResponse(BaseModel):
    success: bool
    message: str
    current_ranks: Optional[CurrentRanks] = None


class DataPoint(BaseModel):
    period_start: date
    period_end: date
    key_presses: int
    clicks: int
    mouse_distance: float
    scroll_distance: float


class StatsTotals(BaseModel):
    key_presses: int
    clicks: int
    mouse_distance: float
    scroll_distance: float


class UserStatsResponse(BaseModel):
    user_id: int
    nickname: str
    start_date: date
    end_date: date
    granularity: str
    data_points: List[DataPoint]
    totals: StatsTotals


# Timeseries schemas
class TimeseriesDataPoint(BaseModel):
    timestamp: datetime
    key_presses: int
    left_clicks: int
    right_clicks: int
    clicks: int  # left_clicks + right_clicks
    mouse_distance: float
    scroll_distance: float


class TimeseriesStatsResponse(BaseModel):
    user_id: int
    nickname: str
    start_time: datetime
    end_time: datetime
    granularity: Literal["second", "minute", "hour"]
    data_points: List[TimeseriesDataPoint]
