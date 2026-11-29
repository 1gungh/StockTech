from typing import Annotated, Any
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select

from app.database.dependencies import DatabaseSession
from app.features.auth.dependencies import get_current_user
from app.features.auth.models import User
from app.features.market.dependencies import get_market_data_service
from app.features.market.providers.market_data_provider import display_ticker, normalize_idx_symbol
from app.features.market.services.market_data_service import MarketDataService, UNIVERSE_BY_TICKER
from app.features.portfolio.models import PortfolioTransaction

router = APIRouter(prefix="/portfolio", tags=["Portfolio"])


class CreateTransactionRequest(BaseModel):
    symbol: str = Field(..., min_length=2, max_length=20)
    tx_type: str = Field(..., pattern="^(BUY|SELL)$")
    quantity: int = Field(..., gt=0)  # Number of shares (lembar)
    price: float = Field(..., gt=0)
    fee: float = Field(default=0.0, ge=0)
    notes: str | None = Field(default=None, max_length=255)


def _compute_holdings(transactions: list[PortfolioTransaction]) -> tuple[dict[str, dict[str, Any]], float]:
    holdings: dict[str, dict[str, Any]] = {}
    total_realized_pnl = 0.0

    for tx in sorted(transactions, key=lambda t: t.executed_at):
        sym = tx.symbol
        if sym not in holdings:
            holdings[sym] = {"quantity": 0, "total_cost": 0.0, "average_price": 0.0, "realized_pnl": 0.0}
        h = holdings[sym]

        if tx.tx_type == "BUY":
            h["total_cost"] += tx.quantity * tx.price + tx.fee
            h["quantity"] += tx.quantity
            h["average_price"] = h["total_cost"] / h["quantity"] if h["quantity"] > 0 else 0.0
        elif tx.tx_type == "SELL":
            if tx.quantity > h["quantity"]:
                raise ValueError(f"Jumlah jual {sym} melebihi kepemilikan ({h['quantity']} lembar).")
            avg = h["average_price"]
            proceeds = tx.quantity * tx.price - tx.fee
            cost_basis = tx.quantity * avg
            realized = proceeds - cost_basis
            h["realized_pnl"] += realized
            total_realized_pnl += realized
            h["quantity"] -= tx.quantity
            h["total_cost"] = h["quantity"] * avg

    active = {k: v for k, v in holdings.items() if v["quantity"] > 0}
    return active, total_realized_pnl


@router.get("")
async def get_portfolio(
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
) -> dict[str, Any]:
    txs = db.scalars(
        select(PortfolioTransaction)
        .where(PortfolioTransaction.user_id == current_user.id)
        .order_by(PortfolioTransaction.executed_at.asc())
    ).all()

    active_holdings, realized_pnl = _compute_holdings(list(txs))
    instruments = await service.get_instruments()
    quote_map = {s.symbol: s for s in instruments.data}

    total_invested = 0.0
    total_market_value = 0.0
    holding_items: list[dict[str, Any]] = []

    for sym, h in active_holdings.items():
        q = quote_map.get(sym)
        current_price = q.last if (q and q.last is not None) else h["average_price"]
        invested = h["quantity"] * h["average_price"]
        market_val = h["quantity"] * current_price
        unrealized = market_val - invested
        unrealized_pct = (unrealized / invested * 100.0) if invested > 0 else 0.0

        total_invested += invested
        total_market_value += market_val

        holding_items.append(
            {
                "symbol": sym,
                "name": q.name if q else UNIVERSE_BY_TICKER.get(sym, {}).get("name", sym),
                "quantity": h["quantity"],
                "average_price": round(h["average_price"], 2),
                "current_price": round(current_price, 2),
                "price_available": q is not None and q.last is not None,
                "invested_capital": round(invested, 2),
                "market_value": round(market_val, 2),
                "unrealized_pnl": round(unrealized, 2),
                "unrealized_pnl_pct": round(unrealized_pct, 2),
            }
        )

    for item in holding_items:
        item["allocation_pct"] = (
            round(item["market_value"] / total_market_value * 100.0, 2)
            if total_market_value > 0
            else 0.0
        )

    total_unrealized = total_market_value - total_invested
    total_unrealized_pct = (total_unrealized / total_invested * 100.0) if total_invested > 0 else 0.0

    return {
        "summary": {
            "total_market_value": round(total_market_value, 2),
            "total_invested_capital": round(total_invested, 2),
            "unrealized_pnl": round(total_unrealized, 2),
            "unrealized_pnl_pct": round(total_unrealized_pct, 2),
            "realized_pnl": round(realized_pnl, 2),
            "holdings_count": len(holding_items),
            "note": "Pencatatan portofolio manual (tidak terhubung ke broker).",
        },
        "holdings": holding_items,
    }


@router.get("/transactions")
def list_transactions(
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> list[dict[str, Any]]:
    rows = db.scalars(
        select(PortfolioTransaction)
        .where(PortfolioTransaction.user_id == current_user.id)
        .order_by(PortfolioTransaction.executed_at.desc())
    ).all()
    return [
        {
            "id": str(r.id),
            "symbol": r.symbol,
            "tx_type": r.tx_type,
            "quantity": r.quantity,
            "price": r.price,
            "fee": r.fee,
            "notes": r.notes,
            "executed_at": r.executed_at.isoformat(),
        }
        for r in rows
    ]


@router.post("/transactions", status_code=status.HTTP_201_CREATED)
def add_transaction(
    request: CreateTransactionRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> dict[str, Any]:
    ticker = display_ticker(normalize_idx_symbol(request.symbol))

    with db.begin():
        existing = list(
            db.scalars(
                select(PortfolioTransaction).where(PortfolioTransaction.user_id == current_user.id)
            ).all()
        )
        tx = PortfolioTransaction(
            user_id=current_user.id,
            symbol=ticker,
            tx_type=request.tx_type,
            quantity=request.quantity,
            price=request.price,
            fee=request.fee,
            notes=request.notes,
        )
        try:
            _compute_holdings(existing + [tx])
        except ValueError as exc:
            raise HTTPException(status_code=400, detail=str(exc)) from exc

        db.add(tx)
        db.flush()
        db.refresh(tx)

    return {
        "id": str(tx.id),
        "symbol": tx.symbol,
        "tx_type": tx.tx_type,
        "quantity": tx.quantity,
        "price": tx.price,
        "fee": tx.fee,
        "notes": tx.notes,
        "executed_at": tx.executed_at.isoformat(),
    }


@router.delete("/transactions/{tx_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_transaction(
    tx_id: UUID,
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> None:
    with db.begin():
        row = db.scalar(
            select(PortfolioTransaction).where(
                PortfolioTransaction.id == tx_id,
                PortfolioTransaction.user_id == current_user.id,
            )
        )
        if row is None:
            raise HTTPException(status_code=404, detail="Transaksi tidak ditemukan.")
        db.delete(row)
