from datetime import datetime, timezone
from uuid import UUID

from google.auth.exceptions import GoogleAuthError
from google.auth.transport.requests import Request
from google.oauth2 import id_token as google_id_token

from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.exceptions import (
    AccountAlreadyExistsError,
    AccountLinkRequiredError,
    AuthenticationError,
    InvalidGoogleTokenError,
    InvalidRefreshTokenError,
)
from app.core.security import (
    create_access_token,
    create_refresh_token,
    create_refresh_token_expiry,
    hash_password,
    hash_refresh_token,
    verify_password,
)
from app.features.auth.repositories.auth_repository import AuthRepository
from app.features.auth.schemas.auth_response import (
    AuthResponse,
    RefreshResponse,
    TokenResponse,
    UserResponse,
)


settings = get_settings()


class AuthService:
    def __init__(self, db: Session):
        self.db = db
        self.repository = AuthRepository(db)

    def _create_tokens(self, user_id: UUID) -> TokenResponse:
        refresh_token = create_refresh_token()

        self.repository.create_refresh_session(
            user_id=user_id,
            token_hash=hash_refresh_token(refresh_token),
            expires_at=create_refresh_token_expiry(),
        )

        return TokenResponse(
            access_token=create_access_token(user_id),
            refresh_token=refresh_token,
            expires_in=settings.access_token_expire_minutes * 60,
        )

    def _verify_google_token(self, token: str) -> dict:
        try:
            payload = google_id_token.verify_oauth2_token(
                token,
                Request(),
                settings.google_web_client_id,
            )

        except (ValueError, GoogleAuthError) as exc:
            raise InvalidGoogleTokenError() from exc

        issuer = payload.get("iss")

        if issuer not in (
                "accounts.google.com",
                "https://accounts.google.com",
        ):
            raise InvalidGoogleTokenError()

        if payload.get("email_verified") is not True:
            raise InvalidGoogleTokenError()

        if not payload.get("sub") or not payload.get("email"):
            raise InvalidGoogleTokenError()

        return payload

    def register(
            self,
            *,
            display_name: str,
            email: str,
            password: str,
    ) -> AuthResponse:
        normalized_email = email.strip().lower()

        try:
            with self.db.begin():
                existing_user = self.repository.get_user_by_email(
                    normalized_email
                )

                if existing_user is not None:
                    raise AccountAlreadyExistsError()

                user = self.repository.create_user(
                    display_name=display_name.strip(),
                    email=normalized_email,
                    password_hash=hash_password(password),
                )

                tokens = self._create_tokens(user.id)

                response = AuthResponse(
                    user=UserResponse.model_validate(user),
                    tokens=tokens,
                )

            return response

        except IntegrityError as exc:
            raise AccountAlreadyExistsError() from exc

    def sign_in(
            self,
            *,
            email: str,
            password: str,
    ) -> AuthResponse:
        with self.db.begin():
            user = self.repository.get_user_by_email(
                email.strip().lower()
            )

            if (
                    user is None
                    or not user.is_active
                    or user.password_hash is None
                    or not verify_password(
                password,
                user.password_hash,
            )
            ):
                raise AuthenticationError(
                    "Email atau kata sandi tidak sesuai."
                )

            tokens = self._create_tokens(user.id)

            response = AuthResponse(
                user=UserResponse.model_validate(user),
                tokens=tokens,
            )

        return response

    def sign_in_with_google(
            self,
            token: str,
    ) -> AuthResponse:
        payload = self._verify_google_token(token)

        google_sub = payload["sub"]
        email = payload["email"].strip().lower()

        display_name = (
                payload.get("name")
                or email.split("@")[0]
        )

        try:
            with self.db.begin():
                user = self.repository.get_user_by_google_sub(
                    google_sub
                )

                if user is None:
                    existing_user = self.repository.get_user_by_email(
                        email
                    )

                    if existing_user is not None:
                        raise AccountLinkRequiredError()

                    user = self.repository.create_user(
                        display_name=display_name,
                        email=email,
                        password_hash=None,
                        google_sub=google_sub,
                    )

                if not user.is_active:
                    raise AuthenticationError(
                        "Account is inactive."
                    )

                tokens = self._create_tokens(user.id)

                response = AuthResponse(
                    user=UserResponse.model_validate(user),
                    tokens=tokens,
                )

            return response

        except IntegrityError as exc:
            raise AccountAlreadyExistsError() from exc

    def refresh_tokens(
            self,
            refresh_token: str,
    ) -> RefreshResponse:
        token_hash = hash_refresh_token(refresh_token)
        now = datetime.now(timezone.utc)

        with self.db.begin():
            session = self.repository.get_refresh_session_for_update(
                token_hash
            )

            if (
                    session is None
                    or session.revoked_at is not None
                    or session.expires_at <= now
            ):
                raise InvalidRefreshTokenError()

            user = self.repository.get_user_by_id(session.user_id)

            if user is None or not user.is_active:
                raise InvalidRefreshTokenError()

            self.repository.revoke_refresh_session(
                session,
                now,
            )

            tokens = self._create_tokens(user.id)

            response = RefreshResponse(
                access_token=tokens.access_token,
                refresh_token=tokens.refresh_token,
                expires_in=tokens.expires_in,
            )

        return response

    def sign_out(self, refresh_token: str) -> None:
        token_hash = hash_refresh_token(refresh_token)

        with self.db.begin():
            session = self.repository.get_refresh_session_for_update(
                token_hash
            )

            if (
                    session is not None
                    and session.revoked_at is None
            ):
                self.repository.revoke_refresh_session(
                    session,
                    datetime.now(timezone.utc),
                )