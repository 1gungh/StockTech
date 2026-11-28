
from fastapi import APIRouter

from app.api.routes import health

from app.features.auth.router import router as auth_router
from app.features.market.router import router as market_router


api_router = APIRouter()

# Health Check
api_router.include_router(
    health.router,
)

# Authentication
api_router.include_router(
    auth_router,
)

# Market Data
api_router.include_router(
    market_router,
)
