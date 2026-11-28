
import asyncio
from time import monotonic
from typing import Any

from app.features.market.data.datasources.idx_market_data_source import (
    IdxMarketDataSource,
)


class MarketService:
    """Provides market data with in-memory caching."""

    def __init__(
            self,
            *,
            data_source: IdxMarketDataSource,
            cache_ttl_seconds: int,
    ) -> None:
        self._data_source = data_source
        self._cache_ttl = cache_ttl_seconds

        self._cached_response: dict[str, Any] | None = None
        self._expires_at = 0.0

        self._lock = asyncio.Lock()

    async def list_instruments(
            self,
    ) -> tuple[dict[str, Any], bool]:
        if self._is_cache_valid():
            return self._cached_response, True

        async with self._lock:
            if self._is_cache_valid():
                return self._cached_response, True

            response = await self._data_source.list_instruments()

            self._cached_response = response
            self._expires_at = monotonic() + self._cache_ttl

            return response, False

    def _is_cache_valid(self) -> bool:
        return (
                self._cached_response is not None
                and monotonic() < self._expires_at
        )
