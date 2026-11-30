from __future__ import annotations

import math
from typing import Any, Literal

import numpy as np
import pandas as pd

from app.features.market.providers.market_data_provider import now_jakarta

METHODOLOGY_VERSION = "tp-1.0.0"

HorizonType = Literal["H1", "H5", "H20", "H60"]

HORIZON_CONFIG: dict[str, dict[str, Any]] = {
    "H1": {"lookback": 60, "swing_window": 3, "atr_sl_mult": 0.4, "atr_zone_mult": 0.35, "label": "Jangka sangat pendek (1 hari perdagangan)"},
    "H5": {"lookback": 120, "swing_window": 5, "atr_sl_mult": 0.5, "atr_zone_mult": 0.45, "label": "Jangka pendek (5 hari perdagangan)"},
    "H20": {"lookback": 200, "swing_window": 7, "atr_sl_mult": 0.75, "atr_zone_mult": 0.6, "label": "Jangka menengah (20 hari perdagangan)"},
    "H60": {"lookback": 300, "swing_window": 10, "atr_sl_mult": 1.0, "atr_zone_mult": 0.75, "label": "Jangka menengah-panjang (60+ hari perdagangan)"},
}

DISCLAIMER_ID = (
    "Informasi analitis berbasis data historis dan indikator teknikal, bukan saran investasi "
    "atau jaminan keuntungan. Keputusan transaksi sepenuhnya menjadi tanggung jawab pengguna."
)


def idx_tick_size(price: float) -> float:
    """IDX (BEI) Peraturan II-A price fraction (fraksi harga)."""
    if price < 200:
        return 1.0
    if price < 500:
        return 2.0
    if price < 2000:
        return 5.0
    if price < 5000:
        return 10.0
    return 25.0


def round_idx_tick(price: float, mode: Literal["nearest", "down", "up"] = "nearest") -> float:
    """Round a price to the valid IDX tick size."""
    if price <= 0 or math.isnan(price) or math.isinf(price):
        return 0.0
    tick = idx_tick_size(price)
    if mode == "down":
        val = math.floor(price / tick) * tick
    elif mode == "up":
        val = math.ceil(price / tick) * tick
    else:
        val = round(price / tick) * tick
    return float(max(tick, val))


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


def compute_atr(df: pd.DataFrame, period: int = 14) -> pd.Series:
    high = df["high"].astype(float)
    low = df["low"].astype(float)
    close = df["close"].astype(float)
    prev_close = close.shift(1)
    tr = pd.concat(
        [
            high - low,
            (high - prev_close).abs(),
            (low - prev_close).abs(),
        ],
        axis=1,
    ).max(axis=1)
    return tr.ewm(alpha=1.0 / period, adjust=False).mean()


def compute_adx(df: pd.DataFrame, period: int = 14) -> pd.Series:
    high = df["high"].astype(float)
    low = df["low"].astype(float)
    close = df["close"].astype(float)

    up_move = high.diff()
    down_move = -low.diff()

    plus_dm = pd.Series(np.where((up_move > down_move) & (up_move > 0), up_move, 0.0), index=df.index)
    minus_dm = pd.Series(np.where((down_move > up_move) & (down_move > 0), down_move, 0.0), index=df.index)

    atr = compute_atr(df, period).replace(0, np.nan)
    plus_di = 100.0 * (plus_dm.ewm(alpha=1.0 / period, adjust=False).mean() / atr)
    minus_di = 100.0 * (minus_dm.ewm(alpha=1.0 / period, adjust=False).mean() / atr)

    denom = (plus_di + minus_di).replace(0, np.nan)
    dx = 100.0 * ((plus_di - minus_di).abs() / denom)
    return dx.ewm(alpha=1.0 / period, adjust=False).mean()


