# StockTech — Analysis, Trading Plan & Strategy Lab API Contract

Base: `/api/v1`. All prices are IDR. All timestamps are ISO-8601 with `+07:00`.
Every response carries `metadata` (from the market data layer) and a
`data_status` field: `REALTIME | DELAYED | END_OF_DAY | HISTORICAL | CACHED | STALE | UNAVAILABLE`.
No endpoint fabricates values; missing values are `null`.

---

## 1. Chart data

### `GET /charts/{ticker}/ohlcv?range=3M&interval=1d`
- `range`: `1D 1W 1M 3M 6M 1Y 3Y 5Y MAX`
- `interval`: `1m 5m 15m 30m 1h 1d 1wk 1mo` (validated against provider capability)

```json
{
  "symbol": "BBCA", "range": "3M", "interval": "1d",
  "data_status": "END_OF_DAY",
  "metadata": { "source": "yfinance", "retrieved_at": "...", "freshness": "fresh", "cached": false },
  "bars": [ { "timestamp": "2026-09-01T00:00:00+07:00", "open": 9000, "high": 9100, "low": 8950, "close": 9050, "volume": 123456 } ],
  "previous_close": 9000.0,
  "last": 9050.0, "change": 50.0, "change_pct": 0.56
}
```

### `GET /charts/{ticker}/available-timeframes`
```json
{ "symbol": "BBCA", "provider": "yfinance",
  "intervals": [ { "interval": "1d", "label": "Harian", "max_range": "MAX", "intraday": false } ],
  "ranges": ["1D","1W","1M","3M","6M","1Y","3Y","5Y","MAX"] }
```

---

## 2. Trading Plan

### `GET /stocks/{ticker}/trading-plan?horizon=H5&min_rr=1.5&explain=true`
- `horizon`: `H1 | H5 | H20 | H60` (trading-day horizons, not guaranteed holding periods)
- `min_rr`: minimum acceptable reward/risk for TP1 (default 1.5)

```json
{
  "symbol": "BBCA",
  "methodology_version": "tp-1.0.0",
  "horizon": "H5",
  "timeframe": "1d",
  "lookback_bars": 250,
  "data_status": "END_OF_DAY",
  "is_current": true,
  "metadata": { "...": "..." },
  "analysis_timestamp": "2026-11-30T08:00:00+07:00",
  "last_bar_timestamp": "2026-11-28T00:00:00+07:00",
  "current_price": 9475.0,
  "trend": {
    "direction": "BULLISH",            // BULLISH | NEUTRAL | BEARISH
    "ema20": 9300.0, "ema50": 9100.0, "sma200": 8800.0,
    "adx14": 24.1, "rsi14": 61.2,
    "higher_timeframe_direction": "BULLISH",
    "higher_timeframe_note": "Struktur mingguan searah."
  },
  "atr14": 145.0, "atr_pct": 1.53,
  "supports": [
    { "label": "S1", "low": 9075.0, "high": 9125.0, "mid": 9100.0, "touches": 4, "strength": 0.78,
      "basis": "Swing low berulang (4x) + EMA50" }
  ],
  "resistances": [
    { "label": "R1", "low": 9775.0, "high": 9825.0, "mid": 9800.0, "touches": 3, "strength": 0.66, "basis": "..." }
  ],
  "setup": {
    "bias": "BULLISH",                  // BULLISH | NEUTRAL | BEARISH
    "type": "SUPPORT_BOUNCE",           // SUPPORT_BOUNCE | BREAKOUT | BREAKOUT_RETEST | NONE
    "status": "WAIT_FOR_CONFIRMATION",  // see list below
    "entry_zone": { "low": 9100.0, "high": 9175.0 },   // nullable
    "confirmation": ["Candle penolakan (pin bar / bullish engulfing) di zona S1", "..."],
    "confirmation_met": false,
    "invalidation": "Penutupan harian di bawah 8.975",
    "stop_loss": { "price": 8975.0, "basis": "Di bawah S1 - 0,5x ATR", "distance_pct": 1.9 },   // nullable
    "take_profits": [
      { "label": "TP1", "price": 9800.0, "basis": "R1", "reward_risk": 3.1 }
    ],
    "reward_risk": 3.1,                 // TP1 based, nullable
    "min_reward_risk": 1.5,
    "attractive": true,
    "risk_class": "SEDANG"              // RENDAH | SEDANG | TINGGI
  },
  "evidence": ["Harga di atas EMA20 & EMA50", "..."],
  "assumptions": ["Data EOD harian", "Biaya beli 0,15%, jual 0,25%, slippage 0,1% belum dimasukkan ke level", "Tick size BEI diterapkan"],
  "warnings": ["Data END_OF_DAY — bukan harga real-time"],
  "ai_explanation": { "ai_narrative_available": false, "model": null, "explanation": "..." },
  "disclaimer": "Informasi analitis, bukan saran investasi..."
}
```

