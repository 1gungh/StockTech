
from typing import Any

import httpx


class MarketProviderError(Exception):
    """Represents an error from the external market data provider."""

    def __init__(
            self,
            message: str,
            upstream_status: int = 502,
    ) -> None:
        self.message = message
        self.upstream_status = upstream_status

        super().__init__(message)


class IdxMarketDataSource:
    """Handles HTTP communication with the IDX market data provider."""

    def __init__(
            self,
            *,
            api_key: str,
            base_url: str,
            timeout_seconds: float = 20.0,
    ) -> None:
        self._api_key = api_key
        self._base_url = base_url.rstrip("/")
        self._timeout = timeout_seconds

    async def list_instruments(self) -> dict[str, Any]:
        return await self._get(
            "/idx/v2/instruments"
        )

    async def _get(
            self,
            path: str,
    ) -> dict[str, Any]:
        headers = {
            "x-api-co-id": self._api_key,
            "Accept": "application/json",
        }

        try:
            async with httpx.AsyncClient(
                    timeout=self._timeout,
            ) as client:
                response = await client.get(
                    f"{self._base_url}{path}",
                    headers=headers,
                )

        except httpx.TimeoutException as error:
            raise MarketProviderError(
                "Market data provider timed out.",
                upstream_status=504,
            ) from error

        except httpx.RequestError as error:
            raise MarketProviderError(
                "Unable to connect to market data provider.",
                upstream_status=503,
            ) from error

        if not response.is_success:
            if response.status_code == 401:
                message = "Market provider API key is invalid."
            elif response.status_code == 403:
                message = "Market provider access is forbidden."
            elif response.status_code == 429:
                message = "Market provider rate limit exceeded."
            else:
                message = "Market provider request failed."

            raise MarketProviderError(
                message,
                upstream_status=response.status_code,
            )

        try:
            payload = response.json()
        except ValueError as error:
            raise MarketProviderError(
                "Market data provider returned invalid JSON.",
            ) from error

        if not isinstance(payload, dict):
            raise MarketProviderError(
                "Unexpected market provider response format.",
            )

        if payload.get("is_success") is False:
            raise MarketProviderError(
                str(
                    payload.get("message")
                    or "Market provider returned an unsuccessful response."
                ),
            )

        return payload
