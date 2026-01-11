from datetime import datetime, date
from sqlalchemy import Column, Integer, BigInteger, Float, Date, DateTime, ForeignKey, UniqueConstraint
from sqlalchemy.orm import relationship

from app.database import Base


class DailyStats(Base):
    __tablename__ = "daily_stats"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    date = Column(Date, nullable=False, index=True)
    key_presses = Column(BigInteger, default=0)
    left_clicks = Column(BigInteger, default=0)
    right_clicks = Column(BigInteger, default=0)
    mouse_distance = Column(Float, default=0)  # pixels
    scroll_distance = Column(Float, default=0)  # pixels
    last_updated = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    __table_args__ = (
        UniqueConstraint("user_id", "date", name="uix_user_date"),
    )

    user = relationship("User", back_populates="daily_stats")

    @property
    def total_clicks(self) -> int:
        return (self.left_clicks or 0) + (self.right_clicks or 0)
