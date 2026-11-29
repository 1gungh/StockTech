from abc import ABC, abstractmethod
from datetime import datetime
from typing import Any
from zoneinfo import ZoneInfo

JAKARTA_TZ = ZoneInfo("Asia/Jakarta")


class MarketProviderError(Exception):
    """Represents an error from a market data provider."""

    def __init__(
        self,
        message: str,
        upstream_status: int = 502,
    ) -> None:
        self.message = message
        self.upstream_status = upstream_status
        super().__init__(message)


def now_jakarta() -> datetime:
    return datetime.now(JAKARTA_TZ)


def normalize_idx_symbol(raw_symbol: str) -> str:
    """Normalize an IDX ticker to Yahoo Finance convention (*.JK or ^JKSE)."""
    cleaned = raw_symbol.strip().upper()
    if not cleaned:
        raise ValueError("Ticker symbol cannot be empty.")
    if cleaned in ("IHSG", "^JKSE", "JKSE"):
        return "^JKSE"
    if cleaned.startswith("^") or cleaned.endswith(".JK"):
        return cleaned
    return f"{cleaned}.JK"


def display_ticker(yf_symbol: str) -> str:
    """Convert Yahoo Finance symbol (e.g. BBCA.JK) to display ticker (BBCA)."""
    upper = yf_symbol.strip().upper()
    if upper == "^JKSE":
        return "IHSG"
    if upper.endswith(".JK"):
        return upper[:-3]
    return upper


class MarketDataProvider(ABC):
    """Abstract interface for market data providers (YFinance, future licensed IDX feed)."""

    source_name: str = "unknown"

    @abstractmethod
    def get_history(
        self,
        symbol: str,
        period: str = "3mo",
        interval: str = "1d",
    ) -> list[dict[str, Any]]:
        """Fetch historical OHLCV bars for a normalized symbol."""

    @abstractmethod
    def get_stock_info(self, symbol: str) -> dict[str, Any]:
        """Fetch stock quote and available company/fundamental metadata."""

    @abstractmethod
    def get_batch_quotes(self, symbols: list[str]) -> dict[str, dict[str, Any]]:
        """Fetch latest quote summaries for multiple normalized symbols."""

    def search_stocks(self, query: str, limit: int = 20) -> list[dict[str, Any]]:
        """Search provider-listed equities; providers may return no search results."""
        return []
