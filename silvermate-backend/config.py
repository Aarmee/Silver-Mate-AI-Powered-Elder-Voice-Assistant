from pydantic_settings import BaseSettings
from typing import List


class Settings(BaseSettings):
    # ── Database ──────────────────────────────────────────────────────────────
    DATABASE_URL: str = "postgresql://postgres:password@localhost:5432/silvermate"

    # ── JWT ───────────────────────────────────────────────────────────────────
    SECRET_KEY: str = "CHANGE_THIS_TO_A_RANDOM_64_CHAR_STRING_BEFORE_DEPLOYMENT"
    ALGORITHM:  str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24 * 7

    # ── CORS ──────────────────────────────────────────────────────────────────
    ALLOWED_ORIGINS: List[str] = [
        "http://localhost:3000",
        "http://localhost:5173",
        "http://127.0.0.1:3000",
        "http://10.0.2.2:3000",
        "http://10.85.22.74:3000",
        "http://10.85.22.74:8000",
    ]

    # ── AI API Keys ───────────────────────────────────────────────────────────
    GEMINI_API_KEY:  str = ""
    GROQ_API_KEY:    str = ""
    OPENAI_API_KEY:  str = ""
    SARVAM_API_KEY:  str = ""   # dashboard.sarvam.ai — best for Indian languages

    # ── Email / SMTP ──────────────────────────────────────────────────────────
    SMTP_HOST:     str  = "smtp.gmail.com"
    SMTP_PORT:     int  = 587
    SMTP_USER:     str  = ""
    SMTP_PASSWORD: str  = ""
    EMAIL_FROM:    str  = "SilverMate <noreply@silvermate.app>"
    EMAIL_ENABLED: bool = False

    # ── Resend (preferred for deployed servers) ───────────────────────────────
    RESEND_API_KEY: str = ""   # https://resend.com — free 3000/month

    # ── Reports ───────────────────────────────────────────────────────────────
    REPORTS_DIR: str = "reports_pdf"

    # ── App ───────────────────────────────────────────────────────────────────
    APP_NAME: str  = "Silver-Mate"
    DEBUG:    bool = True

    class Config:
        env_file = ".env"
        env_file_encoding = "utf-8"


settings = Settings()
