# StockTech API Contract (`/api/v1`)

All responses use JSON. Market data includes source, retrieval time, freshness, and cache metadata where applicable. YFinance data is delayed/end-of-day and is not guaranteed to be real-time.

## Implemented endpoints

### Health and authentication
- `GET /health` — Service and database health check.
- `POST /auth/register` — Register with email and password.
- `POST /auth/login` — Authenticate with email and password.
- `POST /auth/google` — Authenticate with a Google ID token.
- `POST /auth/refresh` — Rotate refresh token.
- `POST /auth/logout` — Revoke refresh token.
- `GET /auth/me` — Get the current authenticated user.

### Market data (YFinance)
- `GET /market/instruments` — Tracked IDX instruments with latest available quotes.
- `GET /market/summary` — IHSG (`^JKSE`) summary, daily change, chart series, and market status.
- `GET /market/movers?category=gainers|losers|volume&limit=5` — Movers from the tracked IDX universe.
- `GET /stocks/search?q={query}` — Search by ticker or company name.
- `GET /stocks/{symbol}/info` — Stock information and available fundamentals.
- `GET /stocks/{symbol}/history?period=3mo&interval=1d` — Historical OHLCV data.
- `GET /stocks/{symbol}/analysis` — Quantitative technical analysis and optional Groq explanation.

Market-data routes return `metadata` containing source, retrieval time, period/interval, freshness (`fresh`, `cached`, or `stale`), and cache status. Errors are returned with meaningful HTTP status codes; unavailable provider data is not replaced with sample values.

### AI
- `GET /ai/sentiment` — Quantitative market sentiment, evidence, and optional AI explanation.
- `GET /ai/status` — Reports whether Groq is configured and the active data provider; never returns API credentials.
- `POST /ai/chat` — Request body: `{"message": "Analisis saham BBCA"}`. Uses backend market history and quantitative calculations; Groq explanation is optional.

AI routes are currently public and do not persist chat history. If Groq is not configured, responses identify that fact and return verified quantitative output where available.

Non-empty stock searches use Yahoo Finance's public symbol search and return matching IDX (`.JK`) listings that Yahoo exposes. Empty searches return StockTech's curated tracked universe; this is not a complete official IDX directory. Yahoo search is unofficial, can be throttled or change, and does not provide a licensed real-time IDX feed.

### Watchlist (authenticated)
- `GET /watchlist` — List the current user's watchlist and available quote data.
- `POST /watchlist` — Request body: `{"symbol": "BBCA", "notes": "optional"}`.
- `DELETE /watchlist/{symbol}` — Remove a symbol from the current user's watchlist.

Watchlist data requires a bearer access token. The `watchlist_items` table is created by the Alembic migration `4f9b9d1c2a70`.

## Planned, not yet exposed

The following features are documented product requirements but are not currently registered as API routes:

- Profile preference endpoints.
- News discovery via GDELT.
- Strategy persistence and backtesting endpoints.
- Portfolio and transaction endpoints.

Do not treat these routes as available until their backend implementation and tests are added.
