# StockTech — Configuration & Free-Tier Stack Status (`docs/USER_ACTION_REQUIRED.md`)

**Updated:** 2026-11-30  
**Stack Policy:** 100% Free / Open-Source Stack (no paid API subscriptions enabled).

---

## 1. Active Free Stack

| Component | Provider | Cost | Status | Notes |
|---|---|---|---|---|
| **AI Explanation LLM** | Groq Cloud (`llama-3.3-70b-versatile`) | Free tier | **CONFIGURED** in `backend/.env` | Never committed to Git (`.env` is gitignored). Explains Python quantitative outputs only. |
| **Market Data & OHLCV** | YFinance (`*.JK`, `^JKSE`) | Free | **ACTIVE** | Unofficial source; labeled transparently as `END_OF_DAY` / `DELAYED` (never real-time). Supports searching any IDX `.JK` ticker. |
| **Indonesian Financial News** | GDELT Doc 2.0 API | Free (no key) | **ACTIVE** | Prioritizes Indonesian financial domains (`kontan.co.id`, `bisnis.com`, `cnbcindonesia.com`, `investor.id`, `katadata.co.id`, `antaranews.com`). |
| **Candlestick & Strategy Charts** | Flutter CustomPainter + `fl_chart` | Free (OSS) | **ACTIVE** | Zero commercial chart licenses required. |
| **Database** | PostgreSQL 16 (Docker Compose) | Free (OSS) | **CONFIGURATION REQUIRED** | Run `alembic upgrade head` when PostgreSQL is running. |
| **Google OAuth** | Google Cloud OAuth 2.0 | Free | **CONFIGURED** in `backend/.env` | `GOOGLE_WEB_CLIENT_ID` present. |

---

## 2. Known Limitations of the 100% Free Stack

1. **Full IDX Stock Master (~900+ listings):** Without a paid TICMI / IDX official license, the local curated universe holds 30 major liquid IDX stocks while `GET /api/v1/stocks/search` falls back to live Yahoo Finance lookup for any `.JK` ticker.
2. **Official Issuer Disclosures (Keterbukaan Informasi BEI):** `GET /api/v1/disclosures` returns an honest `UNAVAILABLE` status rather than scraping restricted endpoints or fabricating disclosures.
3. **Real-Time Quotes:** YFinance provides EOD / delayed data; the UI explicitly displays `EOD` / `Tertunda` badges.

---

## 3. Remaining Local Setup Step

Ensure PostgreSQL is running (`docker compose up -d` inside `backend/`), then apply the database migrations:
```powershell
cd backend
.\.venv\Scripts\alembic.exe upgrade head
```
Then launch both backend & Flutter app using:
```powershell
.\scripts\START_STOCKTECH.ps1
```
