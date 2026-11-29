from datetime import datetime
import logging
import math
from typing import Any

import pandas as pd
import yfinance as yf

from app.features.market.providers.market_data_provider import (
    JAKARTA_TZ,
    MarketDataProvider,
    MarketProviderError,
    display_ticker,
    normalize_idx_symbol,
)

logger = logging.getLogger(__name__)

# Valid periods and intervals supported by YFinance
VALID_PERIODS = {"5d", "1mo", "3mo", "6mo", "1y", "2y", "5y"}
VALID_INTERVALS = {"1d", "1wk", "1mo"}


def _safe_float(value: Any) -> float | None:
    if value is None:
        return None
    try:
        f = float(value)
        if math.isnan(f) or math.isinf(f):
            return None
        return f
    except (TypeError, ValueError):
        return None


def _safe_int(value: Any) -> int | None:
    if value is None:
        return None
    try:
        f = float(value)
        if math.isnan(f) or math.isinf(f):
            return None
        return int(f)
    except (TypeError, ValueError):
        return None


def _to_jakarta_iso(ts: Any) -> str:
    if isinstance(ts, pd.Timestamp):
        if ts.tzinfo is None:
            dt = ts.to_pydatetime().replace(tzinfo=JAKARTA_TZ)
        else:
            dt = ts.tz_convert(JAKARTA_TZ).to_pydatetime()
        return dt.isoformat()
    if isinstance(ts, datetime):
        if ts.tzinfo is None:
            return ts.replace(tzinfo=JAKARTA_TZ).isoformat()
        return ts.astimezone(JAKARTA_TZ).isoformat()
    return str(ts)


