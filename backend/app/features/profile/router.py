from typing import Annotated, Any

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy import select

from app.database.dependencies import DatabaseSession
from app.features.auth.dependencies import get_current_user
from app.features.auth.models import User
from app.features.profile.models import UserProfile

router = APIRouter(prefix="/profile", tags=["Profile"])


class ProfileUpdateRequest(BaseModel):
    display_name: str | None = Field(default=None, min_length=2, max_length=100)
    risk_tolerance: str | None = Field(default=None, pattern="^(conservative|moderate|aggressive)$")
    investment_horizon: str | None = Field(default=None, pattern="^(short|medium|long)$")
    experience_level: str | None = Field(default=None, pattern="^(beginner|intermediate|advanced)$")


@router.get("")
def get_profile(
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> dict[str, Any]:
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == current_user.id))
    return {
        "id": str(current_user.id),
        "display_name": current_user.display_name,
        "email": current_user.email,
        "risk_tolerance": profile.risk_tolerance if profile else "moderate",
        "investment_horizon": profile.investment_horizon if profile else "medium",
        "experience_level": profile.experience_level if profile else "beginner",
    }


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

        profile = db.scalar(select(UserProfile).where(UserProfile.user_id == current_user.id))
        if profile is None:
            profile = UserProfile(user_id=current_user.id)
            db.add(profile)

        if request.risk_tolerance:
            profile.risk_tolerance = request.risk_tolerance
        if request.investment_horizon:
            profile.investment_horizon = request.investment_horizon
        if request.experience_level:
            profile.experience_level = request.experience_level

        db.flush()
        db.refresh(profile)

    return {
        "id": str(current_user.id),
        "display_name": user.display_name if user else current_user.display_name,
        "email": current_user.email,
        "risk_tolerance": profile.risk_tolerance,
        "investment_horizon": profile.investment_horizon,
        "experience_level": profile.experience_level,
    }
