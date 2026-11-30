import re
from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field

from app.features.ai.groq_service import GroqExplanationService
from app.features.ai.quant_engine import compute_technical_analysis
from app.features.ai.trading_plan import (
    HorizonType,
    compute_trading_plan,
    map_freshness_to_data_status,
)
from app.features.market.dependencies import get_market_data_service
from app.features.market.providers.market_data_provider import MarketProviderError, now_jakarta
from app.features.market.services.market_data_service import IDX_UNIVERSE, MarketDataService

stocks_analysis_router = APIRouter(prefix="/stocks", tags=["AI & Analysis"])
ai_router = APIRouter(prefix="/ai", tags=["AI & Analysis"])

_groq_service = GroqExplanationService()
_KNOWN_TICKERS = {item["ticker"] for item in IDX_UNIVERSE}
_SYMBOL_AFTER_LABEL = re.compile(
    r"\b(?:saham|ticker|kode)\s+([A-Z0-9]{2,6}(?:\.JK)?)\b",
    re.IGNORECASE,
)
_UPPERCASE_SYMBOL = re.compile(r"\b[A-Z0-9]{3,6}\b")
_NON_TICKER_WORDS = {
    "APA",
    "BISA",
    "BULAN",
    "DAN",
    "DARI",
    "HARI",
    "INI",
    "ITU",
    "KAMI",
    "KAMU",
    "KODE",
    "MANA",
    "MEREKA",
    "PASAR",
    "SAHAM",
    "SAYA",
    "YANG",
}


class AiChatRequest(BaseModel):
    message: str = Field(..., min_length=2, max_length=1000)


@stocks_analysis_router.get("/{symbol}/analysis")
async def get_stock_analysis(
    symbol: str,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
) -> dict[str, Any]:
    try:
        history = await service.get_stock_history(symbol, period="6mo", interval="1d")
        ihsg = await service.get_stock_history("^JKSE", period="6mo", interval="1d")
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except MarketProviderError as exc:
        raise HTTPException(status_code=exc.upstream_status, detail=exc.message) from exc

    bars = [b.model_dump() for b in history.bars]
    bench_bars = [b.model_dump() for b in ihsg.bars]

    try:
        quant = compute_technical_analysis(bars, benchmark_bars=bench_bars)
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc

    ai_expl = _groq_service.explain_analysis(history.metadata.symbol, quant)

    return {
        "metadata": history.metadata.model_dump(),
        "symbol": history.metadata.symbol,
        "yf_symbol": history.metadata.yf_symbol,
        "quantitative": quant,
        "ai_explanation": ai_expl,
    }


@stocks_analysis_router.get("/{symbol}/trading-plan")
async def get_stock_trading_plan(
    symbol: str,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
    horizon: HorizonType = Query(default="H5"),
    min_rr: float = Query(default=1.5, ge=0.5, le=10.0),
    explain: bool = Query(default=True),
) -> dict[str, Any]:
    period = "2y" if horizon == "H60" else "1y"
    try:
        history = await service.get_stock_history(symbol, period=period, interval="1d")
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except MarketProviderError as exc:
        raise HTTPException(status_code=exc.upstream_status, detail=exc.message) from exc

    bars = [b.model_dump() for b in history.bars]
    data_status = map_freshness_to_data_status(history.metadata.freshness, history.metadata.source)

    try:
        plan = compute_trading_plan(
            bars,
            symbol=history.metadata.symbol,
            horizon=horizon,
            min_rr=min_rr,
            data_status=data_status,
            metadata=history.metadata.model_dump(),
        )
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc

    if explain:
        plan["ai_explanation"] = _groq_service.explain_trading_plan(history.metadata.symbol, plan)
    else:
        plan["ai_explanation"] = None
    return plan


@stocks_analysis_router.get("/{symbol}/trading-plan/multi")
async def get_stock_trading_plan_multi(
    symbol: str,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
    min_rr: float = Query(default=1.5, ge=0.5, le=10.0),
) -> dict[str, Any]:
    try:
        history = await service.get_stock_history(symbol, period="2y", interval="1d")
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    except MarketProviderError as exc:
        raise HTTPException(status_code=exc.upstream_status, detail=exc.message) from exc

    bars = [b.model_dump() for b in history.bars]
    data_status = map_freshness_to_data_status(history.metadata.freshness, history.metadata.source)
    meta = history.metadata.model_dump()

    plans: dict[str, Any] = {}
    for h in ("H1", "H5", "H20", "H60"):
        try:
            plans[h] = compute_trading_plan(
                bars,
                symbol=history.metadata.symbol,
                horizon=h,
                min_rr=min_rr,
                data_status=data_status,
                metadata=meta,
            )
        except ValueError:
            plans[h] = None

    return {
        "symbol": history.metadata.symbol,
        "plans": plans,
    }


