from datetime import datetime
from sqlalchemy import Column, BigInteger, Integer, Float, DateTime, ForeignKey, Index
from sqlalchemy.orm import relationship

from app.database import Base


class StatsTimeseries(Base):
    """时序统计数据表 - 存储累计值（当天从0开始的累计值）"""
    __tablename__ = "stats_timeseries"

    id = Column(BigInteger, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    timestamp = Column(DateTime, nullable=False, index=True)

    # 累计值（当天从0开始的累计值）
    key_presses = Column(Integer, default=0)
    left_clicks = Column(Integer, default=0)
    right_clicks = Column(Integer, default=0)
    mouse_distance = Column(Float, default=0)  # pixels
    scroll_distance = Column(Float, default=0)  # pixels

    created_at = Column(DateTime, default=datetime.utcnow)

    # 复合索引：优化按用户和时间范围查询
    __table_args__ = (
        Index('idx_timeseries_user_time', 'user_id', 'timestamp'),
    )

    user = relationship("User", back_populates="timeseries_stats")

    @property
    def total_clicks(self) -> int:
        return (self.left_clicks or 0) + (self.right_clicks or 0)
