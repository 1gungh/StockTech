# Product Requirements Document (PRD): StockTech

**Version:** 1.0  
**Last Updated:** 2026-11-28  
**Product Name:** StockTech  
**Tagline:** *Analyze Smarter. Invest Better.*  
**Target Market:** Indonesian Stock Exchange (BEI / IDX)  
**Primary Platform:** Android (iOS-compatible architecture)  
**Primary Language:** Bahasa Indonesia  

---

## 1. Product Overview

StockTech is an AI-powered Indonesian stock analysis and investment intelligence platform built with Flutter (mobile frontend), FastAPI (Python backend), PostgreSQL (database), YFinance (market data), and Groq (AI language & explanation engine). It empowers retail investors in Indonesia to understand IDX market conditions, discover stocks, analyze individual companies, evaluate historical price movements, backtest quantitative strategies, monitor watchlists, and manage personal portfolios.

StockTech provides analytical information and decision support. It does not guarantee investment profits or execute real brokerage trades.

## 2. Product Vision

To become the most transparent, data-driven, and accessible investment intelligence companion for Indonesian retail investors—combining rigorous Python-based quantitative financial calculations with clear, educational Bahasa Indonesia AI explanations.

## 3. Problem Statement

Indonesian retail investors face three core challenges:
1. **Information Overload & Fragmentation:** Price data, technical indicators, fundamentals, and news are scattered across multiple apps without unified context.
2. **Opaque "Black Box" Signals:** Many stock apps give buy/sell tips without explaining the underlying quantitative evidence, risk, or invalidation conditions.
3. **Lack of Strategy Validation:** Investors rarely backtest ideas with realistic Indonesian market assumptions (transaction fees, slippage, out-of-sample testing) before risking capital.

## 4. Product Objectives

1. Deliver reliable, cached, timestamped IDX market data via YFinance (`*.JK` and `^JKSE`) through FastAPI.
2. Separate quantitative computation (Python/Pandas/NumPy) from natural-language explanation (Groq LLM) so the AI never fabricates prices, ratios, or backtest metrics.
3. Provide an intuitive dark-fintech mobile experience in Bahasa Indonesia with explicit loading, empty, error, cached, and stale-data states.
4. Enable reproducible strategy backtesting and personal portfolio/watchlist tracking backed by PostgreSQL.

## 5. Target Users

- Indonesian retail stock investors (pemula hingga menengah) trading on BEI/IDX.
- Quantitative-curious investors who want to test technical strategies before applying them.
- Long-term and swing investors seeking structured risk assessment and AI-assisted research.

## 6. User Personas

| Persona | Profile | Primary Needs |
|---------|---------|---------------|
| **Raka (Pemula)** | 24yo, karyawan, baru mulai investasi di saham blue-chip (BBCA, BBRI, TLKM) | Penjelasan indikator yang mudah dipahami, analisis risiko, tampilan ringkas |
| **Dina (Swing Trader)** | 29yo, analis, aktif memantau 10–20 saham LQ45 | Chart historis multi-periode, screener/top movers, backtest EMA/RSI, watchlist alert |
| **Budi (Investor Jangka Panjang)** | 36yo, profesional | Pencatatan portofolio manual, valuasi & fundamental ringkas, berita relevan |

## 7. User Needs

- Melihat kondisi IHSG dan saham penggerak utama (Top Gainers, Top Losers, Top Volume) dengan timestamp yang jelas.
- Mencari emiten BEI berdasarkan ticker atau nama perusahaan.
- Melihat grafik historis OHLCV dan indikator teknikal pada halaman detail saham.
- Bertanya ke AI tentang prospek saham atau rekomendasi berbasis data kuantitatif nyata.
- Menguji strategi teknikal (EMA, SMA, RSI, MACD, Bollinger Bands) secara historis.
- Menyimpan saham pantauan di Watchlist dan mencatat kepemilikan di Portfolio.

---

## 8. Functional Requirements (MoSCoW & Status)

### F-01: Splash Screen & Session Restore
- **Priority:** Must Have | **Status:** Already implemented
- **Description:** Displays approved StockTech detective logo on dark navy background (`#0B1020`), restores JWT session from `FlutterSecureStorage`, and routes to Home or Welcome.
- **User Story:** Sebagai pengguna, saya ingin aplikasi memulihkan sesi login saya secara otomatis saat dibuka.
- **Acceptance Criteria:** Logo dan brand StockTech tampil di tengah layar; jika token valid, masuk ke `/home`; jika tidak, masuk ke `/welcome`.

