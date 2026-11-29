# StockTech Technical Decisions

| ID | Decision | Rationale |
|----|----------|-----------|
| **TD-01** | Replace API.co.id with `yfinance` | Cancelled API.co.id integration; YFinance provides free (unofficial, delayed/EOD) historical OHLCV and basic info for supported `.JK` and `^JKSE` tickers via FastAPI. |
| **TD-02** | Wrap YFinance behind `MarketDataProvider` ABC | Enables future migration to licensed IDX data feeds without changing services or endpoints. |
| **TD-03** | Separate Python Quant Engine from Groq LLM | Prevents LLM hallucination of prices, ratios, and backtest metrics. Python computes all numbers; Groq explains them. |
| **TD-04** | No Redis/Celery | In-memory TTL cache + PostgreSQL persistence suffices for current scale without extra infrastructure complexity. |
| **TD-05** | Keep Riverpod + GoRouter + Dio + FL Chart | Already established in Flutter codebase; avoids unnecessary rewrites. |
| **TD-06** | Explicit Stale/Unavailable States | YFinance is unofficial and EOD/delayed; UI and API always include source, timestamp (`Asia/Jakarta`), and `freshness`. |
| **TD-07** | Yahoo Finance ticker search | Search non-empty ticker/company queries through `yfinance.Search`, filtered to Yahoo's Jakarta-listed `.JK` equities. Empty search uses the curated tracked universe; Yahoo is not treated as a complete IDX master directory or real-time feed. |
| **TD-08** | Groq credentials stay backend-only | Set `GROQ_API_KEY` in the ignored `backend/.env`; Flutter only calls StockTech's API. The AI status endpoint reports readiness, never the secret. |
