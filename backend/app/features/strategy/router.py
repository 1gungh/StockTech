from __future__ import annotations

from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials
from pydantic import BaseModel, Field
from sqlalchemy import select

from app.core.security import decode_access_token
from app.database.dependencies import DatabaseSession
from app.features.ai.trading_plan import map_freshness_to_data_status
from app.features.auth.dependencies import bearer_scheme, get_current_user
from app.features.auth.models import User
from app.features.auth.repositories.auth_repository import AuthRepository
from app.features.market.dependencies import get_market_data_service
from app.features.market.providers.market_data_provider import (
    MarketProviderError,
    display_ticker,
    normalize_idx_symbol,
)
from app.features.market.services.market_data_service import MarketDataService
from app.features.strategy.backtester import run_rule_backtest
from app.features.strategy.models import BacktestRun, SimulationRun, Strategy
from app.features.strategy.simulator import run_monte_carlo_simulation

router = APIRouter(prefix="/strategies", tags=["Strategy Lab"])


def _get_optional_user(
    db: DatabaseSession,
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer_scheme)],
) -> User | None:
    if credentials is None:
        return None
    try:
        payload = decode_access_token(credentials.credentials)
        user_id = UUID(payload["sub"])
        user = AuthRepository(db).get_user_by_id(user_id)
        if user and user.is_active:
            return user
    except Exception:
        return None
    return None


class ConditionItem(BaseModel):
    left: str = Field(..., min_length=1, max_length=64)
    op: Literal["crosses_above", "crosses_below", "gt", "gte", "lt", "lte"]
    right: str = Field(..., min_length=1, max_length=64)


class ConditionGroup(BaseModel):
    logic: Literal["AND", "OR"] = "AND"
    conditions: list[ConditionItem] = Field(default_factory=list)


class BacktestRequest(BaseModel):
    symbol: str = Field(..., min_length=2, max_length=20)
    period: str = Field(default="3y", pattern="^(6mo|1y|2y|3y|5y|10y|max)$")
    strategy_name: str = Field(default="Custom Strategy", max_length=120)
    entry: ConditionGroup | None = None
    exit: ConditionGroup | None = None
    indicator_type: str | None = Field(
        default=None,
        pattern="^(EMA_CROSSOVER|SMA_CROSSOVER|RSI_MEAN_REVERSION|MACD_SIGNAL|BOLLINGER_REVERSION)$",
    )
    parameters: dict[str, Any] = Field(default_factory=dict)
    stop_loss_pct: float | None = Field(default=None, gt=0, le=50)
    take_profit_pct: float | None = Field(default=None, gt=0, le=200)
    position_size_pct: float = Field(default=100.0, gt=0, le=100)
    initial_capital: float = Field(default=100_000_000.0, gt=0)
    buy_fee_pct: float = Field(default=0.15, ge=0, le=5)
    sell_fee_pct: float = Field(default=0.25, ge=0, le=5)
    slippage_pct: float = Field(default=0.10, ge=0, le=5)
    walk_forward_folds: int = Field(default=5, ge=2, le=10)


class SimulateRequest(BaseModel):
    symbol: str = Field(..., min_length=2, max_length=20)
    period: str = Field(default="3y", pattern="^(1y|2y|3y|5y|10y|max)$")
    strategy_name: str = Field(default="Simulasi Monte Carlo", max_length=120)
    horizon_days: int = Field(default=60, ge=5, le=504)
    n_paths: int = Field(default=1000, ge=100, le=5000)
    method: Literal["bootstrap", "gbm"] = "bootstrap"
    block_size: int = Field(default=5, ge=1, le=30)
    seed: int | None = None


class SaveStrategyRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    symbol: str = Field(..., min_length=2, max_length=20)
    indicator_type: str = Field(..., min_length=2, max_length=50)
    parameters: dict[str, Any] = Field(default_factory=dict)


