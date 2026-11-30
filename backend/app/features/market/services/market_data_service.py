import asyncio
import json
from dataclasses import dataclass
from pathlib import Path
from time import monotonic
from typing import Any

from app.features.market.providers.market_data_provider import (
    MarketDataProvider,
    MarketProviderError,
    display_ticker,
    normalize_idx_symbol,
    now_jakarta,
)
from app.features.market.schemas.market_data import (
    DataMetadata,
    MarketInstrumentsResponse,
    MarketMoversResponse,
    MarketSummaryResponse,
    OHLCVBar,
    StockHistoryResponse,
    StockInfoResponse,
    StockInstrument,
    StockSearchResponse,
)

# Curated IDX Universe (LQ45 & Major Liquid IDX Equities)
IDX_UNIVERSE: list[dict[str, Any]] = [
    {"ticker": "BBCA", "name": "Bank Central Asia Tbk", "sector": "Keuangan", "subsector": "Perbankan", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "BBRI", "name": "Bank Rakyat Indonesia (Persero) Tbk", "sector": "Keuangan", "subsector": "Perbankan", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "BMRI", "name": "Bank Mandiri (Persero) Tbk", "sector": "Keuangan", "subsector": "Perbankan", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "BBNI", "name": "Bank Negara Indonesia (Persero) Tbk", "sector": "Keuangan", "subsector": "Perbankan", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "BRIS", "name": "Bank Syariah Indonesia Tbk", "sector": "Keuangan", "subsector": "Perbankan Syariah", "indexes": ["LQ45"]},
    {"ticker": "TLKM", "name": "Telkom Indonesia (Persero) Tbk", "sector": "Infrastruktur", "subsector": "Telekomunikasi", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "ASII", "name": "Astra International Tbk", "sector": "Perindustrian", "subsector": "Otomotif & Konglomerasi", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "GOTO", "name": "GoTo Gojek Tokopedia Tbk", "sector": "Teknologi", "subsector": "E-Commerce & Platform", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "ANTM", "name": "Aneka Tambang Tbk", "sector": "Barang Baku", "subsector": "Pertambangan Logam", "indexes": ["LQ45"]},
    {"ticker": "MDKA", "name": "Merdeka Copper Gold Tbk", "sector": "Barang Baku", "subsector": "Pertambangan Logam", "indexes": ["LQ45"]},
    {"ticker": "BRPT", "name": "Barito Pacific Tbk", "sector": "Barang Baku", "subsector": "Petrokimia", "indexes": ["LQ45"]},
    {"ticker": "ADRO", "name": "Alamtri Resources Indonesia Tbk", "sector": "Energi", "subsector": "Batu Bara", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "PTBA", "name": "Bukit Asam Tbk", "sector": "Energi", "subsector": "Batu Bara", "indexes": ["LQ45"]},
    {"ticker": "ITMG", "name": "Indo Tambangraya Megah Tbk", "sector": "Energi", "subsector": "Batu Bara", "indexes": ["LQ45"]},
    {"ticker": "UNVR", "name": "Unilever Indonesia Tbk", "sector": "Barang Konsumen Primer", "subsector": "Produk Rumah Tangga", "indexes": ["LQ45"]},
    {"ticker": "ICBP", "name": "Indofood CBP Sukses Makmur Tbk", "sector": "Barang Konsumen Primer", "subsector": "Makanan & Minuman", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "INDF", "name": "Indofood Sukses Makmur Tbk", "sector": "Barang Konsumen Primer", "subsector": "Makanan & Minuman", "indexes": ["LQ45"]},
    {"ticker": "AMRT", "name": "Sumber Alfaria Trijaya Tbk", "sector": "Barang Konsumen Primer", "subsector": "Ritel", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "KLBF", "name": "Kalbe Farma Tbk", "sector": "Kesehatan", "subsector": "Farmasi", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "CPIN", "name": "Charoen Pokphand Indonesia Tbk", "sector": "Barang Konsumen Primer", "subsector": "Peternakan", "indexes": ["LQ45"]},
    {"ticker": "SMGR", "name": "Semen Indonesia (Persero) Tbk", "sector": "Barang Baku", "subsector": "Semen", "indexes": ["LQ45"]},
    {"ticker": "UNTR", "name": "United Tractors Tbk", "sector": "Energi", "subsector": "Alat Berat & Tambang", "indexes": ["IDX30", "LQ45"]},
    {"ticker": "PGAS", "name": "Perusahaan Gas Negara Tbk", "sector": "Energi", "subsector": "Distribusi Gas", "indexes": ["LQ45"]},
    {"ticker": "INCO", "name": "Vale Indonesia Tbk", "sector": "Barang Baku", "subsector": "Nikel", "indexes": ["LQ45"]},
    {"ticker": "ISAT", "name": "Indosat Tbk", "sector": "Infrastruktur", "subsector": "Telekomunikasi", "indexes": ["LQ45"]},
    {"ticker": "EXCL", "name": "XL Axiata Tbk", "sector": "Infrastruktur", "subsector": "Telekomunikasi", "indexes": ["LQ45"]},
    {"ticker": "MEDC", "name": "Medco Energi Internasional Tbk", "sector": "Energi", "subsector": "Minyak & Gas", "indexes": ["LQ45"]},
    {"ticker": "TPIA", "name": "Chandra Asri Pacific Tbk", "sector": "Barang Baku", "subsector": "Petrokimia", "indexes": ["LQ45"]},
    {"ticker": "AKRA", "name": "AKR Corporindo Tbk", "sector": "Energi", "subsector": "Distribusi Energi", "indexes": ["LQ45"]},
    {"ticker": "MAPI", "name": "Mitra Adiperkasa Tbk", "sector": "Barang Konsumen Non-Primer", "subsector": "Ritel", "indexes": ["LQ45"]},
]

