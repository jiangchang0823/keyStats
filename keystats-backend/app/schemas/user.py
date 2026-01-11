from datetime import datetime
from pydantic import BaseModel, Field


class UserCreate(BaseModel):
    device_id: str = Field(..., min_length=1, max_length=64)
    nickname: str = Field(..., min_length=1, max_length=50)


class UserResponse(BaseModel):
    id: int
    device_id: str
    nickname: str
    created_at: datetime

    class Config:
        from_attributes = True
