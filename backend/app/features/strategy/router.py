from typing import Annotated, Any
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select

from app.database.dependencies import DatabaseSession
from app.features.auth.dependencies import get_current_user
from app.features.auth.models import User
from app.features.market.dependencies import get_market_data_service
from app.features.market.providers.market_data_provider import MarketProviderError, display_ticker, normalize_idx_symbol
from app.features.market.services.market_data_service import MarketDataService
from app.features.strategy.backtester import run_backtest
from app.features.strategy.models import BacktestRun, Strategy

router = APIRouter(prefix="/strategies", tags=["Strategy Lab"])


class BacktestRequest(BaseModel):
    symbol: str = Field(..., min_length=2, max_length=20)
    period: str = Field(default="1y")
    indicator_type: str = Field(
        default="EMA_CROSSOVER",
        pattern="^(EMA_CROSSOVER|SMA_CROSSOVER|RSI_MEAN_REVERSION|MACD_SIGNAL|BOLLINGER_REVERSION)$",
    )
    parameters: dict[str, Any] = Field(default_factory=dict)
    initial_capital: float = Field(default=100_000_000.0, gt=0)
    buy_fee_pct: float = Field(default=0.15, ge=0, le=5)
    sell_fee_pct: float = Field(default=0.25, ge=0, le=5)
    slippage_pct: float = Field(default=0.10, ge=0, le=5)


class SaveStrategyRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    symbol: str = Field(..., min_length=2, max_length=20)
    indicator_type: str = Field(..., min_length=2, max_length=50)
    parameters: dict[str, Any] = Field(default_factory=dict)


@router.post("/backtest")
async def execute_backtest(
    request: BacktestRequest,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
) -> dict[str, Any]:
    try:
        yf_sym = normalize_idx_symbol(request.symbol)
        history = await service.get_stock_history(yf_sym, period=request.period, interval="1d")
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except MarketProviderError as exc:
        raise HTTPException(status_code=exc.upstream_status, detail=exc.message) from exc

    try:
        result = run_backtest(
            [b.model_dump() for b in history.bars],
            indicator_type=request.indicator_type,
            parameters=request.parameters,
            initial_capital=request.initial_capital,
            buy_fee_pct=request.buy_fee_pct,
            sell_fee_pct=request.sell_fee_pct,
            slippage_pct=request.slippage_pct,
        )
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc

    return {
        "symbol": display_ticker(yf_sym),
        "yf_symbol": yf_sym,
        "period": request.period,
        "metadata": history.metadata.model_dump(),
        "backtest": result,
    }


@router.get("")
def list_strategies(
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> list[dict[str, Any]]:
    stmt = select(Strategy).where(Strategy.user_id == current_user.id).order_by(Strategy.created_at.desc())
    rows = db.scalars(stmt).all()
    return [
        {
            "id": str(r.id),
            "name": r.name,
            "symbol": r.symbol,
            "indicator_type": r.indicator_type,
            "parameters": r.parameters,
            "created_at": r.created_at.isoformat(),
        }
        for r in rows
    ]


@router.post("", status_code=status.HTTP_201_CREATED)
def save_strategy(
    request: SaveStrategyRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> dict[str, Any]:
    with db.begin():
        strategy = Strategy(
            user_id=current_user.id,
            name=request.name.strip(),
            symbol=display_ticker(normalize_idx_symbol(request.symbol)),
            indicator_type=request.indicator_type,
            parameters=request.parameters,
        )
        db.add(strategy)
        db.flush()
        db.refresh(strategy)
    return {
        "id": str(strategy.id),
        "name": strategy.name,
        "symbol": strategy.symbol,
        "indicator_type": strategy.indicator_type,
        "parameters": strategy.parameters,
        "created_at": strategy.created_at.isoformat(),
    }


@router.delete("/{strategy_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_strategy(
    strategy_id: UUID,
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> None:
    with db.begin():
        row = db.scalar(
            select(Strategy).where(Strategy.id == strategy_id, Strategy.user_id == current_user.id)
        )
        if row is None:
            raise HTTPException(status_code=404, detail="Strategi tidak ditemukan.")
        db.delete(row)
