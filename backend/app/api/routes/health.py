import logging

from fastapi import APIRouter, HTTPException, status
from sqlalchemy import text

from app.database.dependencies import DatabaseSession


logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/health",
    tags=["Health"],
)


@router.get(
    "",
    summary="Check backend and database health",
)
def health_check(db: DatabaseSession) -> dict[str, str]:
    try:
        db.execute(text("SELECT 1"))

        return {
            "status": "ok",
            "database": "connected",
        }

    except Exception:
        logger.exception("Database health check failed")

        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail={
                "status": "error",
                "database": "unavailable",
            },
        )