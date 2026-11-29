import math
from typing import Any

import numpy as np
import pandas as pd


def _clean_float(val: Any, decimals: int = 2) -> float | None:
    if val is None:
        return None
    try:
        f = float(val)
        if math.isnan(f) or math.isinf(f):
            return None
        return round(f, decimals)
    except (TypeError, ValueError):
        return None


def compute_technical_analysis(bars: list[dict[str, Any]], benchmark_bars: list[dict[str, Any]] | None = None) -> dict[str, Any]:
    """
    Compute deterministic technical indicators, support/resistance, risk metrics,
    and historical pattern evidence from OHLCV bars.
    Zero look-ahead bias: all indicators use data up to the latest closed bar.
    """
    if len(bars) < 20:
        raise ValueError("Minimal 20 data historis diperlukan untuk analisis teknikal.")

    df = pd.DataFrame(bars)
    close = df["close"].astype(float)
    high = df["high"].astype(float)
    low = df["low"].astype(float)
    volume = df["volume"].astype(float)

    # Moving Averages
    sma20 = close.rolling(window=20).mean()
    sma50 = close.rolling(window=50).mean() if len(df) >= 50 else pd.Series([np.nan] * len(df))
    ema20 = close.ewm(span=20, adjust=False).mean()
    ema50 = close.ewm(span=50, adjust=False).mean()

    # RSI (14)
    delta = close.diff()
    gain = delta.clip(lower=0).rolling(window=14).mean()
    loss = (-delta.clip(upper=0)).rolling(window=14).mean()
    rs = gain / loss.replace(0, np.nan)
    rsi14 = 100.0 - (100.0 / (1.0 + rs))

    # MACD (12, 26, 9)
    ema12 = close.ewm(span=12, adjust=False).mean()
    ema26 = close.ewm(span=26, adjust=False).mean()
    macd_line = ema12 - ema26
    macd_signal = macd_line.ewm(span=9, adjust=False).mean()
    macd_hist = macd_line - macd_signal

    # Bollinger Bands (20, 2)
    bb_std = close.rolling(window=20).std()
    bb_upper = sma20 + 2.0 * bb_std
    bb_lower = sma20 - 2.0 * bb_std

    # Volume MA20
    vol_ma20 = volume.rolling(window=20).mean()

    # Support & Resistance (20-bar and 60-bar swing levels)
    lookback = min(60, len(df))
    support_level = float(low.iloc[-lookback:].min())
    resistance_level = float(high.iloc[-lookback:].max())

    # Risk Metrics
    returns = close.pct_change().dropna()
    annual_vol = float(returns.std() * np.sqrt(252) * 100.0) if len(returns) > 5 else None
    rolling_max = close.cummax()
    drawdown = (close - rolling_max) / rolling_max
    max_drawdown = float(drawdown.min() * 100.0) if len(drawdown) > 0 else None
    var_95 = float(np.percentile(returns, 5) * 100.0) if len(returns) >= 20 else None

    beta = None
    if benchmark_bars and len(benchmark_bars) >= 20:
        bdf = pd.DataFrame(benchmark_bars)
        bret = bdf["close"].astype(float).pct_change().dropna()
        min_len = min(len(returns), len(bret))
        if min_len >= 20:
            r_aligned = returns.iloc[-min_len:].values
            b_aligned = bret.iloc[-min_len:].values
            var_b = np.var(b_aligned)
            if var_b > 0:
                beta = float(np.cov(r_aligned, b_aligned)[0, 1] / var_b)

    # Trend & Signal Classification
    latest_close = float(close.iloc[-1])
    latest_ema20 = float(ema20.iloc[-1])
    latest_ema50 = float(ema50.iloc[-1])
    latest_rsi = _clean_float(rsi14.iloc[-1])
    latest_macd = _clean_float(macd_line.iloc[-1], 4)
    latest_macd_sig = _clean_float(macd_signal.iloc[-1], 4)

    score = 50
    reasons: list[str] = []
    if latest_close > latest_ema20 > latest_ema50:
        score += 20
        reasons.append("Harga berada di atas EMA 20 dan EMA 50 (struktur uptrend).")
    elif latest_close < latest_ema20 < latest_ema50:
        score -= 20
        reasons.append("Harga berada di bawah EMA 20 dan EMA 50 (struktur downtrend).")
    else:
        reasons.append("Harga bergerak konsolidasi di sekitar rata-rata bergerak.")

    if latest_rsi is not None:
        if 45 <= latest_rsi <= 68:
            score += 10
            reasons.append(f"RSI(14) di level sehat ({latest_rsi:.1f}).")
        elif latest_rsi < 30:
            score += 5
            reasons.append(f"RSI(14) memasuki area oversold ({latest_rsi:.1f}).")
        elif latest_rsi > 75:
            score -= 10
            reasons.append(f"RSI(14) memasuki area overbought ({latest_rsi:.1f}), waspada pullback.")

    if latest_macd is not None and latest_macd_sig is not None:
        if latest_macd > latest_macd_sig:
            score += 10
            reasons.append("MACD berada di atas garis sinyal (momentum positif).")
        else:
            score -= 10
            reasons.append("MACD berada di bawah garis sinyal (momentum melemah).")

    score = max(0, min(100, score))
    if score >= 65:
        direction = "Bullish"
    elif score <= 35:
        direction = "Bearish"
    else:
        direction = "Sideways"

    # Risk score (1-10)
    risk_score = 5.0
    if annual_vol is not None:
        risk_score = min(10.0, max(1.0, round(annual_vol / 6.0, 1)))
    risk_level = "Rendah" if risk_score <= 3.5 else ("Sedang" if risk_score <= 6.5 else "Tinggi")

    # Historical Pattern Discovery: RSI < 35 rebound or near support rebound (forward 10-day return)
    pattern_events = 0
    pattern_wins = 0
    for i in range(20, len(df) - 10):
        r_val = rsi14.iloc[i]
        if not np.isnan(r_val) and r_val < 38:
            pattern_events += 1
            fwd_ret = (close.iloc[i + 10] - close.iloc[i]) / close.iloc[i]
            if fwd_ret > 0.02:
                pattern_wins += 1

    return {
        "direction": direction,
        "score": score,
        "latest_close": round(latest_close, 2),
        "indicators": {
            "sma20": _clean_float(sma20.iloc[-1]),
            "sma50": _clean_float(sma50.iloc[-1]),
            "ema20": _clean_float(ema20.iloc[-1]),
            "ema50": _clean_float(ema50.iloc[-1]),
            "rsi14": latest_rsi,
            "macd": latest_macd,
            "macd_signal": latest_macd_sig,
            "macd_histogram": _clean_float(macd_hist.iloc[-1], 4),
            "bb_upper": _clean_float(bb_upper.iloc[-1]),
            "bb_lower": _clean_float(bb_lower.iloc[-1]),
            "volume_ma20": _clean_float(vol_ma20.iloc[-1], 0),
        },
        "levels": {
            "support": round(support_level, 2),
            "resistance": round(resistance_level, 2),
        },
        "risk": {
            "risk_score": risk_score,
            "risk_level": risk_level,
            "annual_volatility_pct": _clean_float(annual_vol),
            "max_drawdown_pct": _clean_float(max_drawdown),
            "var_95_1d_pct": _clean_float(var_95),
            "beta_vs_ihsg": _clean_float(beta, 2),
        },
        "historical_pattern": {
            "description": "Rebound setelah RSI(14) < 38 dalam 10 hari perdagangan",
            "occurrences": pattern_events,
            "positive_outcomes": pattern_wins,
            "small_sample_warning": pattern_events < 10,
        },
        "evidence": reasons,
        "invalidation": (
            f"Skenario {direction.lower()} melemah jika harga menutup di bawah support "
            f"Rp {support_level:,.0f}."
        ),
    }