STRATEGY_TEMPLATES: list[dict[str, Any]] = [
    {
        "id": "ema_crossover_rsi",
        "name": "EMA 20/50 Crossover + Filter RSI",
        "description": "Mengikuti tren menengah dengan konfirmasi EMA 20 menembus di atas EMA 50 saat RSI belum overbought.",
        "category": "TREND",
        "difficulty": "PEMULA",
        "config": {
            "period": "3y",
            "strategy_name": "EMA 20/50 Crossover + Filter RSI",
            "entry": {
                "logic": "AND",
                "conditions": [
                    {"left": "EMA(20)", "op": "crosses_above", "right": "EMA(50)"},
                    {"left": "RSI(14)", "op": "lt", "right": "70"},
                ],
            },
            "exit": {
                "logic": "OR",
                "conditions": [
                    {"left": "EMA(20)", "op": "crosses_below", "right": "EMA(50)"},
                    {"left": "RSI(14)", "op": "gt", "right": "75"},
                ],
            },
            "stop_loss_pct": 5.0,
            "take_profit_pct": 12.0,
            "position_size_pct": 100.0,
            "buy_fee_pct": 0.15,
            "sell_fee_pct": 0.25,
            "slippage_pct": 0.10,
            "walk_forward_folds": 5,
        },
    },
    {
        "id": "rsi_mean_reversion",
        "name": "RSI Mean Reversion",
        "description": "Memanfaatkan kondisi jenuh jual (RSI < 30) untuk entry dan jenuh beli (RSI > 70) untuk exit.",
        "category": "MEAN_REVERSION",
        "difficulty": "PEMULA",
        "config": {
            "period": "3y",
            "strategy_name": "RSI Mean Reversion",
            "entry": {
                "logic": "AND",
                "conditions": [
                    {"left": "RSI(14)", "op": "lt", "right": "30"},
                ],
            },
            "exit": {
                "logic": "OR",
                "conditions": [
                    {"left": "RSI(14)", "op": "gt", "right": "70"},
                ],
            },
            "stop_loss_pct": 4.0,
            "take_profit_pct": 10.0,
            "position_size_pct": 100.0,
            "buy_fee_pct": 0.15,
            "sell_fee_pct": 0.25,
            "slippage_pct": 0.10,
            "walk_forward_folds": 5,
        },
    },
    {
        "id": "macd_momentum",
        "name": "MACD Momentum + Volume",
        "description": "Entry saat MACD memotong ke atas garis sinyal disertai volume di atas rata-rata 20 hari.",
        "category": "MOMENTUM",
        "difficulty": "MENENGAH",
        "config": {
            "period": "3y",
            "strategy_name": "MACD Momentum + Volume",
            "entry": {
                "logic": "AND",
                "conditions": [
                    {"left": "MACD(12,26,9)", "op": "crosses_above", "right": "MACD_SIGNAL(12,26,9)"},
                    {"left": "VOLUME", "op": "gt", "right": "VOLUME_SMA(20)"},
                ],
            },
            "exit": {
                "logic": "OR",
                "conditions": [
                    {"left": "MACD(12,26,9)", "op": "crosses_below", "right": "MACD_SIGNAL(12,26,9)"},
                ],
            },
            "stop_loss_pct": 5.0,
            "take_profit_pct": 15.0,
            "position_size_pct": 100.0,
            "buy_fee_pct": 0.15,
            "sell_fee_pct": 0.25,
            "slippage_pct": 0.10,
            "walk_forward_folds": 5,
        },
    },
    {
        "id": "bollinger_reversion",
        "name": "Bollinger Band Reversion",
        "description": "Membeli saat harga menembus di bawah pita bawah Bollinger(20,2) dan keluar saat kembali ke pita tengah.",
        "category": "VOLATILITY",
        "difficulty": "MENENGAH",
        "config": {
            "period": "3y",
            "strategy_name": "Bollinger Band Reversion",
            "entry": {
                "logic": "AND",
                "conditions": [
                    {"left": "CLOSE", "op": "lt", "right": "BB_LOWER(20,2)"},
                ],
            },
            "exit": {
                "logic": "OR",
                "conditions": [
                    {"left": "CLOSE", "op": "gte", "right": "BB_MID(20,2)"},
                ],
            },
            "stop_loss_pct": 5.0,
            "take_profit_pct": 10.0,
            "position_size_pct": 100.0,
            "buy_fee_pct": 0.15,
            "sell_fee_pct": 0.25,
            "slippage_pct": 0.10,
            "walk_forward_folds": 5,
        },
    },
    {
        "id": "adx_trend_breakout",
        "name": "ADX Strong Trend Breakout",
        "description": "Menangkap breakout harga di atas pita atas Bollinger ketika kekuatan tren ADX(14) > 25.",
        "category": "BREAKOUT",
        "difficulty": "LANJUTAN",
        "config": {
            "period": "3y",
            "strategy_name": "ADX Strong Trend Breakout",
            "entry": {
                "logic": "AND",
                "conditions": [
                    {"left": "CLOSE", "op": "crosses_above", "right": "BB_UPPER(20,2)"},
                    {"left": "ADX(14)", "op": "gt", "right": "25"},
                ],
            },
            "exit": {
                "logic": "OR",
                "conditions": [
                    {"left": "CLOSE", "op": "crosses_below", "right": "EMA(20)"},
                ],
            },
            "stop_loss_pct": 6.0,
            "take_profit_pct": 18.0,
            "position_size_pct": 100.0,
            "buy_fee_pct": 0.15,
            "sell_fee_pct": 0.25,
            "slippage_pct": 0.10,
            "walk_forward_folds": 5,
        },
    },
]


