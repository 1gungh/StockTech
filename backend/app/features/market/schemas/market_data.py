from typing import Literal

from pydantic import BaseModel, Field


class DataMetadata(BaseModel):
    symbol: str
    yf_symbol: str
    source: str
    retrieved_at: str
    period: str | None = None
    interval: str | None = None
    freshness: Literal["fresh", "cached", "stale"]
    cached: bool
    note: str | None = None


class OHLCVBar(BaseModel):
    timestamp: str
    open: float
    high: float
    low: float
    close: float
    volume: int


class StockInstrument(BaseModel):
    symbol: str
    yf_symbol: str
    name: str
    sector: str | None = None
    subsector: str | None = None
    board: str | None = None
    listing_date: str | None = None
    listing_status: str | None = "ACTIVE"
    data_available: bool = True
    indexes: list[str] = Field(default_factory=list)
    last: float | None = None
    previous_close: float | None = None
    change: float | None = None
    change_pct: float | None = None
    open: float | None = None
    high: float | None = None
    low: float | None = None
    volume: int | None = None
    sparkline: list[float] = Field(default_factory=list)
    last_bar_timestamp: str | None = None


class MarketInstrumentsResponse(BaseModel):
    metadata: DataMetadata
    total: int
    page: int = 1
    limit: int = 50
    has_more: bool = False
    sectors: list[str] = Field(default_factory=list)
    boards: list[str] = Field(default_factory=list)
    data: list[StockInstrument]


class StockHistoryResponse(BaseModel):
    metadata: DataMetadata
    bars: list[OHLCVBar]


class StockInfoResponse(BaseModel):
    metadata: DataMetadata
    symbol: str
    yf_symbol: str
    name: str
    sector: str | None = None
    subsector: str | None = None
    currency: str = "IDR"
    indexes: list[str] = Field(default_factory=list)
    last: float | None = None
    previous_close: float | None = None
    change: float | None = None
    change_pct: float | None = None
    open: float | None = None
    high: float | None = None
    low: float | None = None
    volume: int | None = None
    market_cap: float | None = None
    shares_outstanding: int | None = None
    pe_ratio: float | None = None
    pb_ratio: float | None = None
    roe: float | None = None
    dividend_yield: float | None = None
    week_52_high: float | None = None
    week_52_low: float | None = None
    last_bar_timestamp: str | None = None


class MarketSummaryResponse(BaseModel):
    metadata: DataMetadata
    index_name: str = "IHSG"
    last: float
    previous_close: float
    change: float
    change_pct: float
    high: float
    low: float
    volume: int
    market_status: str
    foreign_net_flow_available: bool = False
    breadth_available: bool = False
    chart_points: list[OHLCVBar]


class MarketMoversResponse(BaseModel):
    metadata: DataMetadata
    category: Literal["gainers", "losers", "volume"]
    items: list[StockInstrument]


class StockSearchResponse(BaseModel):
    query: str
    total: int
    items: list[StockInstrument]
    metadata: DataMetadata | None = None
