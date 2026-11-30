# StockTech System Architecture

## 1. High-Level Architecture

StockTech uses a **Client-Server Clean Architecture**:

- **Mobile Client (Flutter / Dart):** Presentation, state management (Riverpod), navigation (GoRouter), secure token storage (`FlutterSecureStorage`), charting (`fl_chart`), and HTTP communication (`Dio`). Zero financial calculation or direct YFinance/Groq calls happen on the client.
- **Backend API (Python / FastAPI):** RESTful API under `/api/v1`, organized into modular layers:
  - `providers/`: Market data source interface and YFinance adapter.
  - `services/`: Market-data caching, quantitative technical analysis, and Groq explanation orchestration.
  - `models/` & `repositories/`: SQLAlchemy 2.0 ORM models and PostgreSQL persistence.
  - `schemas/`: Pydantic v2 request/response contracts.
  - `api/`: FastAPI routers and dependency injection.
- **Database (PostgreSQL 16):** Relational persistence managed with Alembic migrations.

## 2. Responsibility Separation (AI & Quant)

1. **Quantitative Engine (Python / Pandas / NumPy):** Computes SMA, EMA, RSI, MACD, Bollinger Bands, ATR, historical volatility, max drawdown, support/resistance, and strategy backtests.
2. **LLM Engine (Groq):** Receives verified quantitative JSON output and generates structured, educational explanations in Bahasa Indonesia.

## 3. Provider Abstraction

All market data flows through `MarketDataProvider` so YFinance can be swapped or supplemented with a licensed IDX feed in the future without modifying services or API routes.

## 4. Current Client and API Integration

The Flutter Home dashboard reads the IHSG summary, movers, and sentiment from the backend. Stock Detail requests historical OHLCV bars and quantitative analysis. AI Chat sends user prompts to `/ai/chat`. Watchlist reads and mutates the authenticated `/watchlist` endpoints.

The API router registers health, auth, profile, market/stocks, charts, stock analysis & trading plan, news & disclosures, AI, strategy lab, and watchlist. Portfolio is permanently out of scope and removed. Groq explanations are optional; quantitative results remain backend-generated.
