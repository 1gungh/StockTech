import logging
from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query, Response

from app.features.ai.trading_plan import map_freshness_to_data_status
from app.features.market.dependencies import get_market_data_service
from app.features.market.providers.market_data_provider import MarketProviderError, display_ticker, normalize_idx_symbol
from app.features.market.schemas.market_data import (
    MarketInstrumentsResponse,
    MarketMoversResponse,
    MarketSummaryResponse,
    StockHistoryResponse,
    StockInfoResponse,
    StockSearchResponse,
)
from app.features.market.services.market_data_service import (
    IDX_BOARDS,
    IDX_SECTORS,
    IDX_STOCK_MASTER,
    IDX_STOCK_MASTER_SOURCE,
    MarketDataService,
)

logger = logging.getLogger(__name__)

market_router = APIRouter(
    prefix="/market",
    tags=["Market Data"],
)

stocks_router = APIRouter(
    prefix="/stocks",
    tags=["Stocks"],
)

charts_router = APIRouter(
    prefix="/charts",
    tags=["Charts"],
)

_RANGE_TO_PERIOD: dict[str, str] = {
    "1D": "5d",
    "1W": "5d",
    "1M": "1mo",
    "3M": "3mo",
    "6M": "6mo",
    "1Y": "1y",
    "3Y": "3y",
    "5Y": "5y",
    "MAX": "max",
}

_VALID_INTERVALS = {"1m", "5m", "15m", "30m", "1h", "1d", "1wk", "1mo"}
_INTRADAY_INTERVALS = {"1m", "5m", "15m", "30m", "1h"}


def _handle_provider_error(error: MarketProviderError) -> HTTPException:
    logger.error("Market provider error (%s): %s", error.upstream_status, error.message)
    status_map = {
        400: 400,
        404: 404,
        429: 503,
        503: 503,
        504: 504,
    }
    status_code = status_map.get(error.upstream_status, 502)
    return HTTPException(status_code=status_code, detail=error.message)


def _set_headers(response: Response, source: str, freshness: str, cached: bool) -> None:
    response.headers["X-Data-Source"] = source
    response.headers["X-Data-Freshness"] = freshness
    response.headers["X-Cache"] = "HIT" if cached else "MISS"


@market_router.get(
    "/instruments",
    response_model=MarketInstrumentsResponse,
    summary="Get tracked IDX instruments (supports full 951+ paginated IDX universe)",
)
async def get_instruments(
    response: Response,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=30, ge=1, le=100),
    sector: str | None = Query(default=None, max_length=60),
    board: str | None = Query(default=None, max_length=40),
    q: str | None = Query(default=None, max_length=50),
    with_quotes: bool = Query(default=True),
) -> MarketInstrumentsResponse:
    try:
        result = await service.get_stock_universe(
            page=page,
            limit=limit,
            sector=sector,
            board=board,
            q=q,
            with_quotes=with_quotes,
        )
        _set_headers(response, result.metadata.source, result.metadata.freshness, result.metadata.cached)
        return result
    except MarketProviderError as error:
        raise _handle_provider_error(error) from error


@stocks_router.get(
    "/universe",
    response_model=MarketInstrumentsResponse,
    summary="Get full paginated IDX stock master universe (951+ equities)",
)
async def get_stock_universe(
    response: Response,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=30, ge=1, le=100),
    sector: str | None = Query(default=None, max_length=60),
    board: str | None = Query(default=None, max_length=40),
    q: str | None = Query(default=None, max_length=50),
    with_quotes: bool = Query(default=True),
) -> MarketInstrumentsResponse:
    try:
        result = await service.get_stock_universe(
            page=page,
            limit=limit,
            sector=sector,
            board=board,
            q=q,
            with_quotes=with_quotes,
        )
        _set_headers(response, result.metadata.source, result.metadata.freshness, result.metadata.cached)
        return result
    except MarketProviderError as error:
        raise _handle_provider_error(error) from error


@market_router.get(
    "/summary",
    response_model=MarketSummaryResponse,
    summary="Get IHSG (^JKSE) market summary",
)
async def get_market_summary(
    response: Response,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
) -> MarketSummaryResponse:
    try:
        result = await service.get_market_summary()
        _set_headers(response, result.metadata.source, result.metadata.freshness, result.metadata.cached)
        return result
    except MarketProviderError as error:
        raise _handle_provider_error(error) from error


@market_router.get(
    "/movers",
    response_model=MarketMoversResponse,
    summary="Get top gainers, losers, or volume movers",
)
async def get_market_movers(
    response: Response,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
    category: str = Query(default="gainers", pattern="^(gainers|losers|volume)$"),
    limit: int = Query(default=10, ge=1, le=30),
) -> MarketMoversResponse:
    try:
        result = await service.get_movers(category=category, limit=limit)
        _set_headers(response, result.metadata.source, result.metadata.freshness, result.metadata.cached)
        return result
    except MarketProviderError as error:
        raise _handle_provider_error(error) from error


@stocks_router.get(
    "/search",
    response_model=StockSearchResponse,
    summary="Search IDX stocks by ticker or name",
)
async def search_stocks(
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
    q: str = Query(default="", max_length=50),
) -> StockSearchResponse:
    try:
        return await service.search_stocks(q)
    except MarketProviderError as error:
        raise _handle_provider_error(error) from error


@stocks_router.get(
    "/{symbol}/info",
    response_model=StockInfoResponse,
    summary="Get stock info and fundamentals",
)
async def get_stock_info(
    symbol: str,
    response: Response,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
) -> StockInfoResponse:
    try:
        result = await service.get_stock_info(symbol)
        _set_headers(response, result.metadata.source, result.metadata.freshness, result.metadata.cached)
        return result
    except ValueError as error:
        raise HTTPException(status_code=400, detail=str(error)) from error
    except MarketProviderError as error:
        raise _handle_provider_error(error) from error