@router.get("/templates")
def get_strategy_templates() -> dict[str, Any]:
    """Return pre-configured strategy templates without fabricated performance metrics."""
    return {"templates": STRATEGY_TEMPLATES}


@router.post("/backtest")
async def execute_backtest(
    request: BacktestRequest,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
    db: DatabaseSession,
    current_user: Annotated[User | None, Depends(_get_optional_user)],
) -> dict[str, Any]:
    try:
        yf_sym = normalize_idx_symbol(request.symbol)
        history = await service.get_stock_history(yf_sym, period=request.period, interval="1d")
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except MarketProviderError as exc:
        raise HTTPException(status_code=exc.upstream_status, detail=exc.message) from exc

    entry_dict = request.entry.model_dump() if request.entry else None
    exit_dict = request.exit.model_dump() if request.exit else None

    if not (entry_dict and entry_dict.get("conditions")) and not request.indicator_type:
        raise HTTPException(
            status_code=422,
            detail="Harap tentukan minimal satu kondisi entry atau indicator_type.",
        )

    try:
        result = run_rule_backtest(
            [b.model_dump() for b in history.bars],
            entry=entry_dict,
            exit_=exit_dict,
            indicator_type=request.indicator_type,
            parameters=request.parameters,
            stop_loss_pct=request.stop_loss_pct,
            take_profit_pct=request.take_profit_pct,
            position_size_pct=request.position_size_pct,
            initial_capital=request.initial_capital,
            buy_fee_pct=request.buy_fee_pct,
            sell_fee_pct=request.sell_fee_pct,
            slippage_pct=request.slippage_pct,
            walk_forward_folds=request.walk_forward_folds,
        )
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc

    data_status = map_freshness_to_data_status(history.metadata.freshness, history.metadata.source)
    symbol = display_ticker(yf_sym)

    payload: dict[str, Any] = {
        "run_id": None,
        "symbol": symbol,
        "yf_symbol": yf_sym,
        "period": request.period,
        "data_status": data_status,
        "metadata": history.metadata.model_dump(),
        **result,
    }

    if current_user is not None:
        try:
            with db.begin():
                run = BacktestRun(
                    user_id=current_user.id,
                    strategy_name=request.strategy_name,
                    symbol=symbol,
                    period=request.period,
                    engine_version=result["engine_version"],
                    data_source=history.metadata.source,
                    request_payload=request.model_dump(),
                    metrics=payload,
                )
                db.add(run)
                db.flush()
                payload["run_id"] = str(run.id)
        except Exception:
            pass

    return payload


