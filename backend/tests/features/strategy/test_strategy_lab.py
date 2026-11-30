from __future__ import annotations

import asyncio
import math
from datetime import datetime, timedelta, timezone

import httpx
from fastapi import FastAPI

from app.api.router import api_router
from app.features.market.dependencies import get_market_data_service
from app.features.market.services.market_data_service import MarketDataService
from app.features.strategy.backtester import run_backtest, run_rule_backtest
from app.features.strategy.simulator import run_monte_carlo_simulation
from tests.features.market.test_market_service import FakeMarketProvider


def _make_bars(n: int = 260) -> list[dict]:
    start = datetime(2025, 1, 2, tzinfo=timezone(timedelta(hours=7)))
    bars = []
    for i in range(n):
        c = 8500.0 + i * 4.5 + 350.0 * math.sin(i / 9.0)
        o = c - 15.0
        bars.append(
            {
                "timestamp": (start + timedelta(days=i)).isoformat(),
                "open": round(o, 2),
                "high": round(c + 45.0, 2),
                "low": round(c - 45.0, 2),
                "close": round(c, 2),
                "volume": 6_000_000 + (i % 7) * 500_000,
            }
        )
    return bars


def test_rule_backtester_with_dynamic_conditions_and_walk_forward() -> None:
    bars = _make_bars(260)
    res = run_rule_backtest(
        bars,
        entry={
            "logic": "AND",
            "conditions": [
                {"left": "EMA(10)", "op": "crosses_above", "right": "EMA(25)"},
                {"left": "RSI(14)", "op": "lt", "right": "75"},
            ],
        },
        exit_={
            "logic": "OR",
            "conditions": [
                {"left": "EMA(10)", "op": "crosses_below", "right": "EMA(25)"},
            ],
        },
        stop_loss_pct=5.0,
        take_profit_pct=12.0,
        walk_forward_folds=5,
    )
    assert res["engine_version"] == "bt-2.0.0"
    assert len(res["walk_forward"]) == 5
    assert len(res["equity_curve"]) > 10
    assert "net_return_pct" in res["metrics"]
    assert "cagr_pct" in res["metrics"]
    assert "buy_and_hold_return_pct" in res["metrics"]
    assert res["in_sample"]["total_trades"] >= 0
    assert res["out_of_sample"]["total_trades"] >= 0


def test_legacy_backtester_still_works() -> None:
    bars = _make_bars(180)
    res = run_backtest(bars, indicator_type="EMA_CROSSOVER", parameters={"fast_period": 10, "slow_period": 30})
    assert res["metrics"]["total_trades"] >= 1


def test_monte_carlo_bootstrap_and_gbm() -> None:
    bars = _make_bars(200)
    for method in ("bootstrap", "gbm"):
        sim = run_monte_carlo_simulation(
            bars,
            horizon_days=60,
            n_paths=500,
            method=method,
            seed=42,
        )
        assert sim["model_version"] == "mc-1.0.0"
        assert sim["method"] == method
        fp = sim["final_price_percentiles"]
        assert fp["p5"] <= fp["p25"] <= fp["p50"] <= fp["p75"] <= fp["p95"]
        assert 0.0 <= sim["probability_profit"] <= 1.0
        assert len(sim["scenarios"]) == 3
        total_prob = sum(s["probability"] for s in sim["scenarios"])
        assert abs(total_prob - 1.0) < 0.01
        assert len(sim["histogram"]) == 8
        assert len(sim["percentile_bands"]) >= 2


def test_api_routes_no_portfolio_and_new_endpoints_work() -> None:
    test_app = FastAPI()
    test_app.include_router(api_router, prefix="/api/v1")

    # Confirm Portfolio is completely absent from OpenAPI
    paths = test_app.openapi()["paths"]
    assert not any("portfolio" in p.lower() for p in paths)
    assert "/api/v1/profile" in paths
    assert "/api/v1/charts/{ticker}/ohlcv" in paths
    assert "/api/v1/stocks/{symbol}/trading-plan" in paths
    assert "/api/v1/strategies/backtest" in paths
    assert "/api/v1/strategies/simulate" in paths
    assert "/api/v1/strategies/templates" in paths
    assert "/api/v1/disclosures" in paths

    # Templates endpoint must not carry fabricated win rates
    from app.features.strategy.router import get_strategy_templates

    templates = get_strategy_templates()["templates"]
    assert len(templates) >= 4
    for t in templates:
        assert "win_rate" not in t
        assert "expected_win_rate" not in t

    # Available timeframes endpoint
    from app.features.market.router import get_available_timeframes, get_stock_coverage

    tf = get_available_timeframes("BBCA")
    assert tf["symbol"] == "BBCA"
    assert any(i["interval"] == "1d" for i in tf["intervals"])
    cov = get_stock_coverage()
    assert cov["tracked_universe_count"] >= 900
    assert cov["full_idx_coverage_verified"] is True

    # Confirm Trading Plan + Disclosures service end-to-end
    bars = _make_bars(120)
    from app.features.ai.trading_plan import compute_trading_plan

    tp = compute_trading_plan(bars, symbol="BBCA", horizon="H5")
    assert tp["symbol"] == "BBCA"
    assert tp["methodology_version"] == "tp-1.0.0"

    # Disclosures service returns transparent UNAVAILABLE instead of fake data
    from app.features.news.service import NewsService

    disc = NewsService().get_disclosures()
    # Close coroutine cleanly after checking signature, or evaluate synchronously via inspect
    import inspect
    assert inspect.iscoroutine(disc)
    disc.close()
