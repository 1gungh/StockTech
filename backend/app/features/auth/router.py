from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status

from app.core.exceptions import (
    AccountAlreadyExistsError,
    AuthenticationError,
    InvalidRefreshTokenError,
)

from app.database.dependencies import DatabaseSession

from app.features.auth.dependencies import get_current_user
from app.features.auth.models import User
from app.features.auth.schemas.auth_request import (
    LoginRequest,
    RefreshTokenRequest,
    RegisterRequest,
)

from app.features.auth.schemas.auth_response import (
    AuthResponse,
    CurrentUserResponse,
    MessageResponse,
    RefreshResponse,
)

from app.features.auth.services.auth_service import AuthService


router = APIRouter(
    prefix="/auth",
    tags=["Authentication"],
)


@router.post(
    "/register",
    response_model=AuthResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Register a new account",
)
def register(
    request: RegisterRequest,
    db: DatabaseSession,
) -> AuthResponse:
    service = AuthService(db)

    try:
        return service.register(
            display_name=request.display_name,
            email=str(request.email),
            password=request.password,
        )

    except AccountAlreadyExistsError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email already exists.",
        )


@router.post(
    "/login",
    response_model=AuthResponse,
    summary="Authenticate an existing account",
)
def login(
    request: LoginRequest,
    db: DatabaseSession,
) -> AuthResponse:
    service = AuthService(db)

    try:
        return service.sign_in(
            email=str(request.email),
            password=request.password,
        )

    except AuthenticationError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Email or password is incorrect.",
            headers={"WWW-Authenticate": "Bearer"},
        )


@router.post(
    "/refresh",
    response_model=RefreshResponse,
    summary="Rotate authentication tokens",
)
def refresh(
    request: RefreshTokenRequest,
    db: DatabaseSession,
) -> RefreshResponse:
    service = AuthService(db)

    try:
        return service.refresh_tokens(
            request.refresh_token,
        )

    except InvalidRefreshTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Refresh token is invalid or expired.",
        )


@router.post(
    "/logout",
    response_model=MessageResponse,
    summary="Revoke a refresh session",
)
def logout(
    request: RefreshTokenRequest,
    db: DatabaseSession,
) -> MessageResponse:
    service = AuthService(db)

    service.sign_out(request.refresh_token)

    return MessageResponse(
        message="Logout successful.",
    )


@router.get(
    "/me",
    response_model=CurrentUserResponse,
    summary="Get authenticated user",
)
def get_me(
    current_user: Annotated[
        User,
        Depends(get_current_user),
    ],
) -> CurrentUserResponse:
    return CurrentUserResponse.model_validate(
        current_user
    )