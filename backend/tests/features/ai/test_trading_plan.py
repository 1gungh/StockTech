from __future__ import annotations

import math
from datetime import datetime, timedelta, timezone

import pytest

from app.features.ai.trading_plan import (
    compute_trading_plan,
    idx_tick_size,
    round_idx_tick,
)


def _make_bars(
    closes: list[float],
    *,
    spread: float = 40.0,
    volumes: list[int] | None = None,
    custom_last: dict[str, float] | None = None,
) -> list[dict]:
    start = datetime(2025, 1, 2, tzinfo=timezone(timedelta(hours=7)))
    bars = []
    for i, c in enumerate(closes):
        prev = closes[i - 1] if i > 0 else c
        o = prev
        h = max(o, c) + spread
        l = min(o, c) - spread
        v = volumes[i] if volumes else 5_000_000
        bar = {
            "timestamp": (start + timedelta(days=i)).isoformat(),
            "open": round(o, 2),
            "high": round(h, 2),
            "low": round(l, 2),
            "close": round(c, 2),
            "volume": v,
        }
        bars.append(bar)
    if custom_last:
        bars[-1].update(custom_last)
    return bars


def test_idx_tick_size_and_rounding() -> None:
    assert idx_tick_size(150) == 1.0
    assert idx_tick_size(350) == 2.0
    assert idx_tick_size(1200) == 5.0
    assert idx_tick_size(3200) == 10.0
    assert idx_tick_size(9475) == 25.0

    assert round_idx_tick(9463, "nearest") == 9475.0
    assert round_idx_tick(9463, "down") == 9450.0
    assert round_idx_tick(9463, "up") == 9475.0
    assert round_idx_tick(1203, "down") == 1200.0


def test_support_resistance_and_support_bounce_setup() -> None:
    # Oscillating uptrend with clear swing lows near 9000-9100 and swing highs near 9800-10000
    closes = []
    for i in range(140):
        base = 8600 + i * 5.0
        wave = 320 * math.sin(i / 5.5)
        closes.append(round(base + wave, 2))
    # Pull back near recent support and print a bullish rejection candle
    recent_low = min(closes[-35:])
    closes[-3] = recent_low + 80
    closes[-2] = recent_low + 40
    closes[-1] = recent_low + 75
    bars = _make_bars(
        closes,
        spread=45.0,
        custom_last={
            "open": recent_low + 45,
            "high": recent_low + 95,
            "low": recent_low - 40,
            "close": recent_low + 85,
            "volume": 9_000_000,
        },
    )

    plan = compute_trading_plan(bars, symbol="BBCA", horizon="H5", min_rr=1.2)
    assert plan["symbol"] == "BBCA"
    assert plan["methodology_version"] == "tp-1.0.0"
    assert plan["supports"], "Harus mendeteksi minimal satu zona support"
    assert plan["resistances"], "Harus mendeteksi minimal satu zona resistance"
    assert plan["atr14"] is not None and plan["atr14"] > 0

    setup = plan["setup"]
    assert setup["type"] == "SUPPORT_BOUNCE"
    assert setup["entry_zone"] is not None
    assert setup["stop_loss"] is not None
    # Stop loss must be strictly below S1 low (not placed right on support)
    assert setup["stop_loss"]["price"] < plan["supports"][0]["low"]
    if setup["take_profits"]:
        tp1 = setup["take_profits"][0]
        entry_mid = round_idx_tick((setup["entry_zone"]["low"] + setup["entry_zone"]["high"]) / 2.0)
        expected_rr = round((tp1["price"] - entry_mid) / (entry_mid - setup["stop_loss"]["price"]), 2)
        assert abs(tp1["reward_risk"] - expected_rr) <= 0.02


