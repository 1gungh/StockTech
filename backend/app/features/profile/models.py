import uuid
from datetime import datetime

from sqlalchemy import Boolean, DateTime, ForeignKey, String, Uuid, func
from sqlalchemy.orm import Mapped, mapped_column

from app.database.base import Base


class UserProfile(Base):
    __tablename__ = "user_profiles"

    id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True),
        primary_key=True,
        default=uuid.uuid4,
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        unique=True,
        index=True,
        nullable=False,
    )
    risk_tolerance: Mapped[str] = mapped_column(
        String(32),
        default="moderate",
        server_default="moderate",
        nullable=False,
    )
    investment_horizon: Mapped[str] = mapped_column(
        String(32),
        default="H20",
        server_default="H20",
        nullable=False,
    )
    experience_level: Mapped[str] = mapped_column(
        String(32),
        default="beginner",
        server_default="beginner",
        nullable=False,
    )
    strategy_mode: Mapped[str] = mapped_column(
        String(32),
        default="ai_recommended",
        server_default="ai_recommended",
        nullable=False,
    )
    notify_watchlist_signal: Mapped[bool] = mapped_column(
        Boolean,
        default=True,
        server_default="true",
        nullable=False,
    )
    notify_prediction_done: Mapped[bool] = mapped_column(
        Boolean,
        default=True,
        server_default="true",
        nullable=False,
    )
    notify_issuer_news: Mapped[bool] = mapped_column(
        Boolean,
        default=False,
        server_default="false",
        nullable=False,
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
        nullable=False,
    )
