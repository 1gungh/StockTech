from __future__ import annotations

import math
from typing import Any, Literal

import numpy as np
import pandas as pd

MODEL_VERSION = "mc-1.0.0"

DISCLAIMER_SIM = (
    "Simulasi Monte Carlo bersifat probabilistik berdasarkan distribusi return historis, "
    "bukan prediksi pasti atau jaminan kinerja masa depan."
)


def run_monte_carlo_simulation(
    bars: list[dict[str, Any]],
    *,
    horizon_days: int = 60,
    n_paths: int = 1000,
    method: Literal["bootstrap", "gbm"] = "bootstrap",
    block_size: int = 5,
    seed: int | None = None,
) -> dict[str, Any]:
    """
    Forward probabilistic simulation engine (mc-1.0.0).
    - bootstrap: moving-block bootstrap preserving short-term volatility clustering & autocorrelation.
    - gbm: Geometric Brownian Motion calibrated from historical log-return mean & volatility.
    Scenario probabilities (Bearish / Base / Bullish) are derived directly from ±0.5σ of simulated terminal returns.
    """
    if len(bars) < 40:
        raise ValueError("Minimal 40 bar historis diperlukan untuk simulasi Monte Carlo.")
    if horizon_days < 5 or horizon_days > 504:
        raise ValueError("Horizon simulasi harus antara 5 hingga 504 hari perdagangan.")
    if n_paths < 100 or n_paths > 5000:
        raise ValueError("Jumlah skenario simulasi harus antara 100 hingga 5.000.")

    df = pd.DataFrame(bars)
    closes = df["close"].astype(float).values
    valid = closes[closes > 0]
    if len(valid) < 40:
        raise ValueError("Data harga penutupan tidak valid untuk simulasi.")

    log_returns = np.diff(np.log(valid))
    start_price = float(valid[-1])
    rng = np.random.default_rng(seed)

    if method == "bootstrap":
        blk = max(1, min(block_size, len(log_returns) // 4))
        n_blocks = math.ceil(horizon_days / blk)
        max_start = len(log_returns) - blk
        sim_log_rets = np.empty((n_paths, horizon_days), dtype=float)
        starts = rng.integers(0, max_start + 1, size=(n_paths, n_blocks))
        for p_idx in range(n_paths):
            seq = np.concatenate([log_returns[s : s + blk] for s in starts[p_idx]])
            sim_log_rets[p_idx] = seq[:horizon_days]
    elif method == "gbm":
        mu = float(np.mean(log_returns))
        sigma = float(np.std(log_returns, ddof=1))
        if sigma <= 0 or math.isnan(sigma):
            sigma = 0.015
        z = rng.standard_normal((n_paths, horizon_days))
        sim_log_rets = (mu - 0.5 * sigma * sigma) + sigma * z
    else:
        raise ValueError(f"Metode simulasi tidak dikenal: {method}")

    cum_log = np.cumsum(sim_log_rets, axis=1)
    prices = np.empty((n_paths, horizon_days + 1), dtype=float)
    prices[:, 0] = start_price
    prices[:, 1:] = start_price * np.exp(cum_log)

    # Percentile bands across horizon (downsample to <= 60 steps for mobile)
    steps = list(range(horizon_days + 1))
    if len(steps) > 60:
        idxs = np.linspace(0, horizon_days, 60, dtype=int).tolist()
    else:
        idxs = steps

    percentile_bands: list[dict[str, Any]] = []
    for s in idxs:
        col = prices[:, s]
        p5, p25, p50, p75, p95 = np.percentile(col, [5, 25, 50, 75, 95])
        percentile_bands.append(
            {
                "step": int(s),
                "p5": round(float(p5), 2),
                "p25": round(float(p25), 2),
                "p50": round(float(p50), 2),
                "p75": round(float(p75), 2),
                "p95": round(float(p95), 2),
            }
        )

    # Sample up to 12 paths for fan overlay
    sample_count = min(12, n_paths)
    sample_indices = np.linspace(0, n_paths - 1, sample_count, dtype=int)
    sample_paths = [[round(float(prices[i, s]), 2) for s in idxs] for i in sample_indices]

    final_prices = prices[:, -1]
    final_returns_pct = ((final_prices - start_price) / start_price) * 100.0

    pct_keys = [5, 10, 25, 50, 75, 90, 95]
    fp_vals = np.percentile(final_prices, pct_keys)
    fr_vals = np.percentile(final_returns_pct, pct_keys)
    final_price_percentiles = {f"p{k}": round(float(v), 2) for k, v in zip(pct_keys, fp_vals)}
    return_percentiles = {f"p{k}": round(float(v), 2) for k, v in zip(pct_keys, fr_vals)}

    prob_profit = float(np.mean(final_returns_pct > 0.0))
    var_95 = float(np.percentile(final_returns_pct, 5))
    tail = final_returns_pct[final_returns_pct <= var_95]
    es_95 = float(np.mean(tail)) if len(tail) > 0 else var_95

    # Scenarios derived from ±0.5σ around 0 (documented, non-arbitrary methodology)
    horizon_sigma = float(np.std(final_returns_pct, ddof=1)) if len(final_returns_pct) > 1 else 10.0
    threshold = max(2.0, 0.5 * horizon_sigma)

    bear_mask = final_returns_pct < -threshold
    base_mask = (final_returns_pct >= -threshold) & (final_returns_pct <= threshold)
    bull_mask = final_returns_pct > threshold

    def _scenario(name: str, label: str, mask: np.ndarray, definition: str) -> dict[str, Any]:
        prob = round(float(np.mean(mask)), 4)
        if np.any(mask):
            sub_ret = final_returns_pct[mask]
            sub_px = final_prices[mask]
            ret_range = [round(float(np.min(sub_ret)), 2), round(float(np.max(sub_ret)), 2)]
            med_px = round(float(np.median(sub_px)), 2)
        else:
            ret_range = [0.0, 0.0]
            med_px = round(start_price, 2)
        return {
            "name": name,
            "label": label,
            "probability": prob,
            "return_range_pct": ret_range,
            "median_price": med_px,
            "definition": definition,
        }

    scenarios = [
        _scenario(
            "BEARISH",
            "Bearish",
            bear_mask,
            f"Return akhir < -{threshold:.1f}% (-0,5σ horizon)",
        ),
        _scenario(
            "BASE",
            "Base",
            base_mask,
            f"Return akhir antara -{threshold:.1f}% s.d. +{threshold:.1f}% (±0,5σ horizon)",
        ),
        _scenario(
            "BULLISH",
            "Bullish",
            bull_mask,
            f"Return akhir > +{threshold:.1f}% (+0,5σ horizon)",
        ),
    ]

    # Return histogram (8 bins)
    counts, edges = np.histogram(final_returns_pct, bins=8)
    histogram = [
        {
            "from_pct": round(float(edges[i]), 1),
            "to_pct": round(float(edges[i + 1]), 1),
            "count": int(counts[i]),
        }
        for i in range(len(counts))
    ]

    method_desc = (
        f"Moving-block bootstrap (ukuran blok {block_size} hari) dari return log harian historis."
        if method == "bootstrap"
        else "Geometric Brownian Motion (GBM) terkalibrasi dari mean dan volatilitas return log historis."
    )

    assumptions = [
        method_desc,
        f"Horizon simulasi {horizon_days} hari perdagangan dengan {n_paths:,} lintasan acak.",
        f"Probabilitas skenario Bearish/Base/Bullish dihitung dari ambang ±0,5σ (±{threshold:.1f}%).",
        "Mengasumsikan distribusi volatilitas masa depan serupa periode historis; tidak menangkap shock fundamental mendadak.",
    ]

    return {
        "model_version": MODEL_VERSION,
        "method": method,
        "data_period": {
            "start": str(df["timestamp"].iloc[0]),
            "end": str(df["timestamp"].iloc[-1]),
            "bars": len(df),
        },
        "start_price": round(start_price, 2),
        "horizon_days": horizon_days,
        "n_paths": n_paths,
        "percentile_bands": percentile_bands,
        "sample_paths": sample_paths,
        "final_price_percentiles": final_price_percentiles,
        "return_percentiles": return_percentiles,
        "probability_profit": round(prob_profit, 4),
        "var_95_pct": round(var_95, 2),
        "expected_shortfall_95_pct": round(es_95, 2),
        "scenarios": scenarios,
        "histogram": histogram,
        "assumptions": assumptions,
        "disclaimer": DISCLAIMER_SIM,
    }
