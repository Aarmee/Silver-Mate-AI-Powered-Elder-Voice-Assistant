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


def _check_missed_medicines():
    """
    Runs every evening at 8 PM IST.
    If any elder missed 2+ medicines today, emails their caregiver.
    """
    from database import SessionLocal
    from email_service import send_missed_medicine_alert_email
    import models
    from datetime import datetime, timezone, timedelta

    logger.info("⏰ Missed medicine check started")
    db = SessionLocal()
    try:
        today_start = datetime.now(timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)
        active_elders = db.query(models.Elder).filter(models.Elder.is_active == True).all()

        for elder in active_elders:
            logs = db.query(models.AdherenceLog).filter(
                models.AdherenceLog.elder_id == elder.id,
                models.AdherenceLog.logged_at >= today_start,
                models.AdherenceLog.status == "missed"
            ).all()

            missed_count = len(logs)
            if missed_count >= 2:
                caregiver = db.query(models.User).filter(
                    models.User.id == elder.caregiver_id
                ).first()
                if caregiver:
                    date_str = datetime.now(timezone.utc).strftime("%d %b %Y")
                    ok = send_missed_medicine_alert_email(
                        caregiver_name=caregiver.name,
                        caregiver_email=caregiver.email,
                        elder_name=elder.name,
                        missed_count=missed_count,
                        date_str=date_str,
                    )
                    logger.info(
                        f"⚠️ Missed medicine alert for {elder.name} "
                        f"({missed_count} missed) → {caregiver.email} (sent={ok})"
                    )
    except Exception as e:
        logger.error(f"❌ Missed medicine check failed: {e}")
    finally:
        db.close()


def _send_daily_reports():
    """
    Runs every day at 10:00 PM IST.
    Generates a daily report for every active elder and emails it to their caregiver.
    """
    from database import SessionLocal
    from routers.reports import generate_weekly_report
    import models

    logger.info("⏰ Daily 10 PM report job started")
    db = SessionLocal()
    try:
        # Get all active elders
        active_elders = db.query(models.Elder).filter(
            models.Elder.is_active == True
        ).all()

        sent = 0
        for elder in active_elders:
            try:
                generate_weekly_report(
                    elder_id=elder.id,
                    db=db,
                    send_email=True,
                    background_tasks=None   # runs synchronously at night
                )
                sent += 1
                logger.info(f"✅ Daily report sent for elder: {elder.name}")
            except Exception as e:
                logger.error(f"❌ Daily report failed for elder {elder.name}: {e}")

        logger.info(f"⏰ Daily report job done — {sent}/{len(active_elders)} reports sent")
    finally:
        db.close()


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

    # ── Start daily 10 PM scheduler ───────────────────────────────────────────
    try:
        from apscheduler.schedulers.background import BackgroundScheduler
        from apscheduler.triggers.cron import CronTrigger
        import pytz

        scheduler = BackgroundScheduler(timezone=pytz.timezone("Asia/Kolkata"))
        scheduler.add_job(
            _send_daily_reports,
            trigger=CronTrigger(hour=22, minute=0, timezone=pytz.timezone("Asia/Kolkata")),
            id="daily_report_10pm",
            name="Daily 10 PM Report",
            replace_existing=True,
            misfire_grace_time=300,
        )
        scheduler.add_job(
            _check_missed_medicines,
            trigger=CronTrigger(hour=20, minute=0, timezone=pytz.timezone("Asia/Kolkata")),
            id="missed_medicine_8pm",
            name="Missed Medicine Alert 8 PM",
            replace_existing=True,
            misfire_grace_time=300,
        )
        scheduler.start()
        logger.info("✅ Daily 10 PM report + 8 PM missed medicine schedulers started (IST)")
    except Exception as e:
        logger.warning(f"⚠️ Scheduler failed to start: {e}")

    yield


app = FastAPI(
    title="Silver-Mate API",
    description="Elder Care AI Backend",
    version="2.0.0",
    lifespan=lifespan
)

# ── CORS origins ──────────────────────────────────────────────────────────────
CORS_ORIGINS = settings.ALLOWED_ORIGINS + [
    "http://localhost:3000",
    "http://localhost:5173",
    "http://127.0.0.1:3000",
    "http://127.0.0.1:5173",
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
