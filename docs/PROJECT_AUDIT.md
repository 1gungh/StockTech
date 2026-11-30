# StockTech — Complete Project Audit (`docs/PROJECT_AUDIT.md`)

**Audit Date:** 2026-11-30  
**Scope:** Full-stack audit of Flutter client (`lib/`), FastAPI backend (`backend/`), PostgreSQL/Alembic migrations, API configuration, environment variables, tests, and documentation.

---

## 1. Feature Classification Matrix

| Feature / Module | Status | Notes & Evidence |
|---|---|---|
| Splash, Onboarding & Risk Profile | **IMPLEMENTED** | Flutter screens + `RiskProfile` entity + navigation flow verified. |
| Authentication (Email/Password + Google OAuth) | **IMPLEMENTED** | FastAPI JWT + Argon2 + `RefreshSession`; Flutter secure storage + `AuthController`. Google OAuth requires `GOOGLE_WEB_CLIENT_ID` in `.env` (`CONFIGURATION REQUIRED`). |
| Five-Tab Navigation Shell | **IMPLEMENTED** | `Home`, `Pasar`, `AI`, `Strategi`, `Watchlist` in `MainNavigationShell`. Portfolio absent; Profile is NOT a 6th tab. |
| Portfolio Removal | **IMPLEMENTED** | Removed `backend/app/features/portfolio/`, removed Alembic `env.py` import, confirmed zero `/portfolio` routes in OpenAPI, cleaned docs. |
| Profile Page & Home Avatar Navigation | **IMPLEMENTED** | Tapping Home avatar opens `/home/profile` (nested under Home branch so bottom navigation stays visible). Supports Profil Risiko, Horizon (`H1`/`H5`/`H20`/`H60`), Mode Strategi, persistent Notifikasi (`SharedPreferences` + backend sync), honest disabled Biometrik, Tentang sheets, Logout. |
| Market Data Layer & Full IDX Stock Master | **PARTIALLY IMPLEMENTED** | YFinance provider works with caching, retries, and transparent `data_status` (`END_OF_DAY`/`DELAYED`/`CACHED`/`STALE`/`UNAVAILABLE`). **Limitation:** `IDX_UNIVERSE` currently holds 30 curated LQ45/IDX30 equities + on-demand YFinance search; full verified active IDX equity universe (Main/Development/Acceleration boards, ~900+ tickers) requires an official IDX/TICMI Stock Master feed (`BLOCKED BY EXTERNAL CREDENTIALS` / `USER APPROVAL REQUIRED`). |
| Professional Stock Chart System | **IMPLEMENTED** | CustomPainter `StockChart` with Candlestick (default), OHLC Bar, Line, Area, Volume panel, right-side price scale, bottom time scale, last-price marker, horizontal pan, pinch zoom, long-press/tap crosshair tooltip, EMA/SMA/Bollinger overlays, Trading Plan horizontal level/zone overlays, range chips (`1D`–`MAX`), fullscreen landscape view, and `GET /api/v1/charts/{ticker}/ohlcv`. |
| AI Trading Plan & Price Level Analysis | **IMPLEMENTED** | Dedicated Python engine (`backend/app/features/ai/trading_plan.py`, `tp-1.0.0`): S/R clustering (swings + pivots + MA confluence + ATR), IDX tick-size rounding, Entry strategies (`SUPPORT_BOUNCE`, `BREAKOUT`, `BREAKOUT_RETEST`), ATR stop loss, TP1–TP3, R/R gating, multi-timeframe (`H1`/`H5`/`H20`/`H60`), 9 setup statuses, Groq narrative explanation, and Flutter `TradingPlanCard` + chart overlays. |
| Strategy Lab (Builder, Backtesting, Simulasi, Riwayat, Template) | **IMPLEMENTED** | Search-first workflow (zero popular/preselected tickers). Backend `bt-2.0.0` (dynamic rule engine, fees, slippage, stop loss, take profit, look-ahead bias prevention, in-sample/out-of-sample, N-fold walk-forward), `mc-1.0.0` (Monte Carlo block bootstrap & GBM, percentile bands, Bearish/Base/Bullish scenarios from `±0.5σ`), templates without fabricated win rates, authenticated history (`backtest_runs` + `simulation_runs`). |
| AI Chat & Quantitative Analysis | **IMPLEMENTED** | Python `quant_engine.py` + `ai/router.py` + `GroqExplanationService`. Narrative explanation requires `GROQ_API_KEY` (`CONFIGURATION REQUIRED`); quantitative data works without it. |
| Indonesian Financial News | **IMPLEMENTED** | `GET /api/v1/news` & `/news/latest` via GDELT Doc 2.0 prioritizing Indonesian financial domains (`kontan.co.id`, `bisnis.com`, `cnbcindonesia.com`, `investor.id`, `katadata.co.id`, `antaranews.com`) with category classification and deduplication. Integrated into Home (`Berita Indonesia Terbaru`) and Stock Detail (`Berita` tab filtered by ticker). Dedicated licensed Indonesian news API optional for production (`CONFIGURATION REQUIRED`). |
| Official Issuer Disclosures (Keterbukaan Informasi BEI) | **BLOCKED BY EXTERNAL CREDENTIALS** | Endpoint `GET /api/v1/disclosures` & `/disclosures/latest` implemented and returns honest `UNAVAILABLE` status (zero fabricated disclosures) until an official IDX/TICMI disclosure feed is configured. |
| Watchlist | **IMPLEMENTED** | Authenticated CRUD API (`/api/v1/watchlist`), PostgreSQL `watchlist_items` migration, Flutter `WatchlistPage`. |
| Biometric Auth & Change Password | **NOT IMPLEMENTED** | Intentionally shown as unavailable in Profile UI (`local_auth` package and backend change-password endpoint not yet added). |

---

## 2. Configuration & Environment Findings

1. **Port Consistency (Resolved):**
   - `lib/core/network/api_config.dart` uses port `8000` by default (`--dart-define=API_BASE_URL=...` supported for Wi-Fi / production HTTPS).
   - `scripts/START_STOCKTECH.ps1` standardizes FastAPI on port `8000` and configures `adb reverse tcp:8000 tcp:8000` for physical Android devices over USB.
2. **PostgreSQL & Alembic:**
   - `backend/docker-compose.yml` provides `postgres:16-alpine` on `127.0.0.1:5432`.
   - New migration `8b2c4e1a9d31_add_profile_and_strategy_lab_tables.py` adds `user_profiles`, `strategies`, `backtest_runs`, and `simulation_runs`. Run `alembic upgrade head` against your PostgreSQL instance before starting the server.
3. **External Credentials (`CONFIGURATION REQUIRED`):**
   - `GROQ_API_KEY`: required in `backend/.env` for AI narrative explanations.
   - `GOOGLE_WEB_CLIENT_ID`: required if using Google Sign-In.
   - Official IDX / TICMI Market Data & Disclosure API keys: see `docs/MARKET_DATA_PROVIDER_EVALUATION.md` and `docs/USER_ACTION_REQUIRED.md`.