def _detect_swing_levels(
    df: pd.DataFrame,
    window: int,
    atr: float,
    current_price: float,
    ema20: float,
    ema50: float,
) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    """
    Detect support & resistance zones by clustering swing highs/lows,
    classic pivot points, and moving-average confluence within an ATR-scaled tolerance.
    """
    highs = df["high"].astype(float).values
    lows = df["low"].astype(float).values
    closes = df["close"].astype(float).values
    n = len(df)

    swing_lows: list[float] = []
    swing_highs: list[float] = []

    for i in range(window, n - window):
        if lows[i] == np.min(lows[i - window : i + window + 1]):
            swing_lows.append(float(lows[i]))
        if highs[i] == np.max(highs[i - window : i + window + 1]):
            swing_highs.append(float(highs[i]))

    # Classic pivot points from the last 20 bars
    recent_slice = df.iloc[-min(20, n) :]
    p_high = float(recent_slice["high"].max())
    p_low = float(recent_slice["low"].min())
    p_close = float(recent_slice["close"].iloc[-1])
    pivot = (p_high + p_low + p_close) / 3.0
    piv_s1 = 2 * pivot - p_high
    piv_r1 = 2 * pivot - p_low
    piv_s2 = pivot - (p_high - p_low)
    piv_r2 = pivot + (p_high - p_low)

    tol = max(atr * 0.6, current_price * 0.012)
    half_band = max(atr * 0.25, idx_tick_size(current_price))

    def _cluster(points: list[float], is_support: bool) -> list[dict[str, Any]]:
        if not points:
            return []
        pts = sorted(points)
        clusters: list[list[float]] = []
        for p in pts:
            if not clusters or abs(p - np.mean(clusters[-1])) > tol:
                clusters.append([p])
            else:
                clusters[-1].append(p)

        zones: list[dict[str, Any]] = []
        for c in clusters:
            mid = float(np.mean(c))
            # Count how many bars reacted near this zone
            band_low = mid - half_band
            band_high = mid + half_band
            if is_support:
                touches = int(np.sum((lows <= band_high) & (closes >= band_low)))
            else:
                touches = int(np.sum((highs >= band_low) & (closes <= band_high)))
            touches = max(touches, len(c))

            # Check MA confluence
            confluences: list[str] = []
            if abs(mid - ema20) <= tol * 0.6:
                confluences.append("EMA20")
            if abs(mid - ema50) <= tol * 0.6:
                confluences.append("EMA50")

            basis_parts = [f"Swing {'low' if is_support else 'high'} ({touches}x uji)"]
            if confluences:
                basis_parts.append(" + ".join(confluences))

            strength = min(1.0, round(0.35 + 0.12 * min(touches, 4) + (0.12 if confluences else 0.0), 2))
            zones.append(
                {
                    "low": round_idx_tick(max(idx_tick_size(mid), min(c) - half_band * 0.5), "down"),
                    "high": round_idx_tick(max(c) + half_band * 0.5, "up"),
                    "mid": round_idx_tick(mid),
                    "touches": touches,
                    "strength": strength,
                    "basis": " + ".join(basis_parts),
                }
            )
        return zones

    # Support candidates below (or at) current price; include pivot levels as fallback
    sup_points = [p for p in swing_lows if p <= current_price * 1.005]
    if piv_s1 <= current_price:
        sup_points.append(piv_s1)
    if piv_s2 > 0 and piv_s2 <= current_price:
        sup_points.append(piv_s2)

    res_points = [p for p in swing_highs if p >= current_price * 0.995]
    if piv_r1 >= current_price:
        res_points.append(piv_r1)
    if piv_r2 >= current_price:
        res_points.append(piv_r2)

    supports = _cluster(sup_points, is_support=True)
    resistances = _cluster(res_points, is_support=False)

    # Sort supports closest below current price first (descending), resistances closest above first (ascending)
    supports = [z for z in supports if z["mid"] <= current_price * 1.01]
    supports.sort(key=lambda z: abs(current_price - z["mid"]))
    resistances = [z for z in resistances if z["mid"] >= current_price * 0.99]
    resistances.sort(key=lambda z: abs(z["mid"] - current_price))

    # Deduplicate overlapping zones and cap at 3
    def _dedup(zones: list[dict[str, Any]], prefix: str) -> list[dict[str, Any]]:
        selected: list[dict[str, Any]] = []
        for z in zones:
            if all(abs(z["mid"] - s["mid"]) > tol * 0.85 for s in selected):
                selected.append(z)
            if len(selected) == 3:
                break
        # Order S1 closest to price -> S2 -> S3; R1 closest -> R2 -> R3
        if prefix == "S":
            selected.sort(key=lambda z: z["mid"], reverse=True)
        else:
            selected.sort(key=lambda z: z["mid"])
        for idx, z in enumerate(selected, start=1):
            z["label"] = f"{prefix}{idx}"
        return selected

    return _dedup(supports, "S"), _dedup(resistances, "R")