class YFinanceProvider(MarketDataProvider):
    """Market data provider powered by yfinance for IDX (*.JK) and IHSG (^JKSE)."""

    source_name = "yfinance"

    def __init__(self, timeout_seconds: float = 15.0) -> None:
        self._timeout = timeout_seconds

    def get_history(
        self,
        symbol: str,
        period: str = "3mo",
        interval: str = "1d",
    ) -> list[dict[str, Any]]:
        yf_symbol = normalize_idx_symbol(symbol)
        if period not in VALID_PERIODS:
            raise MarketProviderError(
                f"Unsupported period '{period}'. Allowed: {sorted(VALID_PERIODS)}",
                upstream_status=400,
            )
        if interval not in VALID_INTERVALS:
            raise MarketProviderError(
                f"Unsupported interval '{interval}'. Allowed: {sorted(VALID_INTERVALS)}",
                upstream_status=400,
            )

        try:
            ticker = yf.Ticker(yf_symbol)
            df = ticker.history(
                period=period,
                interval=interval,
                auto_adjust=False,
                timeout=self._timeout,
            )
        except Exception as exc:
            logger.warning("YFinance history fetch failed for %s: %s", yf_symbol, exc)
            raise MarketProviderError(
                f"Failed to fetch historical data for {yf_symbol}.",
                upstream_status=502,
            ) from exc

        if df is None or df.empty:
            raise MarketProviderError(
                f"No historical data returned for {yf_symbol}.",
                upstream_status=404,
            )

        return self._normalize_dataframe(df)

    def _normalize_dataframe(self, df: pd.DataFrame) -> list[dict[str, Any]]:
        bars: list[dict[str, Any]] = []
        df = df.sort_index()

        for idx, row in df.iterrows():
            close = _safe_float(row.get("Close"))
            open_p = _safe_float(row.get("Open"))
            high = _safe_float(row.get("High"))
            low = _safe_float(row.get("Low"))
            volume = _safe_int(row.get("Volume")) or 0

            # Skip invalid bars
            if close is None or close <= 0:
                continue
            if open_p is None or open_p <= 0:
                open_p = close
            if high is None or high <= 0:
                high = max(open_p, close)
            if low is None or low <= 0:
                low = min(open_p, close)

            bars.append(
                {
                    "timestamp": _to_jakarta_iso(idx),
                    "open": round(open_p, 2),
                    "high": round(high, 2),
                    "low": round(low, 2),
                    "close": round(close, 2),
                    "volume": max(0, volume),
                }
            )

        if not bars:
            raise MarketProviderError(
                "Historical data contained no valid OHLCV bars.",
                upstream_status=404,
            )

        return bars

    def get_stock_info(self, symbol: str) -> dict[str, Any]:
        yf_symbol = normalize_idx_symbol(symbol)
        bars = self.get_history(yf_symbol, period="5d", interval="1d")
        latest = bars[-1]
        prev_close = bars[-2]["close"] if len(bars) >= 2 else latest["open"]
        change = latest["close"] - prev_close
        change_pct = (change / prev_close * 100.0) if prev_close > 0 else 0.0

        info: dict[str, Any] = {}
        try:
            ticker = yf.Ticker(yf_symbol)
            raw_info = ticker.info
            if isinstance(raw_info, dict):
                info = raw_info
        except Exception as exc:
            logger.info("YFinance .info unavailable for %s: %s", yf_symbol, exc)

        return {
            "symbol": display_ticker(yf_symbol),
            "yf_symbol": yf_symbol,
            "name": info.get("longName") or info.get("shortName") or display_ticker(yf_symbol),
            "sector": info.get("sector"),
            "subsector": info.get("industry"),
            "currency": info.get("currency") or "IDR",
            "last": latest["close"],
            "previous_close": round(prev_close, 2),
            "change": round(change, 2),
            "change_pct": round(change_pct, 2),
            "open": latest["open"],
            "high": latest["high"],
            "low": latest["low"],
            "volume": latest["volume"],
            "market_cap": _safe_float(info.get("marketCap")),
            "shares_outstanding": _safe_int(info.get("sharesOutstanding")),
            "pe_ratio": _safe_float(info.get("trailingPE")),
            "pb_ratio": _safe_float(info.get("priceToBook")),
            "roe": _safe_float(info.get("returnOnEquity")),
            "dividend_yield": _safe_float(info.get("dividendYield")),
            "week_52_high": _safe_float(info.get("fiftyTwoWeekHigh")),
            "week_52_low": _safe_float(info.get("fiftyTwoWeekLow")),
            "last_bar_timestamp": latest["timestamp"],
        }

    def get_batch_quotes(self, symbols: list[str]) -> dict[str, dict[str, Any]]:
        if not symbols:
            return {}

        yf_symbols = [normalize_idx_symbol(s) for s in symbols]
        try:
            df = yf.download(
                tickers=yf_symbols,
                period="5d",
                interval="1d",
                group_by="ticker",
                auto_adjust=False,
                progress=False,
                threads=True,
                timeout=self._timeout,
            )
        except Exception as exc:
            logger.warning("YFinance batch download failed: %s", exc)
            raise MarketProviderError(
                "Failed to fetch batch market quotes.",
                upstream_status=502,
            ) from exc

        if df is None or df.empty:
            raise MarketProviderError(
                "No batch quote data returned by provider.",
                upstream_status=502,
            )

        quotes: dict[str, dict[str, Any]] = {}
        single_ticker = len(yf_symbols) == 1

        for yf_sym in yf_symbols:
            try:
                if isinstance(df.columns, pd.MultiIndex):
                    ticker_levels = [
                        level
                        for level in range(df.columns.nlevels)
                        if yf_sym in df.columns.get_level_values(level)
                    ]
                    if not ticker_levels:
                        continue
                    sub_df = df.xs(yf_sym, axis=1, level=ticker_levels[0])
                else:
                    if not single_ticker:
                        continue
                    sub_df = df
                if sub_df is None or sub_df.empty:
                    continue
                bars = self._normalize_dataframe(sub_df.dropna(subset=["Close"]))
                if not bars:
                    continue
                latest = bars[-1]
                prev_close = bars[-2]["close"] if len(bars) >= 2 else latest["open"]
                change = latest["close"] - prev_close
                change_pct = (change / prev_close * 100.0) if prev_close > 0 else 0.0
                quotes[yf_sym] = {
                    "symbol": display_ticker(yf_sym),
                    "yf_symbol": yf_sym,
                    "last": latest["close"],
                    "previous_close": round(prev_close, 2),
                    "change": round(change, 2),
                    "change_pct": round(change_pct, 2),
                    "open": latest["open"],
                    "high": latest["high"],
                    "low": latest["low"],
                    "volume": latest["volume"],
                    "sparkline": [b["close"] for b in bars[-5:]],
                    "last_bar_timestamp": latest["timestamp"],
                }
            except Exception as exc:
                logger.debug("Skipping %s in batch quotes: %s", yf_sym, exc)
                continue

        return quotes

    def search_stocks(self, query: str, limit: int = 20) -> list[dict[str, Any]]:
        cleaned = query.strip()
        if not cleaned:
            return []

        try:
            search = yf.Search(
                cleaned,
                max_results=min(max(limit * 2, 8), 50),
                news_count=0,
                lists_count=0,
                include_cb=False,
                enable_fuzzy_query=True,
                timeout=self._timeout,
            )
        except Exception as exc:
            logger.warning("YFinance symbol search failed for %r: %s", cleaned, exc)
            raise MarketProviderError(
                "Failed to search Yahoo Finance listings.",
                upstream_status=502,
            ) from exc

        results: list[dict[str, Any]] = []
        seen: set[str] = set()
        for quote in search.quotes:
            symbol = quote.get("symbol")
            exchange = quote.get("exchange")
            if (
                not isinstance(symbol, str)
                or not symbol.upper().endswith(".JK")
                or exchange != "JKT"
                or symbol.upper() in seen
            ):
                continue
            seen.add(symbol.upper())
            results.append(
                {
                    "symbol": display_ticker(symbol),
                    "yf_symbol": symbol.upper(),
                    "name": quote.get("longname") or quote.get("shortname") or display_ticker(symbol),
                    "sector": quote.get("sectorDisp") or quote.get("sector"),
                    "subsector": quote.get("industryDisp") or quote.get("industry"),
                }
            )
            if len(results) >= limit:
                break

        return results