UNIVERSE_BY_TICKER: dict[str, dict[str, Any]] = {
    item["ticker"]: item for item in IDX_UNIVERSE
}


def _load_idx_stock_master() -> tuple[list[dict[str, Any]], str]:
    master_path = Path(__file__).resolve().parents[1] / "data" / "idx_stock_master.json"
    if master_path.exists():
        try:
            payload = json.loads(master_path.read_text(encoding="utf-8"))
            stocks = payload.get("stocks")
            if isinstance(stocks, list) and stocks:
                return stocks, str(payload.get("source") or "idx_stock_master.json")
        except Exception:
            pass
    return list(IDX_UNIVERSE), "curated_lq45_fallback"


IDX_STOCK_MASTER, IDX_STOCK_MASTER_SOURCE = _load_idx_stock_master()

MASTER_BY_TICKER: dict[str, dict[str, Any]] = {
    item["ticker"]: item for item in IDX_STOCK_MASTER
}

IDX_SECTORS: list[str] = sorted(
    {str(item.get("sector")) for item in IDX_STOCK_MASTER if item.get("sector") and item.get("sector") != "Lainnya"}
)

IDX_BOARDS: list[str] = [
    b for b in ("Utama", "Pengembangan", "Akselerasi", "Ekonomi Baru", "Pemantauan Khusus")
    if any(item.get("board") == b for item in IDX_STOCK_MASTER)
]


@dataclass
class _CacheEntry:
    value: Any
    expires_at: float
    retrieved_at: str


