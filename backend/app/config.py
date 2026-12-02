"""全局配置，全部可用环境变量覆盖。"""
from __future__ import annotations

import os
from datetime import timedelta, timezone
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent


def _env(key: str, default: str) -> str:
    return os.getenv(key, default)


class Settings:
    app_name: str = "Python 14 天打卡"
    api_prefix: str = "/api"

    # 默认 SQLite（手机/本地一键跑）；生产用 PostgreSQL：
    # postgresql+psycopg://user:pass@host:5432/py14
    database_url: str = _env("DATABASE_URL", f"sqlite:///{BASE_DIR / 'data' / 'app.db'}")

    jwt_secret: str = _env("JWT_SECRET", "dev-secret-change-me-in-production")
    jwt_algorithm: str = "HS256"
    access_token_ttl: timedelta = timedelta(days=7)
    refresh_after: timedelta = timedelta(days=5)  # 剩余不足 2 天时客户端续期

    # 业务时区：决定“今天”是哪天、连续天数怎么算
    tz = timezone(timedelta(hours=8))
    total_days: int = 14

    cors_origins: list[str] = _env("CORS_ORIGINS", "*").split(",")


settings = Settings()
