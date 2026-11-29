from functools import lru_cache

from app.core.config import get_settings
from app.features.market.providers.yfinance_provider import YFinanceProvider
from app.features.market.services.market_data_service import MarketDataService


@lru_cache(maxsize=1)
def get_market_data_service() -> MarketDataService:
    settings = get_settings()
    provider = YFinanceProvider(
        timeout_seconds=settings.market_request_timeout_seconds,
    )
    return MarketDataService(
        provider=provider,
        quote_ttl_seconds=settings.market_cache_ttl_seconds,
        history_ttl_seconds=settings.market_history_cache_ttl_seconds,
        max_concurrency=settings.market_max_concurrency,
    )
