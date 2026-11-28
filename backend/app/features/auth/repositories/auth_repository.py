from datetime import datetime
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.features.auth.models import RefreshSession, User


class AuthRepository:
    def __init__(self, db: Session):
        self.db = db

    def get_user_by_email(self, email: str) -> User | None:
        statement = select(User).where(
            User.email == email.lower()
        )

        return self.db.scalar(statement)

    def get_user_by_id(self, user_id: UUID) -> User | None:
        statement = select(User).where(
            User.id == user_id
        )

        return self.db.scalar(statement)

    def get_user_by_google_sub(
            self,
            google_sub: str,
    ) -> User | None:
        statement = select(User).where(
            User.google_sub == google_sub
        )

        return self.db.scalar(statement)

    def create_user(
            self,
            *,
            display_name: str,
            email: str,
            password_hash: str | None = None,
            google_sub: str | None = None,
    ) -> User:
        user = User(
            display_name=display_name,
            email=email.lower(),
            password_hash=password_hash,
            google_sub=google_sub,
        )

        self.db.add(user)
        self.db.flush()

        return user

    def create_refresh_session(
            self,
            *,
            user_id: UUID,
            token_hash: str,
            expires_at: datetime,
    ) -> RefreshSession:
        session = RefreshSession(
            user_id=user_id,
            token_hash=token_hash,
            expires_at=expires_at,
        )

        self.db.add(session)
        self.db.flush()

        return session

    def get_refresh_session_for_update(
            self,
            token_hash: str,
    ) -> RefreshSession | None:
        statement = (
            select(RefreshSession)
            .where(RefreshSession.token_hash == token_hash)
            .with_for_update()
        )

        return self.db.scalar(statement)

    def revoke_refresh_session(
            self,
            session: RefreshSession,
            revoked_at: datetime,
    ) -> None:
        session.revoked_at = revoked_at
        self.db.flush()