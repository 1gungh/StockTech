
import logging
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Response

from app.features.market.data.datasources.idx_market_data_source import (
    MarketProviderError,
)

from app.features.market.dependencies import get_market_service
from app.features.market.services.market_service import MarketService


logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/market",
    tags=["Market Data"],
)


@router.get(
    "/instruments",
    summary="Get IDX instruments",
    description="Retrieve the list of IDX instruments.",
)
async def get_instruments(
        response: Response,
        service: Annotated[
            MarketService,
            Depends(get_market_service),
        ],
):
    try:
        result, cache_hit = await service.list_instruments()

        response.headers["X-Data-Source"] = "api.co.id"
        response.headers["X-Cache"] = (
            "HIT" if cache_hit else "MISS"
        )

        return result

    except MarketProviderError as error:
        logger.error(
            "Market provider request failed: %s",
            error.message,
        )

        if error.upstream_status == 429:
            status_code = 503
            detail = "Market provider rate limit reached."

        elif error.upstream_status == 504:
            status_code = 504
            detail = "Market provider timed out."

        elif error.upstream_status == 503:
            status_code = 503
            detail = "Market provider is unavailable."

        else:
            status_code = 502
            detail = "Unable to retrieve market data."

        raise HTTPException(
            status_code=status_code,
            detail=detail,
        ) from error
