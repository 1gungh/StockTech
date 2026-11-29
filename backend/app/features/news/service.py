import logging
from typing import Any

import httpx

logger = logging.getLogger(__name__)

GDELT_DOC_URL = "https://api.gdeltproject.org/api/v2/doc/doc"


class NewsService:
    """Fetches Indonesian stock market news from GDELT Doc 2.0 API with deduplication."""

    async def get_news(self, symbol: str | None = None, limit: int = 10) -> list[dict[str, Any]]:
        if symbol:
            clean = symbol.strip().upper().replace(".JK", "")
            query = f'("{clean}" AND (saham OR IDX OR BEI OR Indonesia))'
        else:
            query = '("IHSG" OR "Bursa Efek Indonesia" OR "saham Indonesia")'

        params = {
            "query": query,
            "mode": "ArtList",
            "maxrecords": str(min(limit * 2, 25)),
            "format": "json",
            "sort": "DateDesc",
        }

        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                resp = await client.get(GDELT_DOC_URL, params=params)
            if not resp.is_success:
                return []
            payload = resp.json()
        except Exception as exc:
            logger.warning("GDELT news fetch failed: %s", exc)
            return []

        articles = payload.get("articles") if isinstance(payload, dict) else None
        if not isinstance(articles, list):
            return []

        seen_urls: set[str] = set()
        seen_titles: set[str] = set()
        results: list[dict[str, Any]] = []

        for art in articles:
            url = (art.get("url") or "").strip()
            title = (art.get("title") or "").strip()
            domain = (art.get("domain") or "Sumber Berita").strip()
            seendate = (art.get("seendate") or "").strip()

            if not url or not title:
                continue
            title_key = title.lower()
            if url in seen_urls or title_key in seen_titles:
                continue

            seen_urls.add(url)
            seen_titles.add(title_key)

            results.append(
                {
                    "headline": title,
                    "publisher": domain,
                    "url": url,
                    "published_at": seendate,
                    "related_symbol": symbol.upper().replace(".JK", "") if symbol else "IHSG",
                    "source": "gdelt",
                }
            )
            if len(results) >= limit:
                break

        return results
