from __future__ import annotations

import math
import re
from typing import Any

import numpy as np
import pandas as pd

from app.features.ai.trading_plan import compute_adx, compute_atr

ENGINE_VERSION = "bt-2.0.0"

_FUNC_PATTERN = re.compile(r"^([A-Z0-9_]+)\(([^)]*)\)$")


def _eval_operand(expr: str, df: pd.DataFrame) -> pd.Series:
    """Evaluate a technical operand or numeric literal into a Series aligned with df.index."""
    raw = expr.strip().upper()
    if not raw:
        raise ValueError("Operand kondisi tidak boleh kosong.")

    # Numeric literal
    try:
        val = float(raw)
        return pd.Series(val, index=df.index, dtype=float)
    except ValueError:
        pass

    close = df["close"].astype(float)
    open_ = df["open"].astype(float)
    high = df["high"].astype(float)
    low = df["low"].astype(float)
    volume = df["volume"].astype(float)

    if raw == "CLOSE":
        return close
    if raw == "OPEN":
        return open_
    if raw == "HIGH":
        return high
    if raw == "LOW":
        return low
    if raw == "VOLUME":
        return volume

    match = _FUNC_PATTERN.match(raw)
    if not match:
        raise ValueError(f"Operand tidak dikenali: '{expr}'.")

    func_name = match.group(1)
    args_str = [a.strip() for a in match.group(2).split(",") if a.strip()]

    def _int_arg(idx: int, default: int) -> int:
        if idx >= len(args_str):
            return default
        v = int(float(args_str[idx]))
        if v < 1 or v > 500:
            raise ValueError(f"Parameter periode di luar batas (1..500): {v}")
        return v

    def _float_arg(idx: int, default: float) -> float:
        if idx >= len(args_str):
            return default
        v = float(args_str[idx])
        if v <= 0 or v > 20:
            raise ValueError(f"Parameter pengali di luar batas: {v}")
        return v

    if func_name == "EMA":
        n = _int_arg(0, 20)
        return close.ewm(span=n, adjust=False).mean()
    if func_name == "SMA":
        n = _int_arg(0, 20)
        return close.rolling(window=n).mean()
    if func_name == "VOLUME_SMA":
        n = _int_arg(0, 20)
        return volume.rolling(window=n).mean()
    if func_name == "RSI":
        n = _int_arg(0, 14)
        delta = close.diff()
        gain = delta.clip(lower=0).rolling(window=n).mean()
        loss = (-delta.clip(upper=0)).rolling(window=n).mean()
        rs = gain / loss.replace(0, np.nan)
        return 100.0 - (100.0 / (1.0 + rs))
    if func_name in ("MACD", "MACD_SIGNAL", "MACD_HIST"):
        fast = _int_arg(0, 12)
        slow = _int_arg(1, 26)
        sig = _int_arg(2, 9)
        macd = close.ewm(span=fast, adjust=False).mean() - close.ewm(span=slow, adjust=False).mean()
        signal = macd.ewm(span=sig, adjust=False).mean()
        if func_name == "MACD":
            return macd
        if func_name == "MACD_SIGNAL":
            return signal
        return macd - signal
    if func_name in ("BB_UPPER", "BB_MID", "BB_LOWER"):
        n = _int_arg(0, 20)
        k = _float_arg(1, 2.0)
        mid = close.rolling(window=n).mean()
        if func_name == "BB_MID":
            return mid
        std = close.rolling(window=n).std()
        return mid + k * std if func_name == "BB_UPPER" else mid - k * std
    if func_name == "ATR":
        n = _int_arg(0, 14)
        return compute_atr(df, n)
    if func_name == "ADX":
        n = _int_arg(0, 14)
        return compute_adx(df, n)

    raise ValueError(f"Fungsi indikator tidak didukung: '{func_name}'.")


def _eval_condition(cond: dict[str, Any], df: pd.DataFrame) -> pd.Series:
    left = _eval_operand(str(cond.get("left", "")), df)
    right = _eval_operand(str(cond.get("right", "")), df)
    op = str(cond.get("op", "")).strip().lower()

    if op == "crosses_above":
        return ((left > right) & (left.shift(1) <= right.shift(1))).fillna(False)
    if op == "crosses_below":
        return ((left < right) & (left.shift(1) >= right.shift(1))).fillna(False)
    if op == "gt":
        return (left > right).fillna(False)
    if op == "gte":
        return (left >= right).fillna(False)
    if op == "lt":
        return (left < right).fillna(False)
    if op == "lte":
        return (left <= right).fillna(False)
    raise ValueError(f"Operator kondisi tidak dikenali: '{op}'.")


