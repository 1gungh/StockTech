from typing import Any

import pandas as pd
import pytest

from app.features.market.providers.market_data_provider import (
    MarketDataProvider,
    MarketProviderError,
    display_ticker,
    normalize_idx_symbol,
)
from app.features.market.providers.yfinance_provider import YFinanceProvider
from app.features.market.services.market_data_service import MarketDataService


class FakeMarketProvider(MarketDataProvider):
    source_name = "fake_yfinance"

    def __init__(self, should_fail: bool = False) -> None:
        self.should_fail = should_fail
        self.calls = 0

    def get_history(
        self,
        symbol: str,
        period: str = "3mo",
        interval: str = "1d",
    ) -> list[dict[str, Any]]:
        self.calls += 1
        if self.should_fail:
            raise MarketProviderError("Upstream error", upstream_status=502)
        return [
            {
                "timestamp": "2026-11-26T00:00:00+07:00",
                "open": 9300.0,
                "high": 9450.0,
                "low": 9250.0,
                "close": 9400.0,
                "volume": 12000000,
            },
            {
                "timestamp": "2026-11-27T00:00:00+07:00",
                "open": 9400.0,
                "high": 9550.0,
                "low": 9350.0,
                "close": 9500.0,
                "volume": 15000000,
            },
        ]

    def get_stock_info(self, symbol: str) -> dict[str, Any]:
        self.calls += 1
        if self.should_fail:
            raise MarketProviderError("Upstream error", upstream_status=502)
        return {
            "symbol": display_ticker(symbol),
            "yf_symbol": symbol,
            "name": "Bank Central Asia Tbk",
            "sector": "Keuangan",
            "last": 9500.0,
            "previous_close": 9400.0,
            "change": 100.0,
            "change_pct": 1.06,
            "open": 9400.0,
            "high": 9550.0,
            "low": 9350.0,
            "volume": 15000000,
            "market_cap": 1170000000000000.0,
        }

    def get_batch_quotes(self, symbols: list[str]) -> dict[str, dict[str, Any]]:
        self.calls += 1
        if self.should_fail:
            raise MarketProviderError("Upstream error", upstream_status=502)
        return {
            sym: {
                "symbol": display_ticker(sym),
                "yf_symbol": sym,
                "last": 9500.0 if sym == "BBCA.JK" else 4200.0,
                "previous_close": 9400.0 if sym == "BBCA.JK" else 4250.0,
                "change": 100.0 if sym == "BBCA.JK" else -50.0,
                "change_pct": 1.06 if sym == "BBCA.JK" else -1.18,
                "open": 9400.0,
                "high": 9550.0,
                "low": 9350.0,
                "volume": 15000000,
                "sparkline": [9400.0, 9500.0],
                "last_bar_timestamp": "2026-11-27T00:00:00+07:00",
            }
            for sym in symbols
        }

    def search_stocks(self, query: str, limit: int = 20) -> list[dict[str, Any]]:
        if query.strip().upper() == "BRMS":
            return [
                {
                    "symbol": "BRMS",
                    "yf_symbol": "BRMS.JK",
                    "name": "Bumi Resources Minerals Tbk",
                    "sector": "Barang Baku",
                    "subsector": "Pertambangan",
                }
            ][:limit]
        return []


def test_symbol_normalization() -> None:
    assert normalize_idx_symbol("bbca") == "BBCA.JK"
    assert normalize_idx_symbol("BBCA.JK") == "BBCA.JK"
    assert normalize_idx_symbol("IHSG") == "^JKSE"
    assert normalize_idx_symbol("^JKSE") == "^JKSE"
    assert display_ticker("BBCA.JK") == "BBCA"
    assert display_ticker("^JKSE") == "IHSG"
    with pytest.raises(ValueError):
        normalize_idx_symbol("   ")


def test_yfinance_batch_quotes_handles_single_ticker_multiindex(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    columns = pd.MultiIndex.from_product(
        [["BRMS.JK"], ["Open", "High", "Low", "Close", "Volume"]]
    )
    data = pd.DataFrame(
        [
            [290.0, 300.0, 280.0, 295.0, 1000],
            [300.0, 330.0, 292.0, 324.0, 2000],
        ],
        index=pd.to_datetime(["2026-11-26", "2026-11-27"]),
        columns=columns,
    )
    monkeypatch.setattr(
        "app.features.market.providers.yfinance_provider.yf.download",
        lambda **_: data,
    )

    quotes = YFinanceProvider().get_batch_quotes(["BRMS.JK"])

    assert quotes["BRMS.JK"]["last"] == 324.0
    assert quotes["BRMS.JK"]["change"] == 29.0


@pytest.mark.anyio
async def test_market_service_caching_and_stale_fallback() -> None:
    provider = FakeMarketProvider()
    service = MarketDataService(provider=provider, quote_ttl_seconds=60, history_ttl_seconds=60)

    # First call: fresh
    res1 = await service.get_stock_history("BBCA", period="3mo", interval="1d")
    assert res1.metadata.freshness == "fresh"
    assert res1.metadata.cached is False
    assert res1.metadata.symbol == "BBCA"
    assert res1.metadata.yf_symbol == "BBCA.JK"
    assert len(res1.bars) == 2
    assert provider.calls == 1

    # Second call: cached
    res2 = await service.get_stock_history("BBCA", period="3mo", interval="1d")
    assert res2.metadata.freshness == "cached"
    assert res2.metadata.cached is True
    assert provider.calls == 1

    # Force expiry and simulate provider failure -> stale fallback
    for entry in service._cache.values():
        entry.expires_at = -1.0
    provider.should_fail = True

    res3 = await service.get_stock_history("BBCA", period="3mo", interval="1d")
    assert res3.metadata.freshness == "stale"
    assert res3.metadata.cached is True
    assert len(res3.bars) == 2


@pytest.mark.anyio
async def test_market_summary_and_movers() -> None:
    provider = FakeMarketProvider()
    service = MarketDataService(provider=provider)

    summary = await service.get_market_summary()
    assert summary.index_name == "IHSG"
    assert summary.metadata.yf_symbol == "^JKSE"
    assert summary.foreign_net_flow_available is False
    assert summary.breadth_available is False
    assert summary.last == 9500.0

    gainers = await service.get_movers(category="gainers", limit=5)
    assert gainers.category == "gainers"
    assert gainers.items[0].symbol == "BBCA"

    losers = await service.get_movers(category="losers", limit=5)
    assert losers.items[0].change_pct == -1.18


@pytest.mark.anyio
async def test_search_includes_provider_listed_idx_stocks_outside_curated_universe() -> None:
    service = MarketDataService(provider=FakeMarketProvider())

    result = await service.search_stocks("BRMS")

    assert result.total == 1
    assert result.items[0].symbol == "BRMS"
    assert result.items[0].yf_symbol == "BRMS.JK"
    assert result.metadata is not None
    assert result.metadata.source == "fake_yfinance"
