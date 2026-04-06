from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from contextlib import asynccontextmanager
import logging
import traceback

from database import engine, Base
from routers import auth, elders, reminders, adherence, journal, reports
from config import settings

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    try:
        Base.metadata.create_all(bind=engine)
        logger.info("✅ Database tables created/verified")
    except Exception as e:
        logger.error(f"❌ DB error: {e}")
        raise

    # Pre-load AI models (non-fatal if keys not set)
    try:
        from ai_service import get_sentiment_pipeline, get_gemini
        get_sentiment_pipeline()
        get_gemini()
        logger.info("✅ AI models pre-loaded")
    except Exception as e:
        logger.warning(f"⚠️ AI model pre-load failed (non-fatal): {e}")

    yield


app = FastAPI(
    title="Silver-Mate API",
    description="Elder Care AI Backend",
    version="2.0.0",
    lifespan=lifespan
)

# ── CORS origins ──────────────────────────────────────────────────────────────
CORS_ORIGINS = [
    "http://localhost:3000",
    "http://localhost:5173",
    "http://127.0.0.1:3000",
    "http://127.0.0.1:5173",
    "http://10.0.2.2:3000",
    "http://10.0.2.2:8000",
    "http://10.150.209.74:3000",
    "http://10.150.209.74:8000",
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ── KEY FIX: global handler that adds CORS headers even on 500 crashes ────────
# FastAPI's CORSMiddleware does NOT add headers to unhandled exceptions.
# Without this, any Python error shows as "CORS policy" in the browser,
# hiding the real error. This handler fixes that AND logs the real traceback.
@app.exception_handler(Exception)
async def _global_exc(request: Request, exc: Exception):
    origin = request.headers.get("origin", "")
    tb     = traceback.format_exc()
    logger.error(f"❌ {request.method} {request.url}\n{tb}")

    cors_origin = origin if origin in CORS_ORIGINS else CORS_ORIGINS[0]
    return JSONResponse(
        status_code=500,
        content={"detail": f"Internal server error: {exc}"},
        headers={
            "Access-Control-Allow-Origin":      cors_origin,
            "Access-Control-Allow-Credentials": "true",
        },
    )


# ── Routers ───────────────────────────────────────────────────────────────────
app.include_router(auth.router,       prefix="/api/auth",       tags=["Auth"])
app.include_router(elders.router,     prefix="/api/elders",     tags=["Elders"])
app.include_router(reminders.router,  prefix="/api/reminders",  tags=["Reminders"])
app.include_router(adherence.router,  prefix="/api/adherence",  tags=["Adherence"])
app.include_router(journal.router,    prefix="/api/journal",    tags=["Journal"])
app.include_router(reports.router,    prefix="/api/reports",    tags=["Reports"])

# Speech router — optional, loaded only if the file exists
try:
    from routers import speech
    app.include_router(speech.router, tags=["Speech"])
    logger.info("✅ Speech router loaded")
except ImportError:
    logger.warning("⚠️ Speech router not found — skipping (non-fatal)")


@app.get("/")
def root():
    return {"status": "Silver-Mate API is running 🟣", "version": "2.0.0"}


@app.get("/health")
def health():
    return {"status": "healthy", "database": "connected"}
