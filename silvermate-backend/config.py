from pydantic_settings import BaseSettings
from typing import List


class Settings(BaseSettings):
    # ── Database ──────────────────────────────────────────────────────────────
    DATABASE_URL: str = "postgresql://postgres:password@localhost:5432/silvermate"

    # ── JWT ───────────────────────────────────────────────────────────────────
    SECRET_KEY: str = "CHANGE_THIS_TO_A_RANDOM_64_CHAR_STRING_BEFORE_DEPLOYMENT"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24 * 7  # 7 days

    # ── CORS ──────────────────────────────────────────────────────────────────
    ALLOWED_ORIGINS: List[str] = [
        "http://localhost:3000",
        "http://localhost:5173",
        "http://10.0.2.2:3000",      # Android emulator
        "http://10.0.2.2:8000",      # Android emulator backend
        "http://10.150.209.74:3000", # Real device (update with your IP)
        "http://10.150.209.74:8000", # Real device backend
        "http://192.168.*",          # Allow all local network IPs
    ]

    # ── AI API Keys ───────────────────────────────────────────────────────────
    GEMINI_API_KEY: str = ""
    GROQ_API_KEY: str = ""
    OPENAI_API_KEY: str = ""

    # ── App ───────────────────────────────────────────────────────────────────
    APP_NAME: str = "Silver-Mate"
    DEBUG: bool = True

    class Config:
        env_file = ".env"
        env_file_encoding = "utf-8"


settings = Settings()