from typing import Any

from fastapi import APIRouter, Query

from app.features.news.service import NewsService

router = APIRouter(prefix="/news", tags=["News"])
disclosures_router = APIRouter(prefix="/disclosures", tags=["Disclosures"])

_news_service = NewsService()


@router.get("")
async def get_market_news(
    symbol: str | None = Query(default=None, max_length=20),
    category: str = Query(
        default="terbaru",
        pattern="^(terbaru|pasar|ekonomi|emiten|keterbukaan_informasi|aksi_korporasi|ojk_bei|bank_indonesia|ipo)$",
    ),
    limit: int = Query(default=10, ge=1, le=20),
) -> dict[str, Any]:
    articles = await _news_service.get_news(symbol=symbol, category=category, limit=limit)
    return {
        "source": "gdelt",
        "data_status": "DELAYED" if articles else "UNAVAILABLE",
        "category": category,
        "symbol": symbol.upper().replace(".JK", "") if symbol else "IHSG",
        "total": len(articles),
        "articles": articles,
    }


@router.get("/latest")
async def get_latest_news(
    limit: int = Query(default=10, ge=1, le=20),
) -> dict[str, Any]:
    articles = await _news_service.get_news(symbol=None, category="terbaru", limit=limit)
    return {
        "source": "gdelt",
        "data_status": "DELAYED" if articles else "UNAVAILABLE",
        "total": len(articles),
        "articles": articles,
    }


@disclosures_router.get("")
@disclosures_router.get("/latest")
async def get_disclosures(
    symbol: str | None = Query(default=None, max_length=20),
    limit: int = Query(default=10, ge=1, le=30),
) -> dict[str, Any]:
    return await _news_service.get_disclosures(symbol=symbol, limit=limit)
