
from functools import lru_cache
from pathlib import Path

from pydantic import SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


# ============================================================
# PROJECT PATH
# ============================================================

BACKEND_ROOT = Path(__file__).resolve().parents[2]


# ============================================================
# APPLICATION SETTINGS
# ============================================================

class Settings(BaseSettings):

    model_config = SettingsConfigDict(
        env_file=BACKEND_ROOT / ".env",
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
    )

    # --------------------------------------------------------
    # APPLICATION
    # --------------------------------------------------------

    app_name: str = "StockTech API"

    app_env: str = "development"

    debug: bool = False

    api_v1_prefix: str = "/api/v1"

    # --------------------------------------------------------
    # DATABASE
    # --------------------------------------------------------

    database_url: str

    # --------------------------------------------------------
    # AUTHENTICATION / JWT
    # --------------------------------------------------------

    jwt_secret_key: SecretStr

    jwt_algorithm: str = "HS256"

    access_token_expire_minutes: int = 15

    refresh_token_expire_days: int = 7

    # --------------------------------------------------------
    # GOOGLE OAUTH
    # --------------------------------------------------------

    google_web_client_id: str = ""

    # --------------------------------------------------------
    # MARKET DATA PROVIDER
    # --------------------------------------------------------

    api_co_id_key: SecretStr | None = None

    api_co_id_base_url: str = "https://use.api.co.id"

    market_cache_ttl_seconds: int = 43200

    # --------------------------------------------------------
    # CORS
    # --------------------------------------------------------

    cors_origins: str = "http://localhost:3000"

    @property
    def cors_origins_list(self) -> list[str]:
        return [
            origin.strip()
            for origin in self.cors_origins.split(",")
            if origin.strip()
        ]


# ============================================================
# SETTINGS SINGLETON
# ============================================================

@lru_cache(maxsize=1)
def get_settings() -> Settings:
    return Settings()