def _eval_group(group: dict[str, Any] | None, df: pd.DataFrame) -> pd.Series:
    if not group or not group.get("conditions"):
        return pd.Series(False, index=df.index, dtype=bool)
    logic = str(group.get("logic", "AND")).strip().upper()
    results = [_eval_condition(c, df) for c in group["conditions"]]
    combined = results[0]
    for r in results[1:]:
        combined = (combined & r) if logic == "AND" else (combined | r)
    return combined.fillna(False)


def _legacy_signals(
    df: pd.DataFrame,
    indicator_type: str,
    parameters: dict[str, Any],
) -> tuple[pd.Series, pd.Series]:
    close = df["close"].astype(float)
    volume = df["volume"].astype(float)

    if indicator_type == "EMA_CROSSOVER":
        fast = close.ewm(span=int(parameters.get("fast_period", 20)), adjust=False).mean()
        slow = close.ewm(span=int(parameters.get("slow_period", 50)), adjust=False).mean()
        entry = (fast > slow) & (fast.shift(1) <= slow.shift(1))
        exit_ = (fast < slow) & (fast.shift(1) >= slow.shift(1))
    elif indicator_type == "SMA_CROSSOVER":
        fast = close.rolling(window=int(parameters.get("fast_period", 20))).mean()
        slow = close.rolling(window=int(parameters.get("slow_period", 50))).mean()
        entry = (fast > slow) & (fast.shift(1) <= slow.shift(1))
        exit_ = (fast < slow) & (fast.shift(1) >= slow.shift(1))
    elif indicator_type == "RSI_MEAN_REVERSION":
        rsi_p = int(parameters.get("rsi_period", 14))
        oversold = float(parameters.get("oversold", 30))
        overbought = float(parameters.get("overbought", 70))
        rsi = _eval_operand(f"RSI({rsi_p})", df)
        entry = rsi < oversold
        exit_ = rsi > overbought
    elif indicator_type == "MACD_SIGNAL":
        macd = _eval_operand("MACD(12,26,9)", df)
        sig = _eval_operand("MACD_SIGNAL(12,26,9)", df)
        entry = (macd > sig) & (macd.shift(1) <= sig.shift(1))
        exit_ = (macd < sig) & (macd.shift(1) >= sig.shift(1))
    elif indicator_type == "BOLLINGER_REVERSION":
        period = int(parameters.get("bb_period", 20))
        std_mult = float(parameters.get("bb_std", 2.0))
        lower = _eval_operand(f"BB_LOWER({period},{std_mult})", df)
        mid = _eval_operand(f"BB_MID({period},{std_mult})", df)
        entry = close < lower
        exit_ = close >= mid
    else:
        raise ValueError(f"Tipe strategi tidak dikenali: {indicator_type}")

    if parameters.get("use_volume_filter", False):
        vol_ma = volume.rolling(window=20).mean()
        entry = entry & (volume >= vol_ma)

    return entry.fillna(False), exit_.fillna(False)