class MarketDataService:
    """Orchestrates market data retrieval, caching, stale fallback, and normalization."""

    def __init__(
        self,
        *,
        provider: MarketDataProvider,
        quote_ttl_seconds: int = 900,
        history_ttl_seconds: int = 3600,
        max_concurrency: int = 4,
    ) -> None:
        self._provider = provider
        self._quote_ttl = quote_ttl_seconds
        self._history_ttl = history_ttl_seconds
        self._cache: dict[str, _CacheEntry] = {}
        self._locks: dict[str, asyncio.Lock] = {}
        self._semaphore = asyncio.Semaphore(max_concurrency)

    def _get_lock(self, key: str) -> asyncio.Lock:
        if key not in self._locks:
            self._locks[key] = asyncio.Lock()
        return self._locks[key]

    async def _get_or_fetch(
        self,
        cache_key: str,
        ttl_seconds: int,
        fetcher: Any,
    ) -> tuple[Any, bool, bool, str]:
        """Returns (value, cached, is_stale, retrieved_at)."""
        now = monotonic()
        entry = self._cache.get(cache_key)
        if entry is not None and now < entry.expires_at:
            return entry.value, True, False, entry.retrieved_at

        lock = self._get_lock(cache_key)
        async with lock:
            now = monotonic()
            entry = self._cache.get(cache_key)
            if entry is not None and now < entry.expires_at:
                return entry.value, True, False, entry.retrieved_at

            try:
                async with self._semaphore:
                    value = await asyncio.to_thread(fetcher)
                retrieved_at = now_jakarta().isoformat()
                self._cache[cache_key] = _CacheEntry(
                    value=value,
                    expires_at=monotonic() + ttl_seconds,
                    retrieved_at=retrieved_at,
                )
                return value, False, False, retrieved_at
            except Exception as exc:
                # Fallback to stale cache if available
                if entry is not None:
                    return entry.value, True, True, entry.retrieved_at
                if isinstance(exc, MarketProviderError):
                    raise
                raise MarketProviderError(
                    "Market data provider request failed.",
                    upstream_status=502,
                ) from exc

    def _idx_market_status(self) -> str:
        dt = now_jakarta()
        if dt.weekday() >= 5:
            return "TUTUP (Akhir Pekan)"
        minutes = dt.hour * 60 + dt.minute
        if 9 * 60 <= minutes < 12 * 60 or 13 * 60 + 30 <= minutes < 16 * 60:
            return "BUKA (Data Delayed/EOD)"
        return "TUTUP (Data Penutupan Terakhir)"

    async def get_instruments(self) -> MarketInstrumentsResponse:
        yf_symbols = [normalize_idx_symbol(item["ticker"]) for item in IDX_UNIVERSE]
        quotes, cached, is_stale, retrieved_at = await self._get_or_fetch(
            "batch_universe_quotes",
            self._quote_ttl,
            lambda: self._provider.get_batch_quotes(yf_symbols),
        )

        instruments: list[StockInstrument] = []
        for meta in IDX_UNIVERSE:
            ticker = meta["ticker"]
            yf_sym = normalize_idx_symbol(ticker)
            q = quotes.get(yf_sym, {})
            instruments.append(
                StockInstrument(
                    symbol=ticker,
                    yf_symbol=yf_sym,
                    name=meta["name"],
                    sector=meta["sector"],
                    subsector=meta["subsector"],
                    indexes=meta["indexes"],
                    last=q.get("last"),
                    previous_close=q.get("previous_close"),
                    change=q.get("change"),
                    change_pct=q.get("change_pct"),
                    open=q.get("open"),
                    high=q.get("high"),
                    low=q.get("low"),
                    volume=q.get("volume"),
                    sparkline=q.get("sparkline", []),
                    last_bar_timestamp=q.get("last_bar_timestamp"),
                )
            )

        freshness = "stale" if is_stale else ("cached" if cached else "fresh")
        return MarketInstrumentsResponse(
            metadata=DataMetadata(
                symbol="IDX_UNIVERSE",
                yf_symbol="*.JK",
                source=self._provider.source_name,
                retrieved_at=retrieved_at,
                period="5d",
                interval="1d",
                freshness=freshness,
                cached=cached,
                note="Data EOD/delayed dari Yahoo Finance untuk saham pilihan BEI.",
            ),
            total=len(instruments),
            page=1,
            limit=len(instruments),
            has_more=False,
            sectors=IDX_SECTORS,
            boards=IDX_BOARDS,
            data=instruments,
        )

    async def get_stock_universe(
        self,
        *,
        page: int = 1,
        limit: int = 30,
        sector: str | None = None,
        board: str | None = None,
        q: str | None = None,
        with_quotes: bool = True,
    ) -> MarketInstrumentsResponse:
        """Return paginated, filterable stocks from the full 951+ IDX Stock Master."""
        filtered = IDX_STOCK_MASTER
        if sector and sector.strip().lower() not in ("", "semua", "all"):
            sec_lower = sector.strip().lower()
            filtered = [s for s in filtered if (s.get("sector") or "").lower() == sec_lower]
        if board and board.strip().lower() not in ("", "semua", "all"):
            brd_lower = board.strip().lower()
            filtered = [s for s in filtered if (s.get("board") or "").lower() == brd_lower]
        if q and q.strip():
            ql = q.strip().lower()
            exact = [s for s in filtered if s["ticker"].lower() == ql]
            prefix = [s for s in filtered if s["ticker"].lower().startswith(ql) and s["ticker"].lower() != ql]
            rest = [
                s for s in filtered
                if s not in exact and s not in prefix and (
                    ql in s["ticker"].lower()
                    or ql in (s.get("name") or "").lower()
                    or ql in (s.get("sector") or "").lower()
                )
            ]
            filtered = exact + prefix + rest

        total = len(filtered)
        start = max(0, (page - 1) * limit)
        page_items = filtered[start : start + limit]
        has_more = (start + len(page_items)) < total

        quotes: dict[str, dict[str, Any]] = {}
        cached = False
        is_stale = False
        retrieved_at = now_jakarta().isoformat()

        if with_quotes and page_items:
            yf_symbols = [normalize_idx_symbol(item["ticker"]) for item in page_items]
            cache_key = f"universe_quotes:{','.join(yf_symbols)}"
            try:
                quotes, cached, is_stale, retrieved_at = await self._get_or_fetch(
                    cache_key,
                    self._quote_ttl,
                    lambda: self._provider.get_batch_quotes(yf_symbols),
                )
            except MarketProviderError:
                quotes = {}

        instruments: list[StockInstrument] = []
        for meta in page_items:
            ticker = meta["ticker"]
            yf_sym = normalize_idx_symbol(ticker)
            curated = UNIVERSE_BY_TICKER.get(ticker, {})
            quote = quotes.get(yf_sym, {})
            instruments.append(
                StockInstrument(
                    symbol=ticker,
                    yf_symbol=yf_sym,
                    name=meta.get("name") or curated.get("name") or ticker,
                    sector=meta.get("sector") or curated.get("sector"),
                    subsector=curated.get("subsector"),
                    board=meta.get("board"),
                    listing_date=meta.get("listing_date"),
                    listing_status=meta.get("listing_status", "ACTIVE"),
                    data_available=True,
                    indexes=meta.get("indexes") or curated.get("indexes") or [],
                    last=quote.get("last"),
                    previous_close=quote.get("previous_close"),
                    change=quote.get("change"),
                    change_pct=quote.get("change_pct"),
                    open=quote.get("open"),
                    high=quote.get("high"),
                    low=quote.get("low"),
                    volume=quote.get("volume"),
                    sparkline=quote.get("sparkline", []),
                    last_bar_timestamp=quote.get("last_bar_timestamp"),
                )
            )

        freshness = "stale" if is_stale else ("cached" if cached else "fresh")
        return MarketInstrumentsResponse(
            metadata=DataMetadata(
                symbol="IDX_STOCK_MASTER",
                yf_symbol="*.JK",
                source=f"{IDX_STOCK_MASTER_SOURCE} + {self._provider.source_name}",
                retrieved_at=retrieved_at,
                period="5d",
                interval="1d",
                freshness=freshness,
                cached=cached,
                note=f"Daftar {len(IDX_STOCK_MASTER)} emiten BEI gratis ({IDX_STOCK_MASTER_SOURCE}); harga EOD/delayed dari Yahoo Finance.",
            ),
            total=total,
            page=page,
            limit=limit,
            has_more=has_more,
            sectors=IDX_SECTORS,
            boards=IDX_BOARDS,
            data=instruments,
        )

    async def get_market_summary(self) -> MarketSummaryResponse:
        bars, cached, is_stale, retrieved_at = await self._get_or_fetch(
            "history:^JKSE:1mo:1d",
            self._quote_ttl,
            lambda: self._provider.get_history("^JKSE", period="1mo", interval="1d"),
        )
        latest = bars[-1]
        prev_close = bars[-2]["close"] if len(bars) >= 2 else latest["open"]
        change = latest["close"] - prev_close
        change_pct = (change / prev_close * 100.0) if prev_close > 0 else 0.0
        freshness = "stale" if is_stale else ("cached" if cached else "fresh")

        return MarketSummaryResponse(
            metadata=DataMetadata(
                symbol="IHSG",
                yf_symbol="^JKSE",
                source=self._provider.source_name,
                retrieved_at=retrieved_at,
                period="1mo",
                interval="1d",
                freshness=freshness,
                cached=cached,
                note="Data historis ^JKSE melalui Yahoo Finance (tidak dijamin real-time).",
            ),
            last=latest["close"],
            previous_close=round(prev_close, 2),
            change=round(change, 2),
            change_pct=round(change_pct, 2),
            high=latest["high"],
            low=latest["low"],
            volume=latest["volume"],
            market_status=self._idx_market_status(),
            foreign_net_flow_available=False,
            breadth_available=False,
            chart_points=[OHLCVBar(**b) for b in bars],
        )

    async def get_movers(
        self,
        category: str = "gainers",
        limit: int = 10,
    ) -> MarketMoversResponse:
        if category not in ("gainers", "losers", "volume"):
            raise MarketProviderError(
                "Invalid mover category. Use gainers, losers, or volume.",
                upstream_status=400,
            )

        # Scan broader Papan Utama IDX universe (top 120 liquid/main-board equities)
        # so Top Gainers / Top Losers reflect true market movers beyond just 30 LQ45 stocks.
        utama_pool = [s for s in IDX_STOCK_MASTER if s.get("board") == "Utama"][:120]
        if not utama_pool:
            instruments_resp = await self.get_instruments()
            pool_items = instruments_resp.data
            meta_resp = instruments_resp.metadata
        else:
            yf_symbols = [normalize_idx_symbol(item["ticker"]) for item in utama_pool]
            quotes, cached, is_stale, retrieved_at = await self._get_or_fetch(
                "movers_utama_120_quotes",
                self._quote_ttl,
                lambda: self._provider.get_batch_quotes(yf_symbols),
            )
            pool_items = []
            for meta in utama_pool:
                ticker = meta["ticker"]
                yf_sym = normalize_idx_symbol(ticker)
                curated = UNIVERSE_BY_TICKER.get(ticker, {})
                q = quotes.get(yf_sym, {})
                pool_items.append(
                    StockInstrument(
                        symbol=ticker,
                        yf_symbol=yf_sym,
                        name=meta.get("name") or curated.get("name") or ticker,
                        sector=meta.get("sector") or curated.get("sector"),
                        subsector=curated.get("subsector"),
                        board=meta.get("board"),
                        indexes=meta.get("indexes") or curated.get("indexes") or [],
                        last=q.get("last"),
                        previous_close=q.get("previous_close"),
                        change=q.get("change"),
                        change_pct=q.get("change_pct"),
                        open=q.get("open"),
                        high=q.get("high"),
                        low=q.get("low"),
                        volume=q.get("volume"),
                        sparkline=q.get("sparkline", []),
                        last_bar_timestamp=q.get("last_bar_timestamp"),
                    )
                )
            freshness = "stale" if is_stale else ("cached" if cached else "fresh")
            meta_resp = DataMetadata(
                symbol="IDX_UTAMA_MOVERS",
                yf_symbol="*.JK",
                source=f"{IDX_STOCK_MASTER_SOURCE} + {self._provider.source_name}",
                retrieved_at=retrieved_at,
                period="5d",
                interval="1d",
                freshness=freshness,
                cached=cached,
                note=f"Top Movers dari {len(utama_pool)} saham Papan Utama BEI (data EOD/delayed Yahoo Finance).",
            )

        valid = [s for s in pool_items if s.last is not None and s.change_pct is not None]

        if category == "gainers":
            positives = [s for s in valid if (s.change_pct or 0.0) > 0]
            sorted_items = sorted(positives or valid, key=lambda x: x.change_pct or 0.0, reverse=True)
        elif category == "losers":
            negatives = [s for s in valid if (s.change_pct or 0.0) < 0]
            sorted_items = sorted(negatives or valid, key=lambda x: x.change_pct or 0.0)
        else:
            sorted_items = sorted(valid, key=lambda x: x.volume or 0, reverse=True)

        return MarketMoversResponse(
            metadata=meta_resp,
            category=category,  # type: ignore[arg-type]
            items=sorted_items[:limit],
        )

    async def get_stock_history(
        self,
        symbol: str,
        period: str = "3mo",
        interval: str = "1d",
    ) -> StockHistoryResponse:
        yf_sym = normalize_idx_symbol(symbol)
        cache_key = f"history:{yf_sym}:{period}:{interval}"
        bars, cached, is_stale, retrieved_at = await self._get_or_fetch(
            cache_key,
            self._history_ttl,
            lambda: self._provider.get_history(yf_sym, period=period, interval=interval),
        )
        freshness = "stale" if is_stale else ("cached" if cached else "fresh")

        return StockHistoryResponse(
            metadata=DataMetadata(
                symbol=display_ticker(yf_sym),
                yf_symbol=yf_sym,
                source=self._provider.source_name,
                retrieved_at=retrieved_at,
                period=period,
                interval=interval,
                freshness=freshness,
                cached=cached,
            ),
            bars=[OHLCVBar(**b) for b in bars],
        )

    async def get_stock_info(self, symbol: str) -> StockInfoResponse:
        yf_sym = normalize_idx_symbol(symbol)
        ticker = display_ticker(yf_sym)
        cache_key = f"info:{yf_sym}"
        info, cached, is_stale, retrieved_at = await self._get_or_fetch(
            cache_key,
            self._quote_ttl,
            lambda: self._provider.get_stock_info(yf_sym),
        )
        universe_meta = MASTER_BY_TICKER.get(ticker) or UNIVERSE_BY_TICKER.get(ticker) or {}
        curated_meta = UNIVERSE_BY_TICKER.get(ticker, {})
        freshness = "stale" if is_stale else ("cached" if cached else "fresh")

        return StockInfoResponse(
            metadata=DataMetadata(
                symbol=ticker,
                yf_symbol=yf_sym,
                source=self._provider.source_name,
                retrieved_at=retrieved_at,
                period="5d",
                interval="1d",
                freshness=freshness,
                cached=cached,
            ),
            symbol=ticker,
            yf_symbol=yf_sym,
            name=universe_meta.get("name") or info.get("name") or ticker,
            sector=universe_meta.get("sector") or info.get("sector"),
            subsector=curated_meta.get("subsector") or info.get("subsector"),
            currency=info.get("currency", "IDR"),
            indexes=universe_meta.get("indexes", []),
            last=info.get("last"),
            previous_close=info.get("previous_close"),
            change=info.get("change"),
            change_pct=info.get("change_pct"),
            open=info.get("open"),
            high=info.get("high"),
            low=info.get("low"),
            volume=info.get("volume"),
            market_cap=info.get("market_cap"),
            shares_outstanding=info.get("shares_outstanding"),
            pe_ratio=info.get("pe_ratio"),
            pb_ratio=info.get("pb_ratio"),
            roe=info.get("roe"),
            dividend_yield=info.get("dividend_yield"),
            week_52_high=info.get("week_52_high"),
            week_52_low=info.get("week_52_low"),
            last_bar_timestamp=info.get("last_bar_timestamp"),
        )

    async def search_stocks(self, query: str) -> StockSearchResponse:
        q = query.strip().lower()
        if not q:
            univ = await self.get_stock_universe(page=1, limit=30, with_quotes=True)
            return StockSearchResponse(
                query=query,
                total=univ.total,
                items=univ.data,
                metadata=univ.metadata,
            )

        # 1. Instant local search across all 951+ IDX Stock Master entries
        exact = [s for s in IDX_STOCK_MASTER if s["ticker"].lower() == q]
        prefix = [s for s in IDX_STOCK_MASTER if s["ticker"].lower().startswith(q) and s["ticker"].lower() != q]
        contains = [
            s for s in IDX_STOCK_MASTER
            if s not in exact and s not in prefix and (
                q in s["ticker"].lower()
                or q in (s.get("name") or "").lower()
                or q in (s.get("sector") or "").lower()
            )
        ]
        local_matches = (exact + prefix + contains)[:20]

        search_results: list[dict[str, Any]] = []
        search_cached = False
        search_stale = False

        if local_matches:
            for s in local_matches:
                curated = UNIVERSE_BY_TICKER.get(s["ticker"], {})
                search_results.append(
                    {
                        "symbol": s["ticker"],
                        "yf_symbol": normalize_idx_symbol(s["ticker"]),
                        "name": s.get("name") or s["ticker"],
                        "sector": s.get("sector") or curated.get("sector"),
                        "subsector": curated.get("subsector"),
                        "board": s.get("board"),
                        "listing_status": s.get("listing_status", "ACTIVE"),
                        "indexes": s.get("indexes") or curated.get("indexes") or [],
                    }
                )
        else:
            # 2. Fallback to Yahoo Finance directory search for newly listed / unlisted symbols
            cache_key = f"search:{q}"
            try:
                search_results, search_cached, search_stale, _ = await self._get_or_fetch(
                    cache_key,
                    self._quote_ttl,
                    lambda: self._provider.search_stocks(query.strip(), limit=20),
                )
            except MarketProviderError:
                search_results = []

        quotes: dict[str, dict[str, Any]] = {}
        quote_cached = False
        quote_stale = False
        quote_note = None
        if search_results:
            try:
                quotes, quote_cached, quote_stale, _ = await self._get_or_fetch(
                    f"search_quotes:{q}",
                    self._quote_ttl,
                    lambda: self._provider.get_batch_quotes(
                        [item["yf_symbol"] for item in search_results]
                    ),
                )
            except MarketProviderError:
                quote_note = "Harga terbaru tidak tersedia; hasil pencarian tetap ditampilkan."

        items: list[StockInstrument] = []
        for result in search_results:
            yf_symbol = result["yf_symbol"]
            quote = quotes.get(yf_symbol, {})
            items.append(
                StockInstrument(
                    symbol=result["symbol"],
                    yf_symbol=yf_symbol,
                    name=result["name"],
                    sector=result.get("sector"),
                    subsector=result.get("subsector"),
                    board=result.get("board"),
                    listing_status=result.get("listing_status", "ACTIVE"),
                    data_available=True,
                    indexes=result.get("indexes") or [],
                    last=quote.get("last"),
                    previous_close=quote.get("previous_close"),
                    change=quote.get("change"),
                    change_pct=quote.get("change_pct"),
                    open=quote.get("open"),
                    high=quote.get("high"),
                    low=quote.get("low"),
                    volume=quote.get("volume"),
                    sparkline=quote.get("sparkline", []),
                    last_bar_timestamp=quote.get("last_bar_timestamp"),
                )
            )

        return StockSearchResponse(
            query=query,
            total=len(items),
            items=items,
            metadata=DataMetadata(
                symbol="IDX_SEARCH",
                yf_symbol="*.JK",
                source=f"{IDX_STOCK_MASTER_SOURCE} + {self._provider.source_name}",
                retrieved_at=now_jakarta().isoformat(),
                period="5d",
                interval="1d",
                freshness=(
                    "stale"
                    if search_stale or quote_stale
                    else ("cached" if search_cached or quote_cached else "fresh")
                ),
                cached=search_cached or quote_cached,
                note=quote_note or f"Pencarian mencakup {len(IDX_STOCK_MASTER)} emiten BEI + Yahoo Finance.",
            ),
        )
