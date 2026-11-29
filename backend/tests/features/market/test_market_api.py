from fastapi.testclient import TestClient

from app.features.market.dependencies import get_market_data_service
from app.features.market.services.market_data_service import MarketDataService
from app.main import app
from tests.features.market.test_market_service import FakeMarketProvider


def _override_service() -> MarketDataService:
    return MarketDataService(provider=FakeMarketProvider())


def test_market_endpoints_with_mock_provider() -> None:
    app.dependency_overrides[get_market_data_service] = _override_service
    client = TestClient(app)

    try:
        schema = client.get("/openapi.json")
        assert schema.status_code == 200
        paths = schema.json()["paths"]
        assert "/api/v1/ai/chat" in paths
        assert "/api/v1/ai/sentiment" in paths
        assert "/api/v1/ai/status" in paths
        assert "/api/v1/stocks/{symbol}/analysis" in paths
        assert "/api/v1/watchlist" in paths

        res_summary = client.get("/api/v1/market/summary")
        assert res_summary.status_code == 200
        body = res_summary.json()
        assert body["index_name"] == "IHSG"
        assert body["metadata"]["source"] == "fake_yfinance"
        assert res_summary.headers["X-Data-Source"] == "fake_yfinance"

        res_ai_status = client.get("/api/v1/ai/status")
        assert res_ai_status.status_code == 200
        assert "groq_configured" in res_ai_status.json()
        assert "api_key" not in res_ai_status.json()

        res_search = client.get("/api/v1/stocks/search?q=BBCA")
        assert res_search.status_code == 200
        assert res_search.json()["items"][0]["symbol"] == "BBCA"

        res_history = client.get("/api/v1/stocks/BBCA/history?period=3mo&interval=1d")
        assert res_history.status_code == 200
        assert len(res_history.json()["bars"]) == 2

        res_info = client.get("/api/v1/stocks/BBCA/info")
        assert res_info.status_code == 200
        assert res_info.json()["symbol"] == "BBCA"

        res_discovery = client.post(
            "/api/v1/ai/chat",
            json={"message": "Saham apa yang menarik untuk dianalisis?"},
        )
        assert res_discovery.status_code == 503
        assert "Data historis" in res_discovery.json()["detail"]
    finally:
        app.dependency_overrides.clear()
