# StockTech Data Dictionary

The ORM models below are present in the codebase, but not every listed table has an Alembic migration yet. The currently registered migration chain creates `users`, `refresh_sessions`, and `watchlist_items`. Other feature tables remain planned persistence until their migrations are added and applied.

## Core Database Entities (PostgreSQL)

| Table | Purpose | Key Columns |
|-------|---------|-------------|
| `users` | Registered user accounts | `id (UUID PK)`, `display_name`, `email (unique)`, `password_hash`, `google_sub`, `is_active`, `created_at`, `updated_at` |
| `user_profiles` | Investment preferences | `id (UUID PK)`, `user_id (FK users)`, `risk_tolerance`, `investment_horizon`, `experience_level`, `updated_at` |
| `refresh_sessions` | JWT refresh token rotation | `id (UUID PK)`, `user_id (FK users)`, `token_hash`, `expires_at`, `revoked_at` |
| `stocks` | Tracked IDX universe metadata | `symbol (PK, e.g. BBCA.JK)`, `ticker (e.g. BBCA)`, `name`, `sector`, `subsector`, `indexes`, `is_active`, `updated_at` |
| `historical_prices` | Cached daily OHLCV bars | `id`, `symbol (FK stocks)`, `trade_date`, `open`, `high`, `low`, `close`, `volume`, `source`, `fetched_at` |
| `watchlist_items` | User watchlists | `id (UUID PK)`, `user_id (FK users)`, `symbol`, `notes`, `created_at` |
| `strategies` | Saved quantitative strategies | `id (UUID PK)`, `user_id (FK users)`, `name`, `symbol`, `indicator_type`, `parameters (JSON)`, `created_at` |
| `backtest_runs` | Executed backtest results | `id (UUID PK)`, `user_id (FK users)`, `strategy_id`, `symbol`, `metrics (JSON)`, `created_at` |
| `portfolio_holdings` | Aggregated user stock positions | `id (UUID PK)`, `user_id (FK users)`, `symbol`, `quantity`, `average_price`, `updated_at` |
| `portfolio_transactions` | Manual buy/sell ledger | `id (UUID PK)`, `user_id (FK users)`, `symbol`, `tx_type (BUY/SELL)`, `quantity`, `price`, `fee`, `executed_at` |
| `ai_conversations` | AI chat sessions | `id (UUID PK)`, `user_id (FK users)`, `title`, `created_at` |
| `ai_messages` | Individual AI chat turns | `id (UUID PK)`, `conversation_id (FK)`, `role`, `content`, `metadata (JSON)`, `created_at` |

## Current persisted tables

- `users`
- `refresh_sessions`
- `watchlist_items`