### F-02: Onboarding & Investment Risk Profile
- **Priority:** Must Have | **Status:** Already implemented
- **Description:** Introduces StockTech capabilities (analisis pasar, AI intelligence, backtesting, manajemen risiko) and captures risk tolerance, investment horizon, and experience.
- **User Story:** Sebagai pengguna baru, saya ingin mengatur profil risiko investasi saya sebelum menggunakan aplikasi.
- **Acceptance Criteria:** Pengguna dapat memilih toleransi risiko, horizon, dan pengalaman serta meninjau ringkasannya.

### F-03: Authentication & User Profile
- **Priority:** Must Have | **Status:** Partially implemented (Auth implemented; Profile page is placeholder)
- **Description:** Email/password registration & login, Google OAuth2 sign-in, JWT access + refresh token rotation, logout, and User Profile accessible via Home avatar (not a bottom nav tab).
- **User Story:** Sebagai pengguna, saya ingin masuk dengan aman dan mengelola profil serta pengaturan akun saya.
- **Required Data:** `email`, `display_name`, `password` / `google_id_token`, `risk_tolerance`, `investment_horizon`, `experience_level`.
- **API Dependencies:** `POST /api/v1/auth/register`, `POST /api/v1/auth/login`, `POST /api/v1/auth/google`, `POST /api/v1/auth/refresh`, `POST /api/v1/auth/logout`, `GET /api/v1/auth/me`, `GET/PUT /api/v1/profile`.
- **UI States:** Loading, Validation Error, Auth Error, Authenticated.
- **Acceptance Criteria:** Pengguna dapat login, melihat profil melalui avatar Home, memperbarui preferensi risiko, dan logout.

### F-04: Home Dashboard
- **Priority:** Must Have | **Status:** Partially implemented (IHSG summary, movers, and sentiment are API-backed; news is explicitly unavailable)
- **Description:** Displays StockTech header, profile avatar, notification access, stock search bar, IHSG market summary + chart, Top Movers (Gainers/Losers/Volume), AI Market Sentiment, and Market News.
- **Business Logic:** Foreign net flow, advancers, and decliners are only shown when reliably provided; otherwise marked unavailable. Never hardcode screenshot numbers as live data.
- **API Dependencies:** `GET /api/v1/market/summary`, `GET /api/v1/market/movers`, `GET /api/v1/ai/sentiment`, `GET /api/v1/news`.
- **UI States:** Loading, Loaded (with source/time), Partial/Unavailable indicator, Error with Retry.
- **Acceptance Criteria:** IHSG, Top Movers, dan Sentiment menggunakan data backend; unavailable news is not replaced with sample headlines.

### F-05: Market Exploration (`Pasar`)
- **Priority:** Must Have | **Status:** Partially implemented (initial 30-stock tracked universe plus YFinance Yahoo symbol search; sorting, pagination, and freshness UI remain)
- **Description:** Searchable list using a curated initial IDX universe and Yahoo Finance symbol search for additional supported `.JK` listings, with refresh and navigation to Stock Detail. Yahoo's directory is unofficial and is not guaranteed to include every BEI listing.
- **API Dependencies:** `GET /api/v1/stocks/search?q=`, `GET /api/v1/market/instruments`.
- **UI States:** Loading, Empty, Loaded, Stale Warning, Error + Retry (never stuck in permanent loading).
- **Acceptance Criteria:** Pencarian ticker (mis. `BBCA`) dan nama perusahaan uses the backend Yahoo search endpoint, does not call API.co.id, and does not claim complete IDX or real-time coverage.

### F-06: Stock Detail (`Detail Saham`)
- **Priority:** Must Have | **Status:** Partially implemented (instrument details, period-selectable OHLCV chart, and technical analysis are connected)
- **Description:** Displays ticker, company name, latest available price, daily change, multi-period historical price chart (1W, 1M, 3M, 6M, 1Y), OHLCV, volume, market cap, fundamentals (when available), technical indicators, AI analysis tab, historical patterns, related news, and Watchlist toggle.
- **API Dependencies:** `GET /api/v1/stocks/{symbol}/info`, `GET /api/v1/stocks/{symbol}/history`, `GET /api/v1/stocks/{symbol}/analysis`.
- **Acceptance Criteria:** Grafik historis menggunakan data OHLCV dari backend YFinance; metrik yang tidak tersedia ditandai eksplisit.