@stocks_router.get(
    "/{symbol}/history",
    response_model=StockHistoryResponse,
    summary="Get historical OHLCV bars",
)
async def get_stock_history(
    symbol: str,
    response: Response,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
    period: str = Query(default="3mo"),
    interval: str = Query(default="1d"),
) -> StockHistoryResponse:
    try:
        result = await service.get_stock_history(symbol, period=period, interval=interval)
        _set_headers(response, result.metadata.source, result.metadata.freshness, result.metadata.cached)
        return result
    except ValueError as error:
        raise HTTPException(status_code=400, detail=str(error)) from error
    except MarketProviderError as error:
        raise _handle_provider_error(error) from error


@stocks_router.get(
    "/coverage",
    summary="Get current IDX stock master coverage status",
)
def get_stock_coverage() -> dict[str, Any]:
    board_counts: dict[str, int] = {}
    for item in IDX_STOCK_MASTER:
        b = str(item.get("board") or "Lainnya")
        board_counts[b] = board_counts.get(b, 0) + 1

    return {
        "tracked_universe_count": len(IDX_STOCK_MASTER),
        "full_idx_coverage_verified": len(IDX_STOCK_MASTER) >= 800,
        "stock_master_source": IDX_STOCK_MASTER_SOURCE,
        "provider": "yfinance",
        "boards": IDX_BOARDS,
        "board_counts": board_counts,
        "sectors": IDX_SECTORS,
        "note": (
            f"Memuat {len(IDX_STOCK_MASTER)} emiten aktif BEI dari dataset open-source gratis "
            f"({IDX_STOCK_MASTER_SOURCE}) lintas seluruh papan pencatatan (Utama, Pengembangan, "
            "Akselerasi, Ekonomi Baru, Pemantauan Khusus), dengan data harga & OHLCV gratis dari Yahoo Finance."
        ),
    }


@charts_router.get(
    "/{ticker}/available-timeframes",
    summary="Get available chart intervals and ranges for a ticker",
)
def get_available_timeframes(ticker: str) -> dict[str, Any]:
    try:
        sym = display_ticker(normalize_idx_symbol(ticker))
    except ValueError as error:
        raise HTTPException(status_code=400, detail=str(error)) from error

    return {
        "symbol": sym,
        "provider": "yfinance",
        "intervals": [
            {"interval": "5m", "label": "5 Menit", "max_range": "1D", "intraday": True},
            {"interval": "15m", "label": "15 Menit", "max_range": "1W", "intraday": True},
            {"interval": "30m", "label": "30 Menit", "max_range": "1W", "intraday": True},
            {"interval": "1h", "label": "1 Jam", "max_range": "1M", "intraday": True},
            {"interval": "1d", "label": "Harian", "max_range": "MAX", "intraday": False},
            {"interval": "1wk", "label": "Mingguan", "max_range": "MAX", "intraday": False},
            {"interval": "1mo", "label": "Bulanan", "max_range": "MAX", "intraday": False},
        ],
        "ranges": list(_RANGE_TO_PERIOD.keys()),
    }


@charts_router.get(
    "/{ticker}/ohlcv",
    summary="Get OHLCV chart bars with transparent data status",
)
async def get_chart_ohlcv(
    ticker: str,
    response: Response,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
    range_: str = Query(default="3M", alias="range"),
    interval: str = Query(default="1d"),
) -> dict[str, Any]:
    range_upper = range_.strip().upper()
    if range_upper not in _RANGE_TO_PERIOD:
        raise HTTPException(
            status_code=400,
            detail=f"Rentang tidak didukung: {range_}. Pilih salah satu dari {', '.join(_RANGE_TO_PERIOD.keys())}.",
        )
    if interval not in _VALID_INTERVALS:
        raise HTTPException(
            status_code=400,
            detail=f"Interval tidak didukung: {interval}.",
        )
    if interval in _INTRADAY_INTERVALS and range_upper not in ("1D", "1W", "1M"):
        raise HTTPException(
            status_code=422,
            detail=f"Interval intraday {interval} tidak tersedia untuk rentang {range_upper}.",
        )

    period = _RANGE_TO_PERIOD[range_upper]
    try:
        result = await service.get_stock_history(ticker, period=period, interval=interval)
        _set_headers(response, result.metadata.source, result.metadata.freshness, result.metadata.cached)
    except ValueError as error:
        raise HTTPException(status_code=400, detail=str(error)) from error
    except MarketProviderError as error:
        raise _handle_provider_error(error) from error

    bars = [b.model_dump() for b in result.bars]
    data_status = map_freshness_to_data_status(result.metadata.freshness, result.metadata.source)
    if not bars:
        data_status = "UNAVAILABLE"

    last = bars[-1]["close"] if bars else None
    previous_close = bars[-2]["close"] if len(bars) >= 2 else (bars[0]["open"] if bars else None)
    change = round(last - previous_close, 2) if (last is not None and previous_close is not None) else None
    change_pct = (
        round((change / previous_close) * 100.0, 2)
        if (change is not None and previous_close and previous_close > 0)
        else None
    )

    return {
        "symbol": result.metadata.symbol,
        "range": range_upper,
        "interval": interval,
        "data_status": data_status,
        "metadata": result.metadata.model_dump(),
        "bars": bars,
        "previous_close": previous_close,
        "last": last,
        "change": change,
        "change_pct": change_pct,
    }
