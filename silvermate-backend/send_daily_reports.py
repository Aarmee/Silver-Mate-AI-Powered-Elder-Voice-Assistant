"""
send_daily_reports.py
─────────────────────
Standalone script — run this at 10 PM to send daily reports to all caregivers.
Does NOT require the full backend to be running.

Usage:
  python send_daily_reports.py

Schedule with Windows Task Scheduler:
  Program: C:\path\to\venv\Scripts\python.exe
  Arguments: send_daily_reports.py
  Start in: C:\path\to\silvermate-backend
  Trigger: Daily at 10:00 PM
"""

import sys
import os
import logging

# Add backend directory to path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


def main():
    logger.info("=" * 60)
    logger.info("🌙 SilverMate Daily Report — Starting")
    logger.info("=" * 60)

    from database import SessionLocal, engine, Base
    from routers.reports import generate_weekly_report
    import models

    # Ensure tables exist
    Base.metadata.create_all(bind=engine)

    db = SessionLocal()
    sent = 0
    failed = 0

    try:
        active_elders = db.query(models.Elder).filter(
            models.Elder.is_active == True
        ).all()

        logger.info(f"Found {len(active_elders)} active elder(s)")

        for elder in active_elders:
            try:
                logger.info(f"Generating report for: {elder.name} (id={elder.id})")
                generate_weekly_report(
                    elder_id=elder.id,
                    db=db,
                    send_email=True,
                    background_tasks=None
                )
                sent += 1
                logger.info(f"✅ Report sent for {elder.name}")
            except Exception as e:
                failed += 1
                logger.error(f"❌ Failed for {elder.name}: {e}")

    finally:
        db.close()

    logger.info("=" * 60)
    logger.info(f"🌙 Done — {sent} sent, {failed} failed")
    logger.info("=" * 60)


if __name__ == "__main__":
    main()