### F-07: AI Analysis & AI Chat (`AI`)
- **Priority:** Must Have | **Status:** MVP implemented (backend analysis/chat endpoints and Flutter chat; history persistence and broader discovery UX remain)
- **Description:** Supports Stock Discovery (e.g., *"Saham apa yang menarik untuk dianalisis dalam jangka waktu satu bulan?"*), Individual Stock Analysis (e.g., *"Analisis saham BBCA"*), and conversational AI Chat.
- **Business Logic:** Python computes all technical indicators (EMA, SMA, RSI, MACD, Bollinger, support/resistance, risk/volatility/max drawdown) and quantitative ranking; Groq LLM explains the computed results in Bahasa Indonesia. If `GROQ_API_KEY` is missing, return a clear configuration status without fabricating AI text.
- **API Dependencies:** `POST /api/v1/ai/chat`, `GET /api/v1/stocks/{symbol}/analysis`, `GET /api/v1/ai/sentiment`.
- **Acceptance Criteria:** AI tidak pernah mengarang harga, rasio, atau hasil backtest; seluruh angka berasal dari backend Python.

### F-08: Strategy Lab & Backtesting (`Strategi`)
- **Priority:** Must Have | **Status:** Partial backend work exists; API is not registered and Flutter route remains a placeholder
- **Description:** Configure technical indicator strategies (EMA, SMA, RSI, MACD, Bollinger Bands, Volume), run historical backtests on IDX tickers, save strategies, and compare results.
- **Business Logic:** Backtester must apply transaction fees (default IDX buy/sell fee), slippage, strict chronological execution (no look-ahead bias / data leakage), and in-sample vs out-of-sample split reporting. Outputs: total return, win rate, profit factor, max drawdown, trade count, Sharpe ratio, equity curve.
- **API Dependencies:** `POST /api/v1/strategies/backtest`, `GET/POST /api/v1/strategies`.
- **Acceptance Criteria:** Backtest menghasilkan metrik yang deterministik dan reprodusibel dengan pemisahan in-sample dan out-of-sample.

### F-09: Watchlist (`Watchlist`)
- **Priority:** Must Have | **Status:** MVP implemented (authenticated CRUD API, database migration, and Flutter add/remove/list UI; integration tests remain)
- **Description:** Add/remove IDX stocks, view latest available prices and daily changes, persist per user in PostgreSQL, and navigate to Stock Detail.
- **API Dependencies:** `GET /api/v1/watchlist`, `POST /api/v1/watchlist`, `DELETE /api/v1/watchlist/{symbol}`.
- **Acceptance Criteria:** Perubahan watchlist tersimpan di PostgreSQL dan bertahan setelah aplikasi ditutup.

### F-10: Portfolio Management (`Portofolio`)
- **Priority:** Should Have | **Status:** Partial backend models exist; API and Flutter integration are not available
- **Description:** Manual portfolio tracking: total valuation, investment capital, unrealized P/L, realized P/L (from transaction records), holdings, average buy price, quantity, asset allocation, and transaction history. No brokerage integration claimed.
- **API Dependencies:** `GET /api/v1/portfolio`, `POST /api/v1/portfolio/transactions`, `DELETE /api/v1/portfolio/transactions/{id}`.
- **Acceptance Criteria:** Valuasi portofolio menggunakan harga valid terakhir dari backend dan menghitung P/L secara akurat.

### F-11: Market News Intelligence
- **Priority:** Should Have | **Status:** Planned
- **Description:** Fetches IDX/Indonesian market news (via GDELT Doc API when appropriate, with deduplication and publisher attribution) and summarizes/classifies sentiment.
- **API Dependencies:** `GET /api/v1/news`.
- **Acceptance Criteria:** Artikel memiliki headline, publisher, URL asli, timestamp publikasi, dan tidak memalsukan berita.

---

## 9. Non-Functional Requirements

- **Reliability:** Graceful fallback to valid cached data (marked `is_stale: true`) if YFinance fails; never fabricate financial values.
- **Timezone:** Consistent `Asia/Jakarta` (WIB, UTC+7) for market timestamps.
- **Maintainability:** Clean Architecture in Flutter; layered Router -> Service -> Repository/Provider in FastAPI.
- **Portability:** Android primary target, iOS-compatible Dart/Flutter code.

## 10. Application Navigation

- **Entry Flow:** `/splash` -> `/welcome` -> `/onboarding` -> `/onboarding/review` -> `/login` / `/register` -> `/home`
- **Bottom Navigation (5 Tabs):**
  1. `Home` (`/home`)
  2. `Pasar` (`/market`)
  3. `AI` (`/ai`)
  4. `Strategi` (`/strategy`)
  5. `Watchlist` (`/watchlist`)
- **Supporting Routes:** `/profile` (via Home avatar), `/portfolio` (via Home/Profile), `/stock/:ticker` (Stock Detail).

## 11. UI/UX Requirements

- Dark navy background (`#0B1020`), surface cards (`#121B34` / `#1B2747`), purple/blue accent (`#7967FF` / `#9A8BFF`), positive green (`#16C76B`), negative red (`#FF3F62`), warning amber (`#FFB020`).
- Reusable components, responsive layout, Bahasa Indonesia copy, explicit disclaimer badges.

