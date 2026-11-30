import json
import logging
from typing import Any

from groq import Groq

from app.core.config import get_settings

logger = logging.getLogger(__name__)


class GroqExplanationService:
    """
    Uses Groq LLM strictly for explaining verified quantitative outputs
    and answering educational investment questions in Bahasa Indonesia.
    Never invents prices, indicators, ratios, or backtest numbers.
    """

    def __init__(self) -> None:
        settings = get_settings()
        api_key = settings.groq_api_key.get_secret_value().strip() if settings.groq_api_key else ""
        self._model = settings.groq_model
        self._client = Groq(api_key=api_key) if api_key else None

    @property
    def is_configured(self) -> bool:
        return self._client is not None

    @property
    def model(self) -> str:
        return self._model

    def explain_analysis(self, symbol: str, quant_data: dict[str, Any], question: str | None = None) -> dict[str, Any]:
        if not self._client:
            return {
                "ai_narrative_available": False,
                "model": None,
                "explanation": (
                    "Konfigurasi GROQ_API_KEY belum tersedia di server. "
                    "Menampilkan hasil perhitungan kuantitatif aktual dari backend Python."
                ),
            }

        system_prompt = (
            "Kamu adalah analis kuantitatif saham Indonesia untuk aplikasi StockTech. "
            "Jawab dalam Bahasa Indonesia yang ringkas, objektif, dan edukatif. "
            "ATURAN WAJIB: Hanya gunakan angka, indikator, dan fakta yang ada pada JSON data kuantitatif yang diberikan. "
            "JANGAN PERNAH mengarang harga, rasio keuangan, atau hasil backtest. "
            "Selalu sertakan pengingat singkat bahwa analisis ini bersifat edukatif dan bukan jaminan keuntungan."
        )

        user_prompt = (
            f"Pertanyaan pengguna: {question or f'Analisis saham {symbol}'}\n\n"
            f"Data kuantitatif terverifikasi ({symbol}):\n"
            f"{json.dumps(quant_data, ensure_ascii=False)}"
        )

        try:
            completion = self._client.chat.completions.create(
                model=self._model,
                messages=[
                    {"role": "system", "content": system_prompt},
                    {"role": "user", "content": user_prompt},
                ],
                temperature=0.2,
                max_tokens=600,
            )
            text = completion.choices[0].message.content or ""
            return {
                "ai_narrative_available": True,
                "model": self._model,
                "explanation": text.strip(),
            }
        except Exception as exc:
            logger.warning("Groq explanation failed: %s", exc)
            return {
                "ai_narrative_available": False,
                "model": self._model,
                "explanation": "Layanan AI Groq sedang tidak dapat dijangkau. Data kuantitatif tetap tersedia.",
            }

    def explain_discovery(self, candidates: list[dict[str, Any]], question: str) -> dict[str, Any]:
        if not self._client:
            return {
                "ai_narrative_available": False,
                "model": None,
                "explanation": (
                    "Konfigurasi GROQ_API_KEY belum tersedia di server. "
                    "Menampilkan peringkat saham berdasarkan skor kuantitatif aktual."
                ),
            }

        system_prompt = (
            "Kamu adalah asisten riset saham BEI di StockTech. "
            "Jelaskan hasil penyaringan saham berdasarkan data kuantitatif JSON yang diberikan dalam Bahasa Indonesia. "
            "Jangan mengarang angka atau menjamin profit."
        )
        user_prompt = (
            f"Pertanyaan: {question}\n\n"
            f"Kandidat saham terverifikasi:\n{json.dumps(candidates, ensure_ascii=False)}"
        )

        try:
            completion = self._client.chat.completions.create(
                model=self._model,
                messages=[
                    {"role": "system", "content": system_prompt},
                    {"role": "user", "content": user_prompt},
                ],
                temperature=0.2,
                max_tokens=650,
            )
            return {
                "ai_narrative_available": True,
                "model": self._model,
                "explanation": (completion.choices[0].message.content or "").strip(),
            }
        except Exception as exc:
            logger.warning("Groq discovery explanation failed: %s", exc)
            return {
                "ai_narrative_available": False,
                "model": self._model,
                "explanation": "Layanan AI Groq sedang tidak tersedia. Menampilkan hasil peringkat kuantitatif.",
            }

    def explain_trading_plan(self, symbol: str, plan: dict[str, Any]) -> dict[str, Any]:
        if not self._client:
            return {
                "ai_narrative_available": False,
                "model": None,
                "explanation": (
                    "Konfigurasi GROQ_API_KEY belum tersedia di server. "
                    "Menampilkan level harga, support/resistance, stop loss, dan target dari mesin kuantitatif."
                ),
            }

        system_prompt = (
            "Kamu adalah analis kuantitatif saham Indonesia (BEI) di StockTech. "
            "Jelaskan hasil Trading Plan berikut dalam Bahasa Indonesia yang jelas dan terstruktur: "
            "(1) alasan zona entry, (2) pentingnya zona support & resistance, (3) syarat konfirmasi & invalidasi, "
            "(4) alasan penempatan stop loss dan target profit (TP1-TP3), serta (5) risiko utama dan keterbatasan. "
            "ATURAN WAJIB: JANGAN PERNAH mengubah, menambah, atau mengarang angka harga, rasio R/R, atau status setup "
            "di luar JSON yang diberikan. Tegaskan bahwa ini adalah informasi analitis, bukan jaminan keuntungan."
        )

        compact = {
            "symbol": symbol,
            "horizon": plan.get("horizon"),
            "current_price": plan.get("current_price"),
            "data_status": plan.get("data_status"),
            "trend": plan.get("trend"),
            "atr14": plan.get("atr14"),
            "atr_pct": plan.get("atr_pct"),
            "supports": plan.get("supports"),
            "resistances": plan.get("resistances"),
            "setup": plan.get("setup"),
            "evidence": plan.get("evidence"),
            "warnings": plan.get("warnings"),
        }

        try:
            completion = self._client.chat.completions.create(
                model=self._model,
                messages=[
                    {"role": "system", "content": system_prompt},
                    {"role": "user", "content": f"Data Trading Plan terverifikasi:\n{json.dumps(compact, ensure_ascii=False)}"},
                ],
                temperature=0.2,
                max_tokens=700,
            )
            return {
                "ai_narrative_available": True,
                "model": self._model,
                "explanation": (completion.choices[0].message.content or "").strip(),
            }
        except Exception as exc:
            logger.warning("Groq trading plan explanation failed: %s", exc)
            return {
                "ai_narrative_available": False,
                "model": self._model,
                "explanation": "Layanan AI Groq sedang tidak dapat dijangkau. Level harga kuantitatif tetap valid ditampilkan.",
            }