def _simulate_rules(
    df: pd.DataFrame,
    entry_sig: pd.Series,
    exit_sig: pd.Series,
    *,
    initial_capital: float,
    position_size_pct: float,
    stop_loss_pct: float | None,
    take_profit_pct: float | None,
    buy_fee_pct: float,
    sell_fee_pct: float,
    slippage_pct: float,
) -> dict[str, Any]:
    """
    Simulate long-only execution with 1-bar signal shift (look-ahead bias prevention),
    stop loss, take profit, position sizing, transaction fees, and slippage.
    """
    closes = df["close"].astype(float).tolist()
    highs = df["high"].astype(float).tolist()
    lows = df["low"].astype(float).tolist()
    timestamps = [str(t) for t in df["timestamp"].tolist()]

    # Shift signals by 1 bar: signal generated at close[t-1] executes at bar t
    exec_entry = entry_sig.shift(1).fillna(False).tolist()
    exec_exit = exit_sig.shift(1).fillna(False).tolist()

    buy_mult = 1.0 + (buy_fee_pct + slippage_pct) / 100.0
    sell_mult = 1.0 - (sell_fee_pct + slippage_pct) / 100.0
    alloc_frac = max(0.01, min(1.0, position_size_pct / 100.0))

    cash = initial_capital
    shares = 0.0
    entry_price = 0.0
    entry_cost = 0.0
    entry_idx = 0
    entry_time = ""
    bars_in_market = 0

    first_close = closes[0] if closes and closes[0] > 0 else 1.0
    trades: list[dict[str, Any]] = []
    equity_curve: list[dict[str, Any]] = []

    for i, (ts, price, hi, lo, do_entry, do_exit) in enumerate(
        zip(timestamps, closes, highs, lows, exec_entry, exec_exit)
    ):
        if shares > 0:
            bars_in_market += 1
            exit_reason: str | None = None
            raw_exit_price = price

            if stop_loss_pct is not None and stop_loss_pct > 0:
                sl_trigger = entry_price * (1.0 - stop_loss_pct / 100.0)
                if lo <= sl_trigger:
                    exit_reason = "STOP_LOSS"
                    raw_exit_price = min(price, sl_trigger)

            if exit_reason is None and take_profit_pct is not None and take_profit_pct > 0:
                tp_trigger = entry_price * (1.0 + take_profit_pct / 100.0)
                if hi >= tp_trigger:
                    exit_reason = "TAKE_PROFIT"
                    raw_exit_price = max(price, tp_trigger)

            if exit_reason is None and do_exit:
                exit_reason = "SIGNAL"
                raw_exit_price = price

            if exit_reason is not None:
                eff_exit = raw_exit_price * sell_mult
                proceeds = shares * eff_exit
                pnl = proceeds - entry_cost
                ret_pct = (pnl / entry_cost * 100.0) if entry_cost > 0 else 0.0
                trades.append(
                    {
                        "entry_time": entry_time,
                        "exit_time": ts,
                        "entry_price": round(entry_price, 2),
                        "exit_price": round(raw_exit_price, 2),
                        "return_pct": round(ret_pct, 2),
                        "pnl": round(pnl, 2),
                        "bars_held": max(1, i - entry_idx),
                        "exit_reason": exit_reason,
                    }
                )
                cash += proceeds
                shares = 0.0
                entry_cost = 0.0

        elif do_entry and price > 0:
            budget = cash * alloc_frac
            if budget > 0:
                eff_entry = price * buy_mult
                shares = budget / eff_entry
                entry_price = price
                entry_cost = budget
                entry_idx = i
                entry_time = ts
                cash -= budget

        equity = cash + shares * price
        bh_equity = initial_capital * (price / first_close)
        equity_curve.append(
            {
                "timestamp": ts,
                "equity": round(equity, 2),
                "buy_hold": round(bh_equity, 2),
            }
        )

    # Close any open position at end of data
    if shares > 0 and closes:
        last_price = closes[-1]
        proceeds = shares * last_price * sell_mult
        pnl = proceeds - entry_cost
        ret_pct = (pnl / entry_cost * 100.0) if entry_cost > 0 else 0.0
        trades.append(
            {
                "entry_time": entry_time,
                "exit_time": timestamps[-1],
                "entry_price": round(entry_price, 2),
                "exit_price": round(last_price, 2),
                "return_pct": round(ret_pct, 2),
                "pnl": round(pnl, 2),
                "bars_held": max(1, len(closes) - 1 - entry_idx),
                "exit_reason": "END_OF_DATA",
            }
        )
        cash += proceeds
        shares = 0.0

    final_equity = cash
    net_return_pct = (final_equity - initial_capital) / initial_capital * 100.0
    buy_hold_return_pct = ((closes[-1] - first_close) / first_close * 100.0) if closes else 0.0

    n_bars = max(1, len(closes))
    years = n_bars / 252.0
    if years > 0 and final_equity > 0 and initial_capital > 0:
        cagr_pct = ((final_equity / initial_capital) ** (1.0 / years) - 1.0) * 100.0
    else:
        cagr_pct = 0.0

    eq_series = pd.Series([p["equity"] for p in equity_curve], dtype=float)
    roll_max = eq_series.cummax().replace(0, np.nan)
    dd = (eq_series - roll_max) / roll_max
    max_drawdown_pct = float(dd.min() * 100.0) if len(dd) > 0 and not math.isnan(float(dd.min())) else 0.0

    daily_ret = eq_series.pct_change().dropna()
    sharpe = None
    if len(daily_ret) > 10 and daily_ret.std() > 0:
        s_val = float((daily_ret.mean() / daily_ret.std()) * math.sqrt(252))
        if not math.isnan(s_val) and not math.isinf(s_val):
            sharpe = round(s_val, 2)

    wins = [t for t in trades if t["pnl"] > 0]
    losses = [t for t in trades if t["pnl"] < 0]
    gross_win = sum(t["pnl"] for t in wins)
    gross_loss = abs(sum(t["pnl"] for t in losses))
    win_rate_pct = (len(wins) / len(trades) * 100.0) if trades else 0.0
    profit_factor = round(gross_win / gross_loss, 2) if gross_loss > 0 else (99.9 if gross_win > 0 else 0.0)

    rets = [t["return_pct"] for t in trades]
    avg_trade_ret = round(float(np.mean(rets)), 2) if rets else 0.0
    best_trade = round(float(max(rets)), 2) if rets else 0.0
    worst_trade = round(float(min(rets)), 2) if rets else 0.0
    avg_hold = round(float(np.mean([t["bars_held"] for t in trades])), 1) if trades else 0.0
    exposure_pct = round((bars_in_market / n_bars) * 100.0, 1)

    # Downsample equity curve to at most 120 points for compact mobile payloads
    if len(equity_curve) > 120:
        step = len(equity_curve) / 120.0
        sampled_curve = [equity_curve[int(i * step)] for i in range(119)] + [equity_curve[-1]]
    else:
        sampled_curve = equity_curve

    metrics = {
        "net_return_pct": round(net_return_pct, 2),
        "cagr_pct": round(cagr_pct, 2),
        "win_rate_pct": round(win_rate_pct, 2),
        "profit_factor": profit_factor,
        "max_drawdown_pct": round(max_drawdown_pct, 2),
        "sharpe_ratio": sharpe,
        "total_trades": len(trades),
        "avg_trade_return_pct": avg_trade_ret,
        "best_trade_pct": best_trade,
        "worst_trade_pct": worst_trade,
        "avg_holding_bars": avg_hold,
        "exposure_pct": exposure_pct,
        "buy_and_hold_return_pct": round(buy_hold_return_pct, 2),
        "final_equity": round(final_equity, 2),
        # Backward-compat aliases
        "total_return_pct": round(net_return_pct, 2),
        "num_trades": len(trades),
    }

    return {
        "metrics": metrics,
        "equity_curve": sampled_curve,
        "trades": trades[-100:],
    }


