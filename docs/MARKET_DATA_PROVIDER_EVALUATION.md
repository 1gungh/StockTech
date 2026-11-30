# StockTech — Market Data Provider Evaluation (`docs/MARKET_DATA_PROVIDER_EVALUATION.md`)

**Date:** 2026-11-30  
**Scope:** Evaluation of market data providers for complete Indonesia Stock Exchange (IDX / BEI) equity coverage (~900+ active listings across Main, Development, and Acceleration boards), historical & intraday OHLCV, fundamentals, corporate actions, and official disclosures.

> **Policy Note:** API.co.id remains cancelled and is excluded. No paid subscription or license agreement has been purchased; any paid provider requires explicit user approval.

---

## 1. Provider Comparison Matrix

| Provider | Official Docs URL | IDX Coverage | Historical | Intraday | OHLCV | Fundamentals | Corporate Actions | Rate Limits | Pricing (Public Est.) | Auth | Licensing & Display Restrictions | Integration Complexity | Recommendation |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **Official IDX Market Data (BEI)** | https://www.idx.co.id/en/market-data/ | **100% Authoritative** (All boards, IPOs, suspensions, delistings) | Full EOD + tick archive | Real-time & Delayed feeds | Yes | Financial reports via IDX | Official | Contract-based | Commercial enterprise license (fee per feed + redistribution fee) | Dedicated / leased / FIX / ITCH | Strict redistribution & per-user display fees; requires legal agreement with PT BEI | High | **Primary target for commercial production** once budget & legal licensing are approved |
| **TICMI (The Indonesia Capital Market Institute / IDX Data Subsidiary)** | https://www.ticmi.co.id / https://data.ticmi.co.id | **100% Authoritative** IDX equity universe + official disclosures | Full multi-year EOD & historical | Available on select packages | Yes | Official IDX financial statements | Official (dividends, splits, RUPS, disclosures) | Plan-based | Commercial / academic / enterprise quotes (IDR) | API Key / OAuth | Clear Indonesian capital market data redistribution licensing | Medium | **Best production candidate for Indonesian Stock Master + Disclosures + Fundamentals** |
| **EODHD (EOD Historical Data)** | https://eodhd.com/financial-apis/ | Broad `.JK` exchange list (~850–900+ tickers; requires cross-check vs IDX) | 20+ years EOD | 1m / 5m / 1h (paid tiers) | Yes | Yes (Fundamentals plan) | Dividends & Splits | 100,000 req/day (paid) | ~USD 19.99–99.99/mo (display redistribution requires commercial license) | API Token | Standard plans are personal/internal; public mobile app display requires commercial redistribution add-on | Low | **Strong MVP / staging upgrade** over YFinance if commercial display license is approved |
| **Twelve Data** | https://twelvedata.com/docs | Partial-to-broad IDX (`XIDX`) depending on tier | Multi-year EOD | 1m–1h on Pro+ plans | Yes | Limited on IDX | Partial | 8 req/min (free) to 1,500+/min (Grow/Pro) | Free tier (non-commercial) / USD 29–229+/mo | API Key | Commercial redistribution requires Enterprise plan | Low | Viable international secondary provider; verify full IDX board coverage before committing |
| **Financial Modeling Prep (FMP)** | https://site.financialmodelingprep.com/developer/docs | Partial `.JK` coverage (stronger on liquid IDX stocks) | Multi-year EOD | Limited for `.JK` | Yes | Good for large-cap IDX | Dividends & Splits | Plan-based | USD 19–149+/mo | API Key | Commercial display requires higher tier | Low | Supplementary fundamentals only; insufficient alone for full IDX universe |
| **YFinance (Yahoo Finance unofficial)** | https://github.com/ranaroussi/yfinance | Partial-to-broad `.JK` (unofficial, no authoritative Stock Master or board/suspension status) | Multi-year EOD | Limited (5m/15m/30m/1h for 5d–60d) | Yes | Partial & inconsistent for small-cap IDX | Splits & Dividends (best-effort) | Unofficial IP throttling (429) | Free (unofficial) | None | **Not licensed for commercial redistribution or real-time display** | Very Low (already integrated) | **Retain for local development & MVP testing only**; label strictly as `END_OF_DAY` / `DELAYED` |

---

## 2. Recommended Architecture & Phased Plan

1. **Keep the Provider Abstraction (`MarketDataProvider`):**
   - StockTech's backend already isolates market data behind `backend/app/features/market/providers/market_data_provider.py`.
   - Every response carries `source`, `retrieved_at`, `freshness`, and `data_status` (`REALTIME`, `DELAYED`, `END_OF_DAY`, `HISTORICAL`, `CACHED`, `STALE`, `UNAVAILABLE`).
2. **Development & Testing (Current):**
   - Continue using `YFinanceProvider` with caching, bounded concurrency, and explicit `END_OF_DAY` / `DELAYED` labels. Never claim real-time or complete IDX coverage.
3. **Production Upgrade (Requires User Approval & Credentials):**
   - **Stock Master + Official Disclosures + Corporate Actions:** Subscribe to **TICMI / Official IDX Data** so StockTech maintains the complete active IDX universe (Main, Development, Acceleration boards, IPOs, suspensions, delistings) and official Keterbukaan Informasi BEI.
   - **OHLCV & Intraday Charts:** Pair TICMI/IDX authorized redistributor feed (or commercially licensed EODHD/Twelve Data if approved) with PostgreSQL historical price caching.
