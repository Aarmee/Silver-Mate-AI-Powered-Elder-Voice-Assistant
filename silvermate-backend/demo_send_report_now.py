"""
demo_send_report_now.py
────────────────────────
Sends the daily report email immediately for demo purposes.
Targets elder "Raj" and sends to kirtigummerla@gmail.com

Usage:
  cd silvermate-backend
  .\\venv\\Scripts\\python.exe demo_send_report_now.py
"""

import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

DEMO_EMAIL = "kirtigummerla@gmail.com"

print("=" * 55)
print("  SilverMate — Sending Demo Report NOW")
print(f"  Recipient: {DEMO_EMAIL}")
print("=" * 55)

from database import SessionLocal, engine, Base
from routers.reports import generate_weekly_report
from email_service import send_weekly_report_email
import models

Base.metadata.create_all(bind=engine)
db = SessionLocal()

try:
    # Try to find "Raj" first, fall back to first active elder
    elder = db.query(models.Elder).filter(
        models.Elder.name.ilike("%raj%"),
        models.Elder.is_active == True
    ).first()

    if not elder:
        elder = db.query(models.Elder).filter(models.Elder.is_active == True).first()

    if not elder:
        print("\n❌ No active elders found in database.")
        sys.exit(1)

    print(f"\n📊 Generating report for: {elder.name}")

    # Generate report (creates PDF, saves to DB) — don't send to original email
    report = generate_weekly_report(
        elder_id=elder.id,
        db=db,
        send_email=False
    )

    print(f"✅ Report generated (id={report.id})")
    print(f"   Adherence: {report.adherence_percent}%  |  Taken: {report.taken_count}  |  Missed: {report.missed_count}")
    print(f"   Mood: {report.dominant_mood}  |  PDF: {report.pdf_path}")
    print(f"\n📧 Sending email to: {DEMO_EMAIL} ...")

    ok = send_weekly_report_email(
        caregiver_name="Demo Caregiver",
        caregiver_email=DEMO_EMAIL,
        elder_name=elder.name,
        adherence_percent=report.adherence_percent or 0,
        taken=report.taken_count or 0,
        total=report.total_reminders or 0,
        missed=report.missed_count or 0,
        dominant_mood=report.dominant_mood or "neutral",
        journal_count=0,
        summary_text=report.summary_text or f"{elder.name} had a good week with consistent medicine adherence.",
        week_start=report.week_start.strftime("%d %b %Y") if report.week_start else "This week",
        week_end=report.week_end.strftime("%d %b %Y") if report.week_end else "Today",
        pdf_path=report.pdf_path,
    )

    if ok:
        print(f"\n✅ Email sent to {DEMO_EMAIL}!")
        print("   Check inbox (also check spam folder)")
    else:
        print(f"\n❌ Email failed — check SMTP settings in .env")

finally:
    db.close()
