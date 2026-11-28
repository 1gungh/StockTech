from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status

from app.core.exceptions import (
    AccountAlreadyExistsError,
    AccountLinkRequiredError,
    AuthenticationError,
    InvalidGoogleTokenError,
    InvalidRefreshTokenError,
)

from app.database.dependencies import DatabaseSession

from app.features.auth.dependencies import get_current_user
from app.features.auth.models import User

from app.features.auth.schemas.auth_request import (
    GoogleAuthRequest,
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
    "/google",
    response_model=AuthResponse,
    status_code=status.HTTP_200_OK,
    summary="Sign in using Google",
)
def google_login(
        request: GoogleAuthRequest,
        db: DatabaseSession,
) -> AuthResponse:
    service = AuthService(db)

    try:
        return service.sign_in_with_google(
            request.id_token,
        )

    except InvalidGoogleTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Google authentication failed.",
        )

    except AccountLinkRequiredError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=(
                "An account with this email already exists. "
                "Sign in using your existing method before linking Google."
            ),
        )

    except AccountAlreadyExistsError:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Account already exists. Please try signing in again.",
        )

    except AuthenticationError:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This account is inactive.",
        )


@router.post(
    "/refresh",
    response_model=RefreshResponse,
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