from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from contextlib import asynccontextmanager
import logging

from database import engine, Base
from routers import auth, elders, reminders, adherence, journal, reports, speech
from config import settings

# ── Configure logging ─────────────────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Create all tables on startup
    try:
        Base.metadata.create_all(bind=engine)
        logger.info("✅ Database tables created/verified")
    except Exception as e:
        logger.error(f"❌ Failed to create database tables: {e}")
        raise
    
    # Pre-load AI models to avoid first-request delay
    logger.info("🤖 Pre-loading AI models...")
    try:
        from ai_service import get_sentiment_pipeline, get_gemini
        get_sentiment_pipeline()  # Load sentiment model
        get_gemini()  # Initialize Gemini
        logger.info("✅ AI models pre-loaded")
    except Exception as e:
        logger.warning(f"⚠️ AI model pre-loading failed: {e}")
    
    yield
    logger.info("🛑 Application shutting down")


app = FastAPI(
    title="Silver-Mate API",
    description="Elder Voice Assistant Backend",
    version="1.0.0",
    lifespan=lifespan
)

# ── CORS ────────────────────────────────────────────────────────────────────
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.ALLOWED_ORIGINS if not settings.DEBUG else ["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── ROUTERS ──────────────────────────────────────────────────────────────────
app.include_router(auth.router,       prefix="/api/auth",       tags=["Auth"])
app.include_router(elders.router,     prefix="/api/elders",     tags=["Elders"])
app.include_router(reminders.router,  prefix="/api/reminders",  tags=["Reminders"])
app.include_router(adherence.router,  prefix="/api/adherence",  tags=["Adherence"])
app.include_router(journal.router,    prefix="/api/journal",    tags=["Journal"])
app.include_router(reports.router,    prefix="/api/reports",    tags=["Reports"])
app.include_router(speech.router,     tags=["Speech"])


@app.get("/")
def root():
    return {"status": "Silver-Mate API is running 🟣", "version": "1.0.0"}


@app.get("/health")
def health():
    return {"status": "healthy", "database": "connected"}