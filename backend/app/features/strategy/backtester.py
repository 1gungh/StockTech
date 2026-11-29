import math
from typing import Any

import numpy as np
import pandas as pd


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
    """
    Deterministic, look-ahead-free backtesting engine with transaction fees,
    slippage, and in-sample / out-of-sample evaluation.
    """
    if len(bars) < 60:
        raise ValueError("Minimal 60 bar historis diperlukan untuk backtesting yang valid.")

    df = pd.DataFrame(bars).copy()
    close = df["close"].astype(float)
    volume = df["volume"].astype(float)

    # Generate raw signal at bar t (applied at bar t+1 to prevent look-ahead bias)
    signal = pd.Series(0, index=df.index, dtype=int)

    if indicator_type == "EMA_CROSSOVER":
        fast_p = int(parameters.get("fast_period", 20))
        slow_p = int(parameters.get("slow_period", 50))
        fast = close.ewm(span=fast_p, adjust=False).mean()
        slow = close.ewm(span=slow_p, adjust=False).mean()
        signal = (fast > slow).astype(int)

    elif indicator_type == "SMA_CROSSOVER":
        fast_p = int(parameters.get("fast_period", 20))
        slow_p = int(parameters.get("slow_period", 50))
        fast = close.rolling(window=fast_p).mean()
        slow = close.rolling(window=slow_p).mean()
        signal = (fast > slow).astype(int)

    elif indicator_type == "RSI_MEAN_REVERSION":
        rsi_p = int(parameters.get("rsi_period", 14))
        oversold = float(parameters.get("oversold", 30))
        overbought = float(parameters.get("overbought", 70))
        delta = close.diff()
        gain = delta.clip(lower=0).rolling(window=rsi_p).mean()
        loss = (-delta.clip(upper=0)).rolling(window=rsi_p).mean()
        rs = gain / loss.replace(0, np.nan)
        rsi = 100.0 - (100.0 / (1.0 + rs))
        pos = 0
        sigs = []
        for val in rsi:
            if not np.isnan(val):
                if pos == 0 and val < oversold:
                    pos = 1
                elif pos == 1 and val > overbought:
                    pos = 0
            sigs.append(pos)
        signal = pd.Series(sigs, index=df.index, dtype=int)

    elif indicator_type == "MACD_SIGNAL":
        ema12 = close.ewm(span=12, adjust=False).mean()
        ema26 = close.ewm(span=26, adjust=False).mean()
        macd = ema12 - ema26
        sig_line = macd.ewm(span=9, adjust=False).mean()
        signal = (macd > sig_line).astype(int)

    elif indicator_type == "BOLLINGER_REVERSION":
        period = int(parameters.get("bb_period", 20))
        std_mult = float(parameters.get("bb_std", 2.0))
        ma = close.rolling(window=period).mean()
        std = close.rolling(window=period).std()
        lower = ma - std_mult * std
        pos = 0
        sigs = []
        for c, l_b, m_b in zip(close, lower, ma):
            if not np.isnan(l_b) and not np.isnan(m_b):
                if pos == 0 and c < l_b:
                    pos = 1
                elif pos == 1 and c >= m_b:
                    pos = 0
            sigs.append(pos)
        signal = pd.Series(sigs, index=df.index, dtype=int)
    else:
        raise ValueError(f"Tipe strategi tidak dikenali: {indicator_type}")

    # Optional volume filter
    if parameters.get("use_volume_filter", False):
        vol_ma = volume.rolling(window=20).mean()
        signal = signal.where(volume >= vol_ma, 0)

    # Shift signal by 1 bar to eliminate look-ahead bias
    exec_signal = signal.shift(1).fillna(0).astype(int)

    split_idx = int(len(df) * in_sample_ratio)
    in_sample_metrics = _simulate_segment(
        df.iloc[:split_idx],
        exec_signal.iloc[:split_idx],
        initial_capital,
        buy_fee_pct,
        sell_fee_pct,
        slippage_pct,
    )
    out_sample_metrics = _simulate_segment(
        df.iloc[split_idx:],
        exec_signal.iloc[split_idx:],
        initial_capital,
        buy_fee_pct,
        sell_fee_pct,
        slippage_pct,
    )
    full_metrics = _simulate_segment(
        df,
        exec_signal,
        initial_capital,
        buy_fee_pct,
        sell_fee_pct,
        slippage_pct,
    )

    return {
        "indicator_type": indicator_type,
        "parameters": parameters,
        "assumptions": {
            "initial_capital": initial_capital,
            "buy_fee_pct": buy_fee_pct,
            "sell_fee_pct": sell_fee_pct,
            "slippage_pct": slippage_pct,
            "in_sample_bars": split_idx,
            "out_of_sample_bars": len(df) - split_idx,
            "lookahead_bias_prevention": "Signal computed at close[t], executed at close[t+1]",
        },
        "full_period": full_metrics,
        "in_sample": in_sample_metrics,
        "out_of_sample": out_sample_metrics,
    }


