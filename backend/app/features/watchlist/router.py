from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select

from app.database.dependencies import DatabaseSession
from app.features.auth.dependencies import get_current_user
from app.features.auth.models import User
from app.features.market.dependencies import get_market_data_service
from app.features.market.providers.market_data_provider import display_ticker, normalize_idx_symbol
from app.features.market.services.market_data_service import MarketDataService, UNIVERSE_BY_TICKER
from app.features.watchlist.models import WatchlistItem

router = APIRouter(prefix="/watchlist", tags=["Watchlist"])


class WatchlistAddRequest(BaseModel):
    symbol: str = Field(..., min_length=2, max_length=20)
    notes: str | None = Field(default=None, max_length=255)


@router.get("")
async def get_watchlist(
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
) -> dict[str, Any]:
    rows = db.scalars(
        select(WatchlistItem)
        .where(WatchlistItem.user_id == current_user.id)
        .order_by(WatchlistItem.created_at.desc())
    ).all()

    if not rows:
        return {"total": 0, "items": []}

    instruments = await service.get_instruments()
    quote_map = {s.symbol: s for s in instruments.data}

    items: list[dict[str, Any]] = []
    for row in rows:
        q = quote_map.get(row.symbol)
        meta = UNIVERSE_BY_TICKER.get(row.symbol, {})
        items.append(
            {
                "id": str(row.id),
                "symbol": row.symbol,
                "name": q.name if q else meta.get("name", row.symbol),
                "sector": q.sector if q else meta.get("sector"),
                "last": q.last if q else None,
                "change_pct": q.change_pct if q else None,
                "sparkline": q.sparkline if q else [],
                "notes": row.notes,
                "created_at": row.created_at.isoformat(),
            }
        )

    return {"total": len(items), "items": items}


@router.post("", status_code=status.HTTP_201_CREATED)
def add_to_watchlist(
    request: WatchlistAddRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> dict[str, Any]:
    ticker = display_ticker(normalize_idx_symbol(request.symbol))
    with db.begin():
        existing = db.scalar(
            select(WatchlistItem).where(
                WatchlistItem.user_id == current_user.id,
                WatchlistItem.symbol == ticker,
            )
        )
        if existing is not None:
            return {
                "id": str(existing.id),
                "symbol": existing.symbol,
                "notes": existing.notes,
                "created_at": existing.created_at.isoformat(),
            }

        item = WatchlistItem(
            user_id=current_user.id,
            symbol=ticker,
            notes=request.notes,
        )
        db.add(item)
        db.flush()
        db.refresh(item)

    return {
        "id": str(item.id),
        "symbol": item.symbol,
        "notes": item.notes,
        "created_at": item.created_at.isoformat(),
    }


@router.delete("/{symbol}", status_code=status.HTTP_204_NO_CONTENT)
def remove_from_watchlist(
    symbol: str,
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> None:
    ticker = display_ticker(normalize_idx_symbol(symbol))
    with db.begin():
        row = db.scalar(
            select(WatchlistItem).where(
                WatchlistItem.user_id == current_user.id,
                WatchlistItem.symbol == ticker,
            )
        )
        if row is None:
            raise HTTPException(status_code=404, detail="Saham tidak ditemukan di watchlist.")
        db.delete(row)
