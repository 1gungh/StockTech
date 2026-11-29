from fastapi import APIRouter

from app.api.routes import health
from app.features.ai.router import ai_router, stocks_analysis_router
from app.features.auth.router import router as auth_router
from app.features.market.router import market_router, stocks_router
from app.features.watchlist.router import router as watchlist_router

api_router = APIRouter()

# Health Check
api_router.include_router(health.router)

# Authentication
api_router.include_router(auth_router)

# Market Data & Stocks
api_router.include_router(market_router)
api_router.include_router(stocks_router)
api_router.include_router(stocks_analysis_router)

# AI
api_router.include_router(ai_router)

# Watchlist
api_router.include_router(watchlist_router)