Status values: `SETUP_AVAILABLE, WAIT_FOR_CONFIRMATION, ENTRY_ZONE_APPROACHING, BREAKOUT_CONFIRMED,
RETEST_IN_PROGRESS, TARGET_REACHED, STOP_LOSS_HIT, SETUP_INVALIDATED, NO_VALID_SETUP`.
When status is `NO_VALID_SETUP`, `entry_zone`, `stop_loss`, `take_profits` may be null / empty.

### `GET /stocks/{ticker}/trading-plan/multi`
`{ "symbol": "BBCA", "plans": { "H1": {...}, "H5": {...}, "H20": {...}, "H60": {...} } }` (each item = the object above without `ai_explanation`).

---

## 3. Strategy Lab

### Operand grammar (Builder conditions)
`CLOSE, OPEN, HIGH, LOW, VOLUME, EMA(n), SMA(n), RSI(n), MACD(f,s,sig), MACD_SIGNAL(f,s,sig), MACD_HIST(f,s,sig),
BB_UPPER(n,k), BB_MID(n,k), BB_LOWER(n,k), ATR(n), ADX(n), VOLUME_SMA(n)` or a numeric literal (`"70"`).
Operators: `crosses_above, crosses_below, gt, gte, lt, lte`.

### `POST /strategies/backtest`
```json
{
  "symbol": "BBCA",
  "period": "3y",                       // 1y 2y 3y 5y 10y max
  "strategy_name": "EMA 20/50 + RSI",
  "entry": { "logic": "AND", "conditions": [ { "left": "EMA(20)", "op": "crosses_above", "right": "EMA(50)" }, { "left": "RSI(14)", "op": "lt", "right": "70" } ] },
  "exit":  { "logic": "OR",  "conditions": [ { "left": "EMA(20)", "op": "crosses_below", "right": "EMA(50)" }, { "left": "RSI(14)", "op": "gt", "right": "75" } ] },
  "stop_loss_pct": 5.0,                 // nullable
  "take_profit_pct": 10.0,              // nullable
  "position_size_pct": 100.0,
  "initial_capital": 100000000,
  "buy_fee_pct": 0.15, "sell_fee_pct": 0.25, "slippage_pct": 0.10,
  "walk_forward_folds": 5
}
```
Legacy body `{symbol, period, indicator_type, parameters}` is still accepted.

