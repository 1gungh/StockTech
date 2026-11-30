from fastapi import APIRouter

from app.api.routes import health
from app.features.ai.router import ai_router, stocks_analysis_router
from app.features.auth.router import router as auth_router
from app.features.market.router import charts_router, market_router, stocks_router
from app.features.news.router import disclosures_router, router as news_router
from app.features.profile.router import router as profile_router
from app.features.strategy.router import router as strategy_router
from app.features.watchlist.router import router as watchlist_router

api_router = APIRouter()

# Health Check
api_router.include_router(health.router)

# Authentication
api_router.include_router(auth_router)

# Profile
api_router.include_router(profile_router)

# Market Data, Stocks & Charts
api_router.include_router(market_router)
api_router.include_router(stocks_router)
api_router.include_router(charts_router)
api_router.include_router(stocks_analysis_router)

# News & Official Disclosures
api_router.include_router(news_router)
api_router.include_router(disclosures_router)

# AI
api_router.include_router(ai_router)

# Strategy Lab
api_router.include_router(strategy_router)

# Watchlist
api_router.include_router(watchlist_router)
