from typing import Any

from fastapi import APIRouter, Query

from app.features.news.service import NewsService

router = APIRouter(prefix="/news", tags=["News"])
_news_service = NewsService()


@router.get("")
async def get_market_news(
    symbol: str | None = Query(default=None, max_length=20),
    limit: int = Query(default=10, ge=1, le=20),
) -> dict[str, Any]:
    articles = await _news_service.get_news(symbol=symbol, limit=limit)
    return {
        "source": "gdelt",
        "symbol": symbol.upper().replace(".JK", "") if symbol else "IHSG",
        "total": len(articles),
        "articles": articles,
    }
