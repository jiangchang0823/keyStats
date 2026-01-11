from pydantic_settings import BaseSettings
from functools import lru_cache


class Settings(BaseSettings):
    # Database
    database_url: str = "postgresql+asyncpg://keystats:password@localhost:5432/keystats"

    # Redis
    redis_url: str = "redis://localhost:6379"

    # API
    api_v1_prefix: str = "/api/v1"

    # Cache
    leaderboard_cache_ttl: int = 30  # seconds

    class Config:
        env_file = ".env"


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