@router.post("/simulate")
async def execute_simulation(
    request: SimulateRequest,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
    db: DatabaseSession,
    current_user: Annotated[User | None, Depends(_get_optional_user)],
) -> dict[str, Any]:
    try:
        yf_sym = normalize_idx_symbol(request.symbol)
        history = await service.get_stock_history(yf_sym, period=request.period, interval="1d")
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except MarketProviderError as exc:
        raise HTTPException(status_code=exc.upstream_status, detail=exc.message) from exc

    try:
        sim = run_monte_carlo_simulation(
            [b.model_dump() for b in history.bars],
            horizon_days=request.horizon_days,
            n_paths=request.n_paths,
            method=request.method,
            block_size=request.block_size,
            seed=request.seed,
        )
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc

    data_status = map_freshness_to_data_status(history.metadata.freshness, history.metadata.source)
    symbol = display_ticker(yf_sym)

    payload: dict[str, Any] = {
        "run_id": None,
        "symbol": symbol,
        "data_status": data_status,
        "metadata": history.metadata.model_dump(),
        **sim,
    }

    if current_user is not None:
        try:
            with db.begin():
                run = SimulationRun(
                    user_id=current_user.id,
                    strategy_name=request.strategy_name,
                    symbol=symbol,
                    period=request.period,
                    method=request.method,
                    model_version=sim["model_version"],
                    data_source=history.metadata.source,
                    request_payload=request.model_dump(),
                    result_payload=payload,
                )
                db.add(run)
                db.flush()
                payload["run_id"] = str(run.id)
        except Exception:
            pass

    return payload


@router.get("/history")
def list_strategy_history(
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> dict[str, Any]:
    bt_rows = db.scalars(
        select(BacktestRun)
        .where(BacktestRun.user_id == current_user.id)
        .order_by(BacktestRun.created_at.desc())
        .limit(50)
    ).all()
    sim_rows = db.scalars(
        select(SimulationRun)
        .where(SimulationRun.user_id == current_user.id)
        .order_by(SimulationRun.created_at.desc())
        .limit(50)
    ).all()

    items: list[dict[str, Any]] = []
    for r in bt_rows:
        m = r.metrics.get("metrics", r.metrics) if isinstance(r.metrics, dict) else {}
        net_ret = m.get("net_return_pct", m.get("total_return_pct", 0.0))
        items.append(
            {
                "id": str(r.id),
                "kind": "BACKTEST",
                "symbol": r.symbol,
                "name": r.strategy_name,
                "created_at": r.created_at.isoformat(),
                "headline_metric": {"label": "Net return", "value": net_ret, "unit": "%"},
                "engine_version": r.engine_version,
                "data_source": r.data_source,
            }
        )
    for r in sim_rows:
        rp = r.result_payload if isinstance(r.result_payload, dict) else {}
        p50 = (rp.get("return_percentiles") or {}).get("p50", 0.0)
        items.append(
            {
                "id": str(r.id),
                "kind": "SIMULATION",
                "symbol": r.symbol,
                "name": r.strategy_name,
                "created_at": r.created_at.isoformat(),
                "headline_metric": {"label": "Median return", "value": p50, "unit": "%"},
                "engine_version": r.model_version,
                "data_source": r.data_source,
            }
        )

    items.sort(key=lambda x: x["created_at"], reverse=True)
    return {"items": items}


@router.get("/history/{run_id}")
def get_strategy_history_detail(
    run_id: UUID,
    current_user: Annotated[User, Depends(get_current_user)],
    db: DatabaseSession,
) -> dict[str, Any]:
    bt = db.scalar(
        select(BacktestRun).where(BacktestRun.id == run_id, BacktestRun.user_id == current_user.id)
    )
    if bt is not None:
        return {
            "kind": "BACKTEST",
            "request": bt.request_payload,
            "result": bt.metrics,
        }

    sim = db.scalar(
        select(SimulationRun).where(SimulationRun.id == run_id, SimulationRun.user_id == current_user.id)
    )
    if sim is not None:
        return {
            "kind": "SIMULATION",
            "request": sim.request_payload,
            "result": sim.result_payload,
        }

    raise HTTPException(status_code=404, detail="Riwayat eksperimen tidak ditemukan.")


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
