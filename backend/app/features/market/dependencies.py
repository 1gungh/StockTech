
from functools import lru_cache

from fastapi import HTTPException, status

from app.core.config import get_settings

from app.features.market.data.datasources.idx_market_data_source import (
    IdxMarketDataSource,
)

from app.features.market.services.market_service import MarketService


@lru_cache(maxsize=1)
def get_market_service() -> MarketService:
    settings = get_settings()

    api_key = settings.api_co_id_key

    if api_key is None or not api_key.get_secret_value().strip():
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Market data provider is not configured.",
        )

    data_source = IdxMarketDataSource(
        api_key=api_key.get_secret_value(),
        base_url=settings.api_co_id_base_url,
    )

    return MarketService(
        data_source=data_source,
        cache_ttl_seconds=settings.market_cache_ttl_seconds,
    )