Response:
```json
{
  "run_id": "uuid|null", "symbol": "BBCA", "period": "3y", "engine_version": "bt-2.0.0",
  "data_status": "END_OF_DAY", "metadata": {...},
  "data_range": { "start": "...", "end": "...", "bars": 740 },
  "metrics": {
    "net_return_pct": 14.2, "cagr_pct": 4.5, "win_rate_pct": 57.0, "profit_factor": 1.6,
    "max_drawdown_pct": -8.4, "sharpe_ratio": 1.21, "total_trades": 34,
    "avg_trade_return_pct": 0.4, "best_trade_pct": 9.1, "worst_trade_pct": -5.0,
    "avg_holding_bars": 7.5, "exposure_pct": 41.0,
    "buy_and_hold_return_pct": 9.7, "final_equity": 114200000
  },
  "in_sample": { ...metrics subset... }, "out_of_sample": { ... },
  "walk_forward": [ { "fold": 1, "start": "...", "end": "...", "strategy_return_pct": 2.1, "buy_hold_return_pct": 1.0, "trades": 6 } ],
  "walk_forward_positive_folds": 4,
  "equity_curve": [ { "timestamp": "...", "equity": 100000000, "buy_hold": 100000000 } ],
  "trades": [ { "entry_time": "...", "exit_time": "...", "entry_price": 9000, "exit_price": 9300, "return_pct": 2.9, "pnl": 2900000, "bars_held": 5, "exit_reason": "SIGNAL|STOP_LOSS|TAKE_PROFIT|END_OF_DATA" } ],
  "assumptions": [ "..." ],
  "warnings": [ "Jumlah trade < 30 — signifikansi statistik rendah" ]
}
```

### `POST /strategies/simulate`
```json
{ "symbol": "BBCA", "period": "3y", "horizon_days": 60, "n_paths": 1000,
  "method": "bootstrap",               // bootstrap | gbm
  "block_size": 5, "seed": 42 }
```
Response:
```json
{
  "run_id": "uuid|null", "symbol": "BBCA", "model_version": "mc-1.0.0", "method": "bootstrap",
  "data_status": "END_OF_DAY", "metadata": {...},
  "data_period": { "start": "...", "end": "...", "bars": 740 },
  "start_price": 9475.0, "horizon_days": 60, "n_paths": 1000,
  "percentile_bands": [ { "step": 0, "p5": 9475, "p25": 9475, "p50": 9475, "p75": 9475, "p95": 9475 } ],
  "sample_paths": [ [9475.0, 9500.0, "..."] ],
  "final_price_percentiles": { "p5": 8600, "p10": 8800, "p25": 9150, "p50": 9520, "p75": 9900, "p90": 10250, "p95": 10450 },
  "return_percentiles": { "p5": -9.2, "...": 0 },
  "probability_profit": 0.54,
  "expected_shortfall_95_pct": -12.3, "var_95_pct": -9.2,
  "scenarios": [
    { "name": "BEARISH", "label": "Bearish", "probability": 0.27, "return_range_pct": [-30.1, -4.2], "median_price": 8900, "definition": "Return akhir < -0,5σ horizon" },
    { "name": "BASE", "...": "..." }, { "name": "BULLISH", "...": "..." }
  ],
  "histogram": [ { "from_pct": -20, "to_pct": -15, "count": 12 } ],
  "assumptions": ["Bootstrap blok 5 hari atas return log harian 3 tahun terakhir", "..."],
  "disclaimer": "Simulasi probabilistik, bukan prediksi pasti."
}
```

### `GET /strategies/history` (auth required)
`{ "items": [ { "id": "uuid", "kind": "BACKTEST|SIMULATION", "symbol": "BBCA", "name": "...", "created_at": "...", "headline_metric": { "label": "Net return", "value": 14.2, "unit": "%" }, "engine_version": "...", "data_source": "yfinance" } ] }`

### `GET /strategies/history/{id}` (auth required)
Returns stored `{ "kind", "request", "result" }`.

### `GET /strategies/templates`
`{ "templates": [ { "id": "golden_cross", "name": "...", "description": "...", "category": "TREND|MEAN_REVERSION|MOMENTUM|BREAKOUT|VOLATILITY", "difficulty": "PEMULA|MENENGAH|LANJUTAN", "config": { ...same shape as backtest body without symbol... } } ] }`
Templates carry **no** performance numbers; performance must come from an actual backtest.

### Stock search for Strategy Lab
Uses existing `GET /stocks/search?q=` → `items[]` with `symbol, name, sector, subsector, board, listing_status, data_available`.
