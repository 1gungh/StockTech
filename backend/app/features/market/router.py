import logging
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, Response

from app.features.market.dependencies import get_market_data_service
from app.features.market.providers.market_data_provider import MarketProviderError
from app.features.market.schemas.market_data import (
    MarketInstrumentsResponse,
    MarketMoversResponse,
    MarketSummaryResponse,
    StockHistoryResponse,
    StockInfoResponse,
    StockSearchResponse,
)
from app.features.market.services.market_data_service import MarketDataService

logger = logging.getLogger(__name__)

market_router = APIRouter(
    prefix="/market",
    tags=["Market Data"],
)

stocks_router = APIRouter(
    prefix="/stocks",
    tags=["Stocks"],
)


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
    summary="Get tracked IDX instruments",
)
async def get_instruments(
    response: Response,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
) -> MarketInstrumentsResponse:
    try:
        result = await service.get_instruments()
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