def test_breakout_confirmation_with_volume() -> None:
    # Sideways consolidation below 5000, then decisive breakout above 5000 with 2x volume
    closes = [4700 + 140 * math.sin(i / 4.0) for i in range(119)]
    closes.append(5150.0)
    volumes = [4_000_000] * 119 + [10_000_000]
    bars = _make_bars(
        closes,
        spread=30.0,
        volumes=volumes,
        custom_last={
            "open": 4890.0,
            "high": 5175.0,
            "low": 4880.0,
            "close": 5150.0,
            "volume": 10_000_000,
        },
    )

    plan = compute_trading_plan(bars, symbol="TLKM", horizon="H5", min_rr=1.5)
    assert plan["setup"]["type"] == "BREAKOUT"
    assert plan["setup"]["status"] == "BREAKOUT_CONFIRMED"
    assert plan["setup"]["confirmation_met"] is True
    assert len(plan["setup"]["take_profits"]) >= 1


def test_breakout_retest_detection() -> None:
    # Consolidation under 3000, break out 3 bars ago to 3150, then pull back to retest ~3020
    closes = [2850 + 90 * math.sin(i / 4.0) for i in range(115)]
    closes.extend([3080.0, 3160.0, 3110.0, 3040.0, 3030.0])
    bars = _make_bars(
        closes,
        spread=20.0,
        custom_last={
            "open": 3040.0,
            "high": 3050.0,
            "low": 2990.0,
            "close": 3030.0,
        },
    )

    plan = compute_trading_plan(bars, symbol="ASII", horizon="H5", min_rr=1.2)
    assert plan["setup"]["type"] == "BREAKOUT_RETEST"
    assert plan["setup"]["status"] in ("RETEST_IN_PROGRESS", "SETUP_AVAILABLE")


def test_unattractive_rr_returns_no_valid_setup() -> None:
    closes = [4700 + 140 * math.sin(i / 4.0) for i in range(119)]
    closes.append(5150.0)
    volumes = [4_000_000] * 119 + [10_000_000]
    bars = _make_bars(closes, spread=30.0, volumes=volumes)

    # Set an unrealistically high min_rr so the engine must reject without fudging levels
    plan = compute_trading_plan(bars, symbol="TLKM", horizon="H5", min_rr=9.5)
    assert plan["setup"]["attractive"] is False
    assert plan["setup"]["status"] == "NO_VALID_SETUP"


def test_bearish_downtrend_no_short_recommendation() -> None:
    closes = [5000.0 - i * 18.0 for i in range(120)]
    bars = _make_bars(closes, spread=20.0)

    plan = compute_trading_plan(bars, symbol="GOTO", horizon="H5")
    assert plan["trend"]["direction"] == "BEARISH"
    assert plan["setup"]["status"] == "NO_VALID_SETUP"
    assert any("short-selling" in w.lower() for w in plan["warnings"])


def test_stale_data_marks_not_current() -> None:
    closes = [4700 + 140 * math.sin(i / 4.0) for i in range(119)] + [5150.0]
    bars = _make_bars(closes, spread=30.0, volumes=[4_000_000] * 119 + [10_000_000])

    plan = compute_trading_plan(bars, symbol="BBCA", horizon="H5", data_status="STALE")
    assert plan["is_current"] is False
    assert plan["setup"]["status"] != "BREAKOUT_CONFIRMED"
    assert any("usang" in w.lower() or "stale" in w.lower() for w in plan["warnings"])


def test_multi_timeframe_consistency() -> None:
    closes = [8000 + i * 6.0 + 250 * math.sin(i / 6.0) for i in range(320)]
    bars = _make_bars(closes, spread=40.0)

    plans = {h: compute_trading_plan(bars, symbol="BBCA", horizon=h) for h in ("H1", "H5", "H20", "H60")}
    assert plans["H1"]["lookback_bars"] == 60
    assert plans["H5"]["lookback_bars"] == 120
    assert plans["H20"]["lookback_bars"] == 200
    assert plans["H60"]["lookback_bars"] == 300
    for h, p in plans.items():
        assert p["horizon"] == h
        assert p["current_price"] == plans["H5"]["current_price"]


def test_insufficient_bars_raises_value_error() -> None:
    bars = _make_bars([1000.0 + i for i in range(15)])
    with pytest.raises(ValueError):
        compute_trading_plan(bars, symbol="BBCA", horizon="H5")