def _higher_timeframe_direction(df: pd.DataFrame) -> tuple[str, str]:
    """Evaluate weekly (5-bar resampled) trend structure before shorter-term setup."""
    if len(df) < 50:
        return "NEUTRAL", "Data historis mingguan terbatas (< 50 bar harian)."
    closes = df["close"].astype(float)
    weekly = closes.iloc[::5]
    if len(weekly) < 10:
        return "NEUTRAL", "Sampel mingguan belum memadai."
    w_ema10 = weekly.ewm(span=10, adjust=False).mean().iloc[-1]
    w_ema20 = weekly.ewm(span=min(20, len(weekly)), adjust=False).mean().iloc[-1]
    last_w = float(weekly.iloc[-1])
    if last_w > w_ema10 > w_ema20:
        return "BULLISH", "Struktur timeframe lebih tinggi (mingguan) berada dalam tren naik."
    if last_w < w_ema10 < w_ema20:
        return "BEARISH", "Struktur timeframe lebih tinggi (mingguan) berada dalam tren turun."
    return "NEUTRAL", "Struktur timeframe lebih tinggi (mingguan) bergerak konsolidasi/sideways."


def map_freshness_to_data_status(freshness: str | None, source: str | None = None) -> str:
    """Map provider freshness metadata to transparent StockTech data status."""
    f = (freshness or "").lower()
    if f == "stale":
        return "STALE"
    if f == "cached":
        return "CACHED"
    if (source or "").lower().startswith("yfinance") or (source or "").lower().startswith("fake"):
        return "END_OF_DAY"
    if f == "fresh":
        return "DELAYED"
    return "UNAVAILABLE"


