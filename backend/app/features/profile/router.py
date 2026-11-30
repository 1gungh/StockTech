from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select

from app.database.dependencies import DatabaseSession
from app.features.auth.dependencies import get_current_user
from app.features.auth.models import User
from app.features.profile.models import UserProfile

router = APIRouter(prefix="/profile", tags=["Profile"])


class ProfileUpdateRequest(BaseModel):
    display_name: str | None = Field(default=None, min_length=2, max_length=100)
    risk_tolerance: str | None = Field(
        default=None,
        pattern="^(conservative|moderate|aggressive)$",
    )
    investment_horizon: str | None = Field(
        default=None,
        pattern="^(short|medium|long|H1|H5|H20|H60)$",
    )
    experience_level: str | None = Field(
        default=None,
        pattern="^(beginner|intermediate|advanced)$",
    )
    strategy_mode: str | None = Field(
        default=None,
        pattern="^(ai_recommended|conservative|aggressive)$",
    )


class RiskProfileUpdateRequest(BaseModel):
    risk_tolerance: str = Field(..., pattern="^(conservative|moderate|aggressive)$")


class PreferencesUpdateRequest(BaseModel):
    investment_horizon: str | None = Field(
        default=None,
        pattern="^(short|medium|long|H1|H5|H20|H60)$",
    )
    strategy_mode: str | None = Field(
        default=None,
        pattern="^(ai_recommended|conservative|aggressive)$",
    )
    experience_level: str | None = Field(
        default=None,
        pattern="^(beginner|intermediate|advanced)$",
    )


class NotificationsUpdateRequest(BaseModel):
    watchlist_signal: bool | None = None
    prediction_done: bool | None = None
    issuer_news: bool | None = None


class SecurityUpdateRequest(BaseModel):
    biometric_enabled: bool | None = None


def _serialize_profile(user: User, profile: UserProfile | None) -> dict[str, Any]:
    return {
        "id": str(user.id),
        "display_name": user.display_name,
        "email": user.email,
        "risk_tolerance": profile.risk_tolerance if profile else "moderate",
        "investment_horizon": profile.investment_horizon if profile else "H20",
        "experience_level": profile.experience_level if profile else "beginner",
        "strategy_mode": profile.strategy_mode if profile else "ai_recommended",
        "notifications": {
            "watchlist_signal": profile.notify_watchlist_signal if profile else True,
            "prediction_done": profile.notify_prediction_done if profile else True,
            "issuer_news": profile.notify_issuer_news if profile else False,
        },
        "security": {
            "biometric_supported": False,
            "biometric_enabled": False,
        },
    }


def _get_or_create_profile(db: DatabaseSession, user_id: Any) -> UserProfile:
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user_id))
    if profile is None:
        profile = UserProfile(user_id=user_id)
        db.add(profile)
    return profile


@router.get("")
def get_profile(
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> dict[str, Any]:
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == current_user.id))
    return _serialize_profile(current_user, profile)


@router.put("")
def update_profile(
    request: ProfileUpdateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> dict[str, Any]:
    with db.begin():
        user = db.scalar(select(User).where(User.id == current_user.id))
        if user and request.display_name:
            user.display_name = request.display_name.strip()

        profile = _get_or_create_profile(db, current_user.id)
        if request.risk_tolerance:
            profile.risk_tolerance = request.risk_tolerance
        if request.investment_horizon:
            profile.investment_horizon = request.investment_horizon
        if request.experience_level:
            profile.experience_level = request.experience_level
        if request.strategy_mode:
            profile.strategy_mode = request.strategy_mode

        db.flush()
        db.refresh(profile)

    return _serialize_profile(user or current_user, profile)


@router.put("/risk")
def update_risk_profile(
    request: RiskProfileUpdateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> dict[str, Any]:
    with db.begin():
        profile = _get_or_create_profile(db, current_user.id)
        profile.risk_tolerance = request.risk_tolerance
        db.flush()
        db.refresh(profile)
    return _serialize_profile(current_user, profile)


@router.put("/preferences")
def update_preferences(
    request: PreferencesUpdateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> dict[str, Any]:
    with db.begin():
        profile = _get_or_create_profile(db, current_user.id)
        if request.investment_horizon:
            profile.investment_horizon = request.investment_horizon
        if request.strategy_mode:
            profile.strategy_mode = request.strategy_mode
        if request.experience_level:
            profile.experience_level = request.experience_level
        db.flush()
        db.refresh(profile)
    return _serialize_profile(current_user, profile)


@router.put("/notifications")
def update_notifications(
    request: NotificationsUpdateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> dict[str, Any]:
    with db.begin():
        profile = _get_or_create_profile(db, current_user.id)
        if request.watchlist_signal is not None:
            profile.notify_watchlist_signal = request.watchlist_signal
        if request.prediction_done is not None:
            profile.notify_prediction_done = request.prediction_done
        if request.issuer_news is not None:
            profile.notify_issuer_news = request.issuer_news
        db.flush()
        db.refresh(profile)
    return _serialize_profile(current_user, profile)


@router.put("/security")
def update_security(
    request: SecurityUpdateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
) -> dict[str, Any]:
    if request.biometric_enabled:
        raise HTTPException(
            status_code=status.HTTP_501_NOT_IMPLEMENTED,
            detail="Autentikasi biometrik belum tersedia di versi server ini.",
        )
    return {
        "biometric_supported": False,
        "biometric_enabled": False,
    }
