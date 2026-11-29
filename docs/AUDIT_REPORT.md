# StockTech Project Audit

**Audit date:** 2026-11-28  
**Project:** StockTech (`1.0.0+1`)

## Project structure

- Flutter client at the repository root using Riverpod, GoRouter, Dio, `fl_chart`, and secure storage.
- FastAPI backend in `backend/` using SQLAlchemy, PostgreSQL, and Alembic.
- YFinance market-data provider and service are under `backend/app/features/market/`.
- Authentication and onboarding are implemented in both client and backend.

## Current feature status

| Feature | Status | Notes |
|---|---|---|
| Splash, onboarding, authentication | Implemented | Email/password, Google sign-in, session storage |
| Market instrument list and search | Implemented | Client consumes backend instruments endpoint |
| Home IHSG summary | Connected | Uses YFinance summary endpoint; displays freshness/source |
| Home movers | Connected | Gainers, losers, and volume categories come from API |
| Home market sentiment | Connected | Backend calculates score/evidence; Groq narrative is optional |
| Market news | Not integrated | Client explicitly shows unavailable state; no simulated headlines |
| Stock detail | Partially implemented | Company information, historical chart, and technical analysis; more fundamentals/news remain |
| AI chat | MVP implemented | Flutter sends prompts to backend `/ai/chat`; chat history is not persisted |
| Watchlist | MVP implemented | Authenticated API, Flutter list/add/remove, and Alembic table migration |
| Profile | Partial | Backend model/feature exists; profile page is still a placeholder |
| Strategy Lab | Partial | Backend feature code exists but API is not registered and Flutter page is still a placeholder |
| Portfolio | Partial | Backend models/feature code exist; API and Flutter integration remain |

## Backend API currently registered

`backend/app/api/router.py` includes health, authentication, market/stocks, stock analysis, AI, and watchlist routers. News, profile, strategy, and portfolio routers are not currently exposed through the API.

YFinance is used through the backend. Responses include source and freshness metadata, and the service can use stale cached values when an upstream refresh fails. YFinance data is not guaranteed real-time.

## Outstanding engineering work

1. Run the backend test suite after installing declared dependencies in the active environment.
2. Verify Alembic upgrade against a PostgreSQL instance; the new watchlist migration depends on the existing authentication migration chain.
3. Add deterministic tests for AI/chat and watchlist routes, including authentication and database behavior.
4. Add chart/fundamental/technical detail sections and loading, empty, retry, and stale-data tests.
5. Complete API registration and UI integration for profile, news, Strategy Lab, and portfolio.
6. Verify credentials remain environment-only and are not committed; use `.env.example` for names/placeholders only.
7. Update this audit and roadmap as remaining features are completed.

## Existing configurations to preserve

- PostgreSQL and Alembic.
- JWT authentication and Argon2 password hashing.
- Flutter's dark theme, StockTech logo, onboarding, navigation shell, and API configuration.
- The existing feature-oriented Flutter and FastAPI structures.