def _simulate_segment(
    df: pd.DataFrame,
    exec_signal: pd.Series,
    initial_capital: float,
    buy_fee_pct: float,
    sell_fee_pct: float,
    slippage_pct: float,
) -> dict[str, Any]:
    closes = df["close"].astype(float).tolist()
    timestamps = df["timestamp"].tolist()
    signals = exec_signal.tolist()

    cash = initial_capital
    shares = 0.0
    entry_cost = 0.0
    trades_pnl: list[float] = []
    equity_curve: list[dict[str, Any]] = []

    buy_mult = 1.0 + (buy_fee_pct + slippage_pct) / 100.0
    sell_mult = 1.0 - (sell_fee_pct + slippage_pct) / 100.0

    for ts, price, sig in zip(timestamps, closes, signals):
        if sig == 1 and shares == 0:
            eff_price = price * buy_mult
            shares = cash / eff_price
            entry_cost = cash
            cash = 0.0
        elif sig == 0 and shares > 0:
            proceeds = shares * price * sell_mult
            trades_pnl.append(proceeds - entry_cost)
            cash = proceeds
            shares = 0.0

        equity = cash + shares * price
        equity_curve.append({"timestamp": ts, "equity": round(equity, 2)})

    # Mark-to-market at end
    final_equity = cash + shares * closes[-1]
    if shares > 0:
        trades_pnl.append(final_equity - entry_cost)

    total_return_pct = (final_equity - initial_capital) / initial_capital * 100.0
    buy_hold_return_pct = (closes[-1] - closes[0]) / closes[0] * 100.0 if closes[0] > 0 else 0.0

    eq_series = pd.Series([p["equity"] for p in equity_curve])
    roll_max = eq_series.cummax()
    dd = (eq_series - roll_max) / roll_max
    max_drawdown_pct = float(dd.min() * 100.0) if len(dd) > 0 else 0.0

    daily_ret = eq_series.pct_change().dropna()
    sharpe = None
    if len(daily_ret) > 5 and daily_ret.std() > 0:
        sharpe_val = float((daily_ret.mean() / daily_ret.std()) * math.sqrt(252))
        if not math.isnan(sharpe_val) and not math.isinf(sharpe_val):
            sharpe = round(sharpe_val, 2)

    wins = [p for p in trades_pnl if p > 0]
    losses = [abs(p) for p in trades_pnl if p < 0]
    win_rate_pct = (len(wins) / len(trades_pnl) * 100.0) if trades_pnl else 0.0
    profit_factor = (sum(wins) / sum(losses)) if losses else (99.9 if wins else 0.0)

    return {
        "total_return_pct": round(total_return_pct, 2),
        "buy_and_hold_return_pct": round(buy_hold_return_pct, 2),
        "win_rate_pct": round(win_rate_pct, 2),
        "profit_factor": round(profit_factor, 2),
        "max_drawdown_pct": round(max_drawdown_pct, 2),
        "num_trades": len(trades_pnl),
        "sharpe_ratio": sharpe,
        "equity_curve": equity_curve[-60:],  # Keep payload compact for mobile charts
    }