def compute_trading_plan(
    bars: list[dict[str, Any]],
    *,
    symbol: str,
    horizon: HorizonType = "H5",
    min_rr: float = 1.5,
    data_status: str = "END_OF_DAY",
    metadata: dict[str, Any] | None = None,
) -> dict[str, Any]:
    """
    Deterministic quantitative AI Trading Plan & Price Level Analysis engine.
    - Computes S/R zones, ATR stop loss, TP1-TP3, R/R, and entry strategy status.
    - Long-only by default (IDX equity market rules).
    - Never fabricates levels or artificially alters R/R.
    """
    if horizon not in HORIZON_CONFIG:
        raise ValueError(f"Horizon tidak valid: {horizon}. Gunakan H1, H5, H20, atau H60.")

    if len(bars) < 30:
        raise ValueError("Minimal 30 bar OHLCV historis diperlukan untuk menyusun Trading Plan.")

    cfg = HORIZON_CONFIG[horizon]
    df_full = pd.DataFrame(bars).copy()
    df = df_full.iloc[-min(cfg["lookback"], len(df_full)) :].reset_index(drop=True)

    close = df["close"].astype(float)
    high = df["high"].astype(float)
    low = df["low"].astype(float)
    open_ = df["open"].astype(float)
    volume = df["volume"].astype(float)

    current_price = float(close.iloc[-1])
    prev_close = float(close.iloc[-2])
    last_open = float(open_.iloc[-1])
    last_high = float(high.iloc[-1])
    last_low = float(low.iloc[-1])
    last_vol = float(volume.iloc[-1])
    last_ts = str(df["timestamp"].iloc[-1])

    ema20 = close.ewm(span=20, adjust=False).mean()
    ema50 = close.ewm(span=50, adjust=False).mean()
    sma200 = close.rolling(window=200).mean() if len(df) >= 200 else pd.Series([np.nan] * len(df))

    # RSI(14)
    delta = close.diff()
    gain = delta.clip(lower=0).rolling(window=14).mean()
    loss = (-delta.clip(upper=0)).rolling(window=14).mean()
    rs = gain / loss.replace(0, np.nan)
    rsi14 = 100.0 - (100.0 / (1.0 + rs))

    atr_series = compute_atr(df, 14)
    adx_series = compute_adx(df, 14)
    vol_ma20 = volume.rolling(window=20).mean()

    latest_ema20 = float(ema20.iloc[-1])
    latest_ema50 = float(ema50.iloc[-1])
    latest_sma200 = _clean_float(sma200.iloc[-1])
    latest_rsi = _clean_float(rsi14.iloc[-1])
    latest_atr = float(atr_series.iloc[-1]) if not math.isnan(float(atr_series.iloc[-1])) else current_price * 0.02
    latest_adx = _clean_float(adx_series.iloc[-1])
    latest_vol_ma20 = float(vol_ma20.iloc[-1]) if not math.isnan(float(vol_ma20.iloc[-1])) else last_vol
    atr_pct = round((latest_atr / current_price) * 100.0, 2) if current_price > 0 else 0.0

    # Trend classification
    if current_price > latest_ema20 > latest_ema50:
        trend_dir = "BULLISH"
    elif current_price < latest_ema20 < latest_ema50:
        trend_dir = "BEARISH"
    else:
        trend_dir = "NEUTRAL"

    htf_dir, htf_note = _higher_timeframe_direction(df_full)

    # Support & Resistance zones
    supports, resistances = _detect_swing_levels(
        df,
        window=cfg["swing_window"],
        atr=latest_atr,
        current_price=current_price,
        ema20=latest_ema20,
        ema50=latest_ema50,
    )

    # Risk class based on ATR%
    if atr_pct <= 1.8:
        risk_class = "RENDAH"
    elif atr_pct <= 3.5:
        risk_class = "SEDANG"
    else:
        risk_class = "TINGGI"

    evidence: list[str] = []
    warnings: list[str] = []

    is_current = data_status not in ("STALE", "UNAVAILABLE")
    if data_status == "END_OF_DAY":
        warnings.append("Data END_OF_DAY — bukan harga real-time.")
    elif data_status == "DELAYED":
        warnings.append("Data tertunda (DELAYED) — bukan harga real-time.")
    elif data_status == "STALE":
        warnings.append("Data pasar usang (STALE) — setup tidak dapat dianggap berlaku saat ini.")
    elif data_status == "UNAVAILABLE":
        warnings.append("Data pasar tidak tersedia.")

    if trend_dir == "BULLISH":
        evidence.append(f"Tren {horizon} bullish: harga di atas EMA20 ({round_idx_tick(latest_ema20):,.0f}) dan EMA50 ({round_idx_tick(latest_ema50):,.0f}).")
    elif trend_dir == "BEARISH":
        evidence.append(f"Tren {horizon} bearish: harga di bawah EMA20 ({round_idx_tick(latest_ema20):,.0f}) dan EMA50 ({round_idx_tick(latest_ema50):,.0f}).")
    else:
        evidence.append("Harga bergerak konsolidasi di sekitar EMA20 dan EMA50.")

    if latest_rsi is not None:
        evidence.append(f"RSI(14) berada di {latest_rsi:.1f}.")
    if latest_adx is not None:
        evidence.append(f"ADX(14) di {latest_adx:.1f} ({'tren kuat' if latest_adx >= 25 else 'tren moderat/lemah'}).")
    evidence.append(f"ATR(14) Rp {latest_atr:,.0f} ({atr_pct:.2f}% dari harga) -> volatilitas {risk_class.lower()}.")
    evidence.append(htf_note)

    # Candle rejection / bullish confirmation checks
    body = abs(current_price - last_open)
    lower_wick = min(current_price, last_open) - last_low
    candle_range = max(last_high - last_low, 1e-9)
    bullish_candle = current_price > last_open and current_price > prev_close
    rejection_candle = (lower_wick >= max(body * 1.1, candle_range * 0.35)) and (current_price >= last_open * 0.995)
    vol_confirmed = latest_vol_ma20 > 0 and last_vol >= latest_vol_ma20 * 1.15

    # Detect prior resistance for breakout / retest analysis (from bars excluding last 5)
    prior_window = df.iloc[:-5] if len(df) > 25 else df.iloc[:-1]
    prior_res_level = float(prior_window["high"].iloc[-min(40, len(prior_window)) :].max()) if len(prior_window) > 0 else None

    setup_type = "NONE"
    setup_status = "NO_VALID_SETUP"
    entry_zone: dict[str, float] | None = None
    stop_loss: dict[str, Any] | None = None
    take_profits: list[dict[str, Any]] = []
    confirmation_rules: list[str] = []
    confirmation_met = False
    invalidation = "Tidak ada setup long yang valid pada struktur harga saat ini."
    reward_risk: float | None = None
    attractive = False

    s1 = supports[0] if supports else None
    r1 = resistances[0] if resistances else None
    r2 = resistances[1] if len(resistances) >= 2 else None
    r3 = resistances[2] if len(resistances) >= 3 else None

    # 1. Check BREAKOUT_RETEST: closed above prior_res_level within last 5 bars, now retesting near prior_res_level
    recent_5 = df.iloc[-5:]
    broke_out_recently = (
        prior_res_level is not None
        and float(recent_5["close"].max()) > prior_res_level * 1.005
        and current_price >= prior_res_level * 0.985
        and current_price <= prior_res_level * 1.03
    )

    # 2. Check fresh BREAKOUT: latest close > prior_res_level while previous close <= prior_res_level
    fresh_breakout = (
        prior_res_level is not None
        and current_price > prior_res_level * 1.002
        and prev_close <= prior_res_level * 1.005
    )

    # 3. Check SUPPORT_BOUNCE: price near S1 (within 2.5% or 1.2*ATR above S1)
    near_support = (
        s1 is not None
        and current_price >= s1["low"] * 0.99
        and (current_price - s1["high"]) <= max(latest_atr * 1.2, current_price * 0.025)
    )

    # Long-only IDX equity filter: if bearish trend and bearish HTF and no strong reversal/support, no valid setup
    if fresh_breakout and trend_dir != "BEARISH":
        setup_type = "BREAKOUT"
        ez_low = round_idx_tick(prior_res_level, "down")
        ez_high = round_idx_tick(current_price + latest_atr * 0.25, "up")
        entry_zone = {"low": ez_low, "high": ez_high}
        sl_raw = prior_res_level - latest_atr * cfg["atr_sl_mult"]
        sl_price = round_idx_tick(sl_raw, "down")
        sl_basis = f"Di bawah bekas resistance Rp {round_idx_tick(prior_res_level):,.0f} - {cfg['atr_sl_mult']}x ATR"
        confirmation_rules = [
            f"Penutupan candle penuh di atas resistance Rp {round_idx_tick(prior_res_level):,.0f} (bukan sekadar wick)",
            "Volume breakout >= 1,15x rata-rata volume 20 hari",
            "RSI(14) tidak ekstrem overbought (< 78)",
        ]
        confirmation_met = vol_confirmed and (latest_rsi is None or latest_rsi < 78) and bullish_candle
        setup_status = "BREAKOUT_CONFIRMED" if confirmation_met else "WAIT_FOR_CONFIRMATION"
        invalidation = f"Breakout gagal (false breakout) jika penutupan harian kembali di bawah Rp {sl_price:,.0f}."
        evidence.append(f"Penutupan menembus resistance Rp {round_idx_tick(prior_res_level):,.0f} ({'dengan konfirmasi volume' if vol_confirmed else 'volume belum mengonfirmasi'}).")

    elif broke_out_recently and trend_dir != "BEARISH":
        setup_type = "BREAKOUT_RETEST"
        ez_low = round_idx_tick(prior_res_level - latest_atr * 0.2, "down")
        ez_high = round_idx_tick(prior_res_level + latest_atr * 0.35, "up")
        entry_zone = {"low": ez_low, "high": ez_high}
        sl_raw = ez_low - latest_atr * cfg["atr_sl_mult"]
        sl_price = round_idx_tick(sl_raw, "down")
        sl_basis = f"Di bawah zona retest - {cfg['atr_sl_mult']}x ATR"
        confirmation_rules = [
            f"Harga bertahan di atas bekas resistance Rp {round_idx_tick(prior_res_level):,.0f}",
            "Muncul candle penolakan / bullish close setelah retest",
        ]
        confirmation_met = rejection_candle or bullish_candle
        setup_status = "SETUP_AVAILABLE" if confirmation_met else "RETEST_IN_PROGRESS"
        invalidation = f"Retest gagal jika penutupan harian turun di bawah Rp {sl_price:,.0f}."
        evidence.append(f"Retest zona bekas resistance Rp {round_idx_tick(prior_res_level):,.0f} sedang berlangsung.")

    elif near_support and (trend_dir != "BEARISH" or htf_dir == "BULLISH"):
        setup_type = "SUPPORT_BOUNCE"
        ez_low = round_idx_tick(s1["low"], "down")
        ez_high = round_idx_tick(max(s1["high"], s1["mid"] + latest_atr * cfg["atr_zone_mult"]), "up")
        entry_zone = {"low": ez_low, "high": ez_high}
        sl_raw = s1["low"] - latest_atr * cfg["atr_sl_mult"]
        sl_price = round_idx_tick(sl_raw, "down")
        sl_basis = f"Di bawah zona S1 (Rp {s1['low']:,.0f}) - {cfg['atr_sl_mult']}x ATR"
        confirmation_rules = [
            f"Candle penolakan (pin bar / bullish engulfing) di zona S1 (Rp {ez_low:,.0f}–Rp {ez_high:,.0f})",
            "Penutupan harian lebih tinggi dari pembukaan dengan momentum membaik",
        ]
        confirmation_met = (rejection_candle or bullish_candle) and (latest_rsi is None or latest_rsi >= 32)
        if current_price > ez_high:
            setup_status = "ENTRY_ZONE_APPROACHING"
        elif confirmation_met:
            setup_status = "SETUP_AVAILABLE"
        else:
            setup_status = "WAIT_FOR_CONFIRMATION"
        invalidation = f"Setup batal jika penutupan harian turun di bawah Rp {sl_price:,.0f}."
        evidence.append(f"Harga mendekati/menguji zona support S1 (Rp {s1['low']:,.0f}–Rp {s1['high']:,.0f}).")

    elif s1 is not None and trend_dir == "BULLISH":
        # Bullish trend but price is extended above S1 -> approaching / wait for pullback
        setup_type = "SUPPORT_BOUNCE"
        ez_low = round_idx_tick(s1["low"], "down")
        ez_high = round_idx_tick(max(s1["high"], s1["mid"] + latest_atr * cfg["atr_zone_mult"]), "up")
        entry_zone = {"low": ez_low, "high": ez_high}
        sl_raw = s1["low"] - latest_atr * cfg["atr_sl_mult"]
        sl_price = round_idx_tick(sl_raw, "down")
        sl_basis = f"Di bawah zona S1 (Rp {s1['low']:,.0f}) - {cfg['atr_sl_mult']}x ATR"
        confirmation_rules = [
            f"Tunggu pullback sehat ke zona S1 (Rp {ez_low:,.0f}–Rp {ez_high:,.0f})",
            "Konfirmasi candle bullish saat menyentuh zona support",
        ]
        confirmation_met = False
        setup_status = "WAIT_FOR_CONFIRMATION"
        invalidation = f"Struktur tren naik melemah jika penutupan di bawah Rp {sl_price:,.0f}."
        evidence.append("Harga berada jauh di atas support terdekat; menunggu pullback agar rasio risiko/imbalan tetap sehat.")
    else:
        sl_price = None
        sl_basis = ""
        if trend_dir == "BEARISH":
            warnings.append("Tren bearish; rekomendasi short-selling tidak diaktifkan secara default untuk saham BEI.")

    # Compute Stop Loss details and Take Profits if we have a candidate entry_zone & sl_price
    if entry_zone is not None and sl_price is not None:
        entry_mid = round_idx_tick((entry_zone["low"] + entry_zone["high"]) / 2.0)
        risk = entry_mid - sl_price
        if risk <= 0:
            # Invalid geometry -> NO_VALID_SETUP
            setup_type = "NONE"
            setup_status = "NO_VALID_SETUP"
            entry_zone = None
            stop_loss = None
            take_profits = []
            reward_risk = None
            attractive = False
        else:
            dist_pct = round((risk / entry_mid) * 100.0, 2)
            stop_loss = {
                "price": sl_price,
                "basis": sl_basis,
                "distance_pct": dist_pct,
            }

            # Build TP1, TP2, TP3 only when technically justified (never force 3 targets)
            tp_candidates: list[tuple[float, str]] = []
            for r_zone in [r1, r2, r3]:
                if r_zone is not None and r_zone["mid"] > entry_mid + risk * 0.5:
                    tp_candidates.append((r_zone["mid"], f"Zona resistance {r_zone['label']} ({r_zone['basis']})"))

            # If in breakout with no overhead resistance, allow ATR-based structural projections (max 2)
            if not tp_candidates and setup_type in ("BREAKOUT", "BREAKOUT_RETEST"):
                tp1_atr = round_idx_tick(entry_mid + latest_atr * 2.0, "up")
                tp2_atr = round_idx_tick(entry_mid + latest_atr * 3.5, "up")
                tp_candidates.append((tp1_atr, "Proyeksi 2,0x ATR pasca-breakout"))
                tp_candidates.append((tp2_atr, "Proyeksi 3,5x ATR pasca-breakout"))

            # Deduplicate ascending
            tp_candidates.sort(key=lambda x: x[0])
            filtered_tps: list[tuple[float, str]] = []
            for price_tp, basis_tp in tp_candidates:
                if not filtered_tps or price_tp > filtered_tps[-1][0] * 1.015:
                    filtered_tps.append((price_tp, basis_tp))
                if len(filtered_tps) == 3:
                    break

            for idx, (tp_price, tp_basis) in enumerate(filtered_tps, start=1):
                rr = round((tp_price - entry_mid) / risk, 2)
                take_profits.append(
                    {
                        "label": f"TP{idx}",
                        "price": round_idx_tick(tp_price),
                        "basis": tp_basis,
                        "reward_risk": rr,
                    }
                )

            if take_profits:
                reward_risk = take_profits[0]["reward_risk"]
                # Check if target already reached or stop loss hit on latest close
                if current_price <= sl_price:
                    setup_status = "STOP_LOSS_HIT"
                    attractive = False
                elif current_price >= take_profits[0]["price"] and setup_type == "SUPPORT_BOUNCE":
                    setup_status = "TARGET_REACHED"
                    attractive = False
                elif reward_risk < min_rr:
                    attractive = False
                    warnings.append(
                        f"Rasio Risk/Reward TP1 ({reward_risk:.2f}x) di bawah batas minimum ({min_rr:.2f}x) — tidak menarik."
                    )
                    setup_status = "NO_VALID_SETUP"
                else:
                    attractive = True
            else:
                setup_status = "NO_VALID_SETUP"
                attractive = False
                warnings.append("Tidak ditemukan target resistance/struktur yang memadai di atas zona entry.")

    if not is_current and setup_status in ("SETUP_AVAILABLE", "BREAKOUT_CONFIRMED"):
        setup_status = "WAIT_FOR_CONFIRMATION"

    assumptions = [
        f"Horizon analisis {horizon}: {cfg['label']} (bukan jaminan periode kepemilikan).",
        "Long-only sesuai aturan umum pasar ekuitas reguler BEI (short-selling nonaktif).",
        "Fraksi harga (tick size) BEI Peraturan II-A diterapkan pada seluruh level harga.",
        "Biaya transaksi (beli ~0,15%, jual ~0,25%) dan slippage belum dikurangkan dari level harga.",
    ]

    return {
        "symbol": symbol.upper().removesuffix(".JK"),
        "methodology_version": METHODOLOGY_VERSION,
        "horizon": horizon,
        "timeframe": "1d",
        "lookback_bars": len(df),
        "data_status": data_status,
        "is_current": is_current,
        "metadata": metadata or {},
        "analysis_timestamp": now_jakarta().isoformat(),
        "last_bar_timestamp": last_ts,
        "current_price": round_idx_tick(current_price),
        "trend": {
            "direction": trend_dir,
            "ema20": _clean_float(latest_ema20),
            "ema50": _clean_float(latest_ema50),
            "sma200": latest_sma200,
            "adx14": latest_adx,
            "rsi14": latest_rsi,
            "higher_timeframe_direction": htf_dir,
            "higher_timeframe_note": htf_note,
        },
        "atr14": _clean_float(latest_atr),
        "atr_pct": atr_pct,
        "supports": supports,
        "resistances": resistances,
        "setup": {
            "bias": trend_dir,
            "type": setup_type,
            "status": setup_status,
            "entry_zone": entry_zone,
            "confirmation": confirmation_rules,
            "confirmation_met": confirmation_met,
            "invalidation": invalidation,
            "stop_loss": stop_loss,
            "take_profits": take_profits,
            "reward_risk": reward_risk,
            "min_reward_risk": min_rr,
            "attractive": attractive,
            "risk_class": risk_class,
        },
        "evidence": evidence,
        "assumptions": assumptions,
        "warnings": warnings,
        "disclaimer": DISCLAIMER_ID,
    }