def run_rule_backtest(
    bars: list[dict[str, Any]],
    *,
    entry: dict[str, Any] | None = None,
    exit_: dict[str, Any] | None = None,
    indicator_type: str | None = None,
    parameters: dict[str, Any] | None = None,
    stop_loss_pct: float | None = None,
    take_profit_pct: float | None = None,
    position_size_pct: float = 100.0,
    initial_capital: float = 100_000_000.0,
    buy_fee_pct: float = 0.15,
    sell_fee_pct: float = 0.25,
    slippage_pct: float = 0.10,
    in_sample_ratio: float = 0.70,
    walk_forward_folds: int = 5,
) -> dict[str, Any]:
    """
    Deterministic, look-ahead-free backtesting engine (bt-2.0.0) supporting both
    dynamic Builder condition groups and legacy indicator_type presets.
    """
    if len(bars) < 60:
        raise ValueError("Minimal 60 bar historis diperlukan untuk backtesting yang valid.")

    df = pd.DataFrame(bars).copy()
    if entry is not None and entry.get("conditions"):
        entry_sig = _eval_group(entry, df)
        exit_sig = _eval_group(exit_, df)
    elif indicator_type:
        entry_sig, exit_sig = _legacy_signals(df, indicator_type, parameters or {})
    else:
        raise ValueError("Minimal satu kondisi entry atau indicator_type diperlukan.")

    sim_kwargs = dict(
        initial_capital=initial_capital,
        position_size_pct=position_size_pct,
        stop_loss_pct=stop_loss_pct,
        take_profit_pct=take_profit_pct,
        buy_fee_pct=buy_fee_pct,
        sell_fee_pct=sell_fee_pct,
        slippage_pct=slippage_pct,
    )

    full = _simulate_rules(df, entry_sig, exit_sig, **sim_kwargs)

    split_idx = int(len(df) * in_sample_ratio)
    in_sample = _simulate_rules(
        df.iloc[:split_idx].reset_index(drop=True),
        entry_sig.iloc[:split_idx].reset_index(drop=True),
        exit_sig.iloc[:split_idx].reset_index(drop=True),
        **sim_kwargs,
    )
    out_sample = _simulate_rules(
        df.iloc[split_idx:].reset_index(drop=True),
        entry_sig.iloc[split_idx:].reset_index(drop=True),
        exit_sig.iloc[split_idx:].reset_index(drop=True),
        **sim_kwargs,
    )

    # Walk-forward folds
    folds_n = max(2, min(10, walk_forward_folds))
    fold_size = len(df) // folds_n
    walk_forward: list[dict[str, Any]] = []
    if fold_size >= 15:
        for f_idx in range(folds_n):
            start_i = f_idx * fold_size
            end_i = (f_idx + 1) * fold_size if f_idx < folds_n - 1 else len(df)
            sub_df = df.iloc[start_i:end_i].reset_index(drop=True)
            sub_res = _simulate_rules(
                sub_df,
                entry_sig.iloc[start_i:end_i].reset_index(drop=True),
                exit_sig.iloc[start_i:end_i].reset_index(drop=True),
                **sim_kwargs,
            )
            walk_forward.append(
                {
                    "fold": f_idx + 1,
                    "start": str(sub_df["timestamp"].iloc[0]),
                    "end": str(sub_df["timestamp"].iloc[-1]),
                    "strategy_return_pct": sub_res["metrics"]["net_return_pct"],
                    "buy_hold_return_pct": sub_res["metrics"]["buy_and_hold_return_pct"],
                    "trades": sub_res["metrics"]["total_trades"],
                }
            )
    positive_folds = sum(1 for wf in walk_forward if wf["strategy_return_pct"] > 0)

    warnings: list[str] = []
    if full["metrics"]["total_trades"] < 15:
        warnings.append(
            f"Jumlah transaksi rendah ({full['metrics']['total_trades']} trade) — signifikansi statistik terbatas."
        )
    if out_sample["metrics"]["net_return_pct"] < 0 and in_sample["metrics"]["net_return_pct"] > 0:
        warnings.append("Performa out-of-sample negatif sementara in-sample positif — waspadai overfitting.")

    assumptions = [
        f"Modal awal Rp {initial_capital:,.0f}, ukuran posisi {position_size_pct:.0f}%.",
        f"Biaya beli {buy_fee_pct:.2f}%, biaya jual {sell_fee_pct:.2f}%, slippage {slippage_pct:.2f}%.",
        "Pencegahan look-ahead bias: sinyal dihitung pada close[t] dan dieksekusi pada bar t+1.",
        f"Validasi in-sample ({split_idx} bar) vs out-of-sample ({len(df) - split_idx} bar) serta {len(walk_forward)}-fold walk-forward.",
    ]

    return {
        "engine_version": ENGINE_VERSION,
        "data_range": {
            "start": str(df["timestamp"].iloc[0]),
            "end": str(df["timestamp"].iloc[-1]),
            "bars": len(df),
        },
        "metrics": full["metrics"],
        "in_sample": in_sample["metrics"],
        "out_of_sample": out_sample["metrics"],
        "walk_forward": walk_forward,
        "walk_forward_positive_folds": positive_folds,
        "equity_curve": full["equity_curve"],
        "trades": full["trades"],
        "assumptions": assumptions,
        "warnings": warnings,
    }


# Backward-compatible entry point
def run_backtest(
    bars: list[dict[str, Any]],
    *,
    indicator_type: str,
    parameters: dict[str, Any],
    initial_capital: float = 100_000_000.0,
    buy_fee_pct: float = 0.15,
    sell_fee_pct: float = 0.25,
    slippage_pct: float = 0.10,
    in_sample_ratio: float = 0.70,
) -> dict[str, Any]:
    return run_rule_backtest(
        bars,
        indicator_type=indicator_type,
        parameters=parameters,
        initial_capital=initial_capital,
        buy_fee_pct=buy_fee_pct,
        sell_fee_pct=sell_fee_pct,
        slippage_pct=slippage_pct,
        in_sample_ratio=in_sample_ratio,
    )