@ai_router.get("/sentiment")
async def get_market_sentiment(
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
) -> dict[str, Any]:
    try:
        summary = await service.get_market_summary()
        instruments = await service.get_instruments()
    except MarketProviderError as exc:
        raise HTTPException(status_code=exc.upstream_status, detail=exc.message) from exc

    bars = [b.model_dump() for b in summary.chart_points]
    valid_stocks = [s for s in instruments.data if s.change_pct is not None]
    advancers = sum(1 for s in valid_stocks if (s.change_pct or 0) > 0)
    decliners = sum(1 for s in valid_stocks if (s.change_pct or 0) < 0)

    # Compute quantitative sentiment score from IHSG + tracked universe breadth
    score = 50
    if summary.change_pct > 0.3:
        score += 15
    elif summary.change_pct < -0.3:
        score -= 15

    if len(bars) >= 20:
        try:
            ihsg_quant = compute_technical_analysis(bars)
            if ihsg_quant["direction"] == "Bullish":
                score += 15
            elif ihsg_quant["direction"] == "Bearish":
                score -= 15
        except ValueError:
            pass

    if valid_stocks:
        breadth_ratio = advancers / len(valid_stocks)
        if breadth_ratio >= 0.6:
            score += 12
        elif breadth_ratio <= 0.4:
            score -= 12

    score = max(0, min(100, score))
    label = "Bullish" if score >= 60 else ("Bearish" if score <= 40 else "Netral")

    evidence = [
        f"IHSG ditutup di {summary.last:,.2f} ({summary.change_pct:+.2f}%).",
        f"Universe 30 saham unggulan: {advancers} naik vs {decliners} turun.",
    ]

    ai_expl = _groq_service.explain_analysis(
        "IHSG",
        {"score": score, "label": label, "evidence": evidence},
        question="Jelaskan sentimen pasar IHSG hari ini secara singkat.",
    )

    return {
        "score": score,
        "classification": label,
        "evidence": evidence,
        "tracked_universe_advancers": advancers,
        "tracked_universe_decliners": decliners,
        "tracked_universe_count": len(instruments.data),
        "breadth_sample_count": len(valid_stocks),
        "ihsg_last": summary.last,
        "ihsg_change_pct": summary.change_pct,
        "ai_narrative_available": ai_expl["ai_narrative_available"],
        "explanation": ai_expl["explanation"],
        "timestamp": now_jakarta().isoformat(),
        "source": summary.metadata.source,
    }


@ai_router.get("/status")
def get_ai_status() -> dict[str, Any]:
    """Expose provider readiness without ever returning credentials."""
    return {
        "groq_configured": _groq_service.is_configured,
        "model": _groq_service.model if _groq_service.is_configured else None,
        "market_data_provider": "yfinance",
    }


@ai_router.post("/chat")
async def ai_chat(
    request: AiChatRequest,
    service: Annotated[MarketDataService, Depends(get_market_data_service)],
) -> dict[str, Any]:
    text = request.message.strip()
    known_symbols = re.findall(r"\b[A-Z]{3,6}\b", text)
    detected_ticker = next((t for t in known_symbols if t in _KNOWN_TICKERS), None)
    if detected_ticker is None:
        labeled_match = _SYMBOL_AFTER_LABEL.search(text)
        if labeled_match is not None:
            candidate = labeled_match.group(1).upper().removesuffix(".JK")
            if candidate not in _NON_TICKER_WORDS:
                detected_ticker = candidate
    if detected_ticker is None:
        detected_ticker = next(
            (
                match.group(0)
                for match in _UPPERCASE_SYMBOL.finditer(text)
                if match.group(0) not in _NON_TICKER_WORDS
            ),
            None,
        )

    if detected_ticker:
        try:
            history = await service.get_stock_history(detected_ticker, period="6mo", interval="1d")
            ihsg = await service.get_stock_history("^JKSE", period="6mo", interval="1d")
            quant = compute_technical_analysis(
                [b.model_dump() for b in history.bars],
                benchmark_bars=[b.model_dump() for b in ihsg.bars],
            )
            ai_expl = _groq_service.explain_analysis(detected_ticker, quant, question=text)
            return {
                "intent": "stock_analysis",
                "symbol": detected_ticker,
                "quantitative": quant,
                "ai_narrative_available": ai_expl["ai_narrative_available"],
                "model": ai_expl["model"],
                "reply": ai_expl["explanation"],
                "timestamp": now_jakarta().isoformat(),
                "source": history.metadata.source,
            }
        except (MarketProviderError, ValueError) as exc:
            raise HTTPException(status_code=502, detail=str(exc)) from exc

    # Stock Discovery / General Market Question
    try:
        instruments = await service.get_instruments()
    except MarketProviderError as exc:
        raise HTTPException(
            status_code=exc.upstream_status,
            detail=exc.message,
        ) from exc

    sample_tickers = [s.symbol for s in instruments.data if s.last is not None][:8]
    candidates: list[dict[str, Any]] = []
    unavailable_symbols: list[str] = []
    for sym in sample_tickers:
        try:
            hist = await service.get_stock_history(sym, period="3mo", interval="1d")
            q = compute_technical_analysis([b.model_dump() for b in hist.bars])
            candidates.append(
                {
                    "symbol": sym,
                    "close": q["latest_close"],
                    "direction": q["direction"],
                    "score": q["score"],
                    "rsi14": q["indicators"]["rsi14"],
                    "risk_level": q["risk"]["risk_level"],
                }
            )
        except (MarketProviderError, ValueError):
            unavailable_symbols.append(sym)

    candidates.sort(key=lambda x: x["score"], reverse=True)
    top_candidates = candidates[:5]
    if not top_candidates:
        raise HTTPException(
            status_code=503,
            detail="Data historis yang cukup untuk menemukan saham belum tersedia.",
        )

    ai_expl = _groq_service.explain_discovery(top_candidates, question=text)

    return {
        "intent": "stock_discovery",
        "candidates": top_candidates,
        "excluded_symbols": unavailable_symbols,
        "ai_narrative_available": ai_expl["ai_narrative_available"],
        "model": ai_expl["model"],
        "reply": ai_expl["explanation"],
        "timestamp": now_jakarta().isoformat(),
        "source": instruments.metadata.source,
    }
