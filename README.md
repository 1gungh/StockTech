# StockTech

StockTech is an Indonesian stock analysis app built with Flutter and FastAPI.
YFinance is used through the backend for supported Yahoo Finance IDX (`.JK`)
symbols and IHSG (`^JKSE`). It is unofficial historical/delayed data, not a
real-time or guaranteed-complete IDX feed. Groq explanations are optional and
configured on the backend only.

## Local development

1. Configure `backend/.env` from `backend/.env.example`. Set PostgreSQL/JWT
   values and optionally `GROQ_API_KEY`.
2. Start PostgreSQL and apply migrations from the `backend` directory:

   ```powershell
   docker compose up -d postgres
   python -m alembic upgrade head
   ```

3. Start the API:

   ```powershell
   python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
   ```

4. Run Flutter on an emulator:

   ```powershell
   flutter run
   ```

   On a physical phone, configure `API_BASE_URL` to use the computer's LAN IP,
   for example:

   ```powershell
   flutter run --dart-define="API_BASE_URL=http://192.168.1.10:8000/api/v1"
   ```

   Replace the example address with the computer's actual IPv4 address.

For detailed Groq setup and market-data limitations, see
[docs/AI_SETUP.md](docs/AI_SETUP.md). API routes are documented in
[docs/API_CONTRACT.md](docs/API_CONTRACT.md).