## 12. Market Data Requirements

- Primary provider: `yfinance` via FastAPI (`*.JK` for IDX equities, `^JKSE` for IHSG).
- Zero `api.co.id` dependencies.
- Every response includes `symbol`, `source`, `retrieved_at`, `period`, `interval`, `freshness` (`fresh` | `cached` | `stale`), and `cached` boolean.
- YFinance is an unofficial Yahoo Finance interface; StockTech never promises real-time IDX feeds.

## 13. AI Requirements

- Groq API (`GROQ_API_KEY`, `GROQ_MODEL`) called exclusively from FastAPI.
- Quantitative engine in Python computes indicators, risk metrics, and rankings first; Groq receives structured verified facts to generate explanations.

## 14. Backend Requirements

- FastAPI + Pydantic v2 + SQLAlchemy 2.0 + Alembic.
- Modular structure separating `providers`, `services`, `schemas`, `models`, and `api` routes.

## 15. Database Requirements

- PostgreSQL 16 (via Docker Compose).
- Entities: `users`, `user_profiles`, `refresh_sessions`, `stocks`, `historical_prices`, `watchlists`, `watchlist_items`, `strategies`, `backtest_runs`, `portfolios`, `portfolio_holdings`, `transactions`, `ai_conversations`, `ai_messages`.

## 16. Security Requirements

- Secrets only in `backend/.env` (`.env` in `.gitignore`, `.env.example` sanitized).
- Argon2 password hashing (`pwdlib`), JWT HS256 access tokens, SHA-256 hashed refresh tokens in DB.
- No API keys or secrets stored in Flutter client code.

## 17. API Requirements

- Versioned under `/api/v1/`.
- Consistent JSON responses, proper HTTP status codes (`200`, `201`, `400`, `401`, `404`, `409`, `502`, `503`, `504`), Pydantic request/response validation.

## 18. Data Flow

`Flutter UI (Riverpod)` -> `Dio HTTP Client` -> `FastAPI Router` -> `Service Layer` -> `YFinance Provider / PostgreSQL / Groq Client` -> `Normalized Pydantic Response` -> `Flutter UI`.

## 19. User Flow

1. User opens app -> Splash restores session -> Home Dashboard shows IHSG & Top Movers.
2. User taps search or `Pasar` -> searches `BBCA` -> opens Stock Detail -> views OHLCV chart & technicals -> adds to Watchlist.
3. User opens `AI` -> asks about `BBCA` or 1-month stock ideas -> backend runs quantitative engine + Groq explanation.
4. User opens `Strategi` -> configures EMA 20/50 + RSI -> runs backtest -> reviews out-of-sample metrics.

## 20. Business Rules

- Tickers without suffix default to `.JK` unless index (`^JKSE`).
- Backtest default IDX transaction fee: 0.15% buy, 0.25% sell + configurable slippage (e.g., 0.1%).
- Out-of-sample split (e.g., 70% in-sample / 30% out-of-sample) is mandatory in Strategy Lab reports.

## 21. Error Handling

- Provider timeout/failure -> serve valid cached data with `stale` flag; if no cache, return `503`/`502` with user-friendly Bahasa Indonesia message in Flutter and Retry button.
- Missing `GROQ_API_KEY` -> return structured quantitative data with explicit notice that AI narrative is unavailable.

## 22. Data Freshness Requirements

- In-memory + DB caching with configurable TTL (`MARKET_CACHE_TTL_SECONDS`).
- Timestamps formatted in `Asia/Jakarta` (WIB).

## 23. Performance Requirements

- Cached market endpoints respond < 200ms; live YFinance fetch bounded by request timeout (15–20s) and concurrency limits.

## 24. Acceptance Criteria

See Section 14 of Master Development Plan (15 criteria covering Flutter build, backend startup, DB connectivity, YFinance `.JK` & `^JKSE`, metadata timestamps, search, charts, watchlist, AI, backtesting, portfolio, error states, zero `api.co.id`, and matching docs).

## 25. Product Limitations

- YFinance data is delayed/EOD and unofficial; not suitable for high-frequency or real-time order execution.
- Some IDX fundamental fields may be incomplete or null from Yahoo Finance.
- Foreign net flow and IDX market breadth (advancers/decliners across all 900+ tickers) are not reliably provided by YFinance and will show unavailable unless computed from a tracked universe or external reliable feed.

## 26. Development Roadmap

Phases 0–8 tracked in [ROADMAP.md](file:///d:/Documents/Kuliah/Semester%205/StockTech/docs/ROADMAP.md).

## 27. Future Enhancements

- Real-time licensed IDX data feed integration (via `MarketDataProvider` interface).
- Price & signal push notifications.
- Walk-forward multi-fold optimization UI.
