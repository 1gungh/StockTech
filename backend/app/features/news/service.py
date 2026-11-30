from __future__ import annotations

import logging
from typing import Any

import httpx

from app.features.market.providers.market_data_provider import now_jakarta

logger = logging.getLogger(__name__)

GDELT_DOC_URL = "https://api.gdeltproject.org/api/v2/doc/doc"

INDONESIAN_DOMAINS = (
    "kontan.co.id",
    "bisnis.com",
    "cnbcindonesia.com",
    "investor.id",
    "katadata.co.id",
    "antaranews.com",
    "idxchannel.com",
    "detik.com",
    "kompas.com",
)

CATEGORY_QUERIES: dict[str, str] = {
    "terbaru": '("IHSG" OR "Bursa Efek Indonesia" OR "saham Indonesia" OR "emiten")',
    "pasar": '("IHSG" OR "Bursa Efek Indonesia" OR "pasar modal Indonesia")',
    "ekonomi": '("ekonomi Indonesia" OR "inflasi Indonesia" OR "PDB Indonesia")',
    "emiten": '("emiten" OR "laba bersih" OR "kinerja kuartal" AND Indonesia)',
    "keterbukaan_informasi": '("keterbukaan informasi" OR "pengumuman BEI" OR "fakta material")',
    "aksi_korporasi": '("dividen" OR "rights issue" OR "stock split" OR "RUPS" AND Indonesia)',
    "ojk_bei": '("OJK" OR "Otoritas Jasa Keuangan" OR "BEI" AND saham)',
    "bank_indonesia": '("Bank Indonesia" OR "BI Rate" OR "suku bunga acuan")',
    "ipo": '("IPO" OR "penawaran umum perdana" OR "pencatatan saham" AND BEI)',
}


def _classify_category(title: str, default_category: str) -> str:
    lower = title.lower()
    if any(k in lower for k in ("keterbukaan informasi", "fakta material", "suspensi", "uma")):
        return "Keterbukaan Informasi"
    if any(k in lower for k in ("dividen", "rups", "rights issue", "stock split", "akuisisi", "merger")):
        return "Aksi Korporasi"
    if any(k in lower for k in ("ipo", "penawaran umum", "melantai di bei")):
        return "IPO dan Pencatatan Saham"
    if any(k in lower for k in ("bi rate", "bank indonesia", "suku bunga")):
        return "Kebijakan Bank Indonesia"
    if any(k in lower for k in ("ojk", "otoritas jasa keuangan", "regulasi bei")):
        return "Kebijakan OJK dan BEI"
    if any(k in lower for k in ("ekonomi", "inflasi", "rupiah", "pdb")):
        return "Ekonomi Indonesia"
    if default_category == "emiten":
        return "Berita Emiten"
    return "Berita Pasar Indonesia"


class NewsService:
    """
    Fetches Indonesian financial news from GDELT Doc 2.0 API prioritizing
    Indonesian financial publishers, with deduplication and category tagging.
    Never fabricates articles or official IDX disclosure content.
    """

    async def get_news(
        self,
        symbol: str | None = None,
        category: str = "terbaru",
        limit: int = 10,
    ) -> list[dict[str, Any]]:
        cat_key = (category or "terbaru").strip().lower()
        if symbol:
            clean = symbol.strip().upper().replace(".JK", "")
            query = f'("{clean}" AND (saham OR IDX OR BEI OR emiten OR Indonesia))'
        else:
            query = CATEGORY_QUERIES.get(cat_key, CATEGORY_QUERIES["terbaru"])

        params = {
            "query": query,
            "mode": "ArtList",
            "maxrecords": str(min(limit * 3, 30)),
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
        retrieved_at = now_jakarta().isoformat()

        for art in articles:
            url = (art.get("url") or "").strip()
            title = (art.get("title") or "").strip()
            domain = (art.get("domain") or "Sumber Berita").strip()
            seendate = (art.get("seendate") or "").strip()
            language = (art.get("language") or "").strip()

            if not url or not title:
                continue
            title_key = title.lower()
            if url in seen_urls or title_key in seen_titles:
                continue

            seen_urls.add(url)
            seen_titles.add(title_key)

            is_id_publisher = any(d in domain.lower() for d in INDONESIAN_DOMAINS)
            results.append(
                {
                    "headline": title,
                    "publisher": domain,
                    "url": url,
                    "published_at": seendate,
                    "retrieved_at": retrieved_at,
                    "category": _classify_category(title, cat_key),
                    "language": language or ("Indonesian" if is_id_publisher else "Unknown"),
                    "is_indonesian_publisher": is_id_publisher,
                    "related_symbol": symbol.upper().replace(".JK", "") if symbol else "IHSG",
                    "source": "gdelt",
                }
            )

        # Prioritize Indonesian financial publishers first
        results.sort(key=lambda item: (not item["is_indonesian_publisher"], item["published_at"]), reverse=False)
        return results[:limit]

    async def get_disclosures(
        self,
        symbol: str | None = None,
        limit: int = 10,
    ) -> dict[str, Any]:
        """
        Official IDX Keterbukaan Informasi requires direct IDX/TICMI disclosure feed integration.
        Returns transparent UNAVAILABLE status when no official disclosure feed is configured
        instead of fabricating disclosure announcements.
        """
        return {
            "source": "idx_disclosure_feed",
            "data_status": "UNAVAILABLE",
            "retrieved_at": now_jakarta().isoformat(),
            "symbol": symbol.upper().replace(".JK", "") if symbol else None,
            "total": 0,
            "items": [],
            "note": (
                "Feed resmi Keterbukaan Informasi BEI/IDX belum terkonfigurasi di server. "
                "StockTech tidak menampilkan pengumuman simulasi/palsu. Lihat docs/USER_ACTION_REQUIRED.md "
                "untuk menghubungkan sumber Keterbukaan Informasi BEI resmi."
            ),
        }
