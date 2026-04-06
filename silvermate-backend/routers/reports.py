from fastapi import APIRouter, Depends, HTTPException, BackgroundTasks
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session
from typing import List
from datetime import datetime, timedelta, timezone
import os
import logging

from database import get_db
from security import get_current_user
from ai_service import generate_report_narrative
from pdf_service import generate_weekly_pdf
from email_service import send_weekly_report_email
import models
import schemas
from config import settings

router = APIRouter()
logger = logging.getLogger(__name__)


# ── Core: compute stats + generate AI narrative + PDF + email ─────────────────
def generate_weekly_report(
    elder_id: int,
    db: Session,
    send_email: bool = True,
    background_tasks: BackgroundTasks = None
) -> models.WeeklyReport:

    now        = datetime.now(timezone.utc)
    week_end   = now
    week_start = now - timedelta(days=7)

    # ── Adherence ─────────────────────────────────────────────────────────────
    logs = db.query(models.AdherenceLog).filter(
        models.AdherenceLog.elder_id == elder_id,
        models.AdherenceLog.logged_at >= week_start
    ).all()
    total   = len(logs)
    taken   = sum(1 for l in logs if l.status == "taken")
    missed  = sum(1 for l in logs if l.status == "missed")
    snoozed = sum(1 for l in logs if l.status == "snoozed")
    percent = round((taken / total * 100), 1) if total > 0 else 0.0

    # ── Journal / Mood ─────────────────────────────────────────────────────────
    entries = db.query(models.JournalEntry).filter(
        models.JournalEntry.elder_id == elder_id,
        models.JournalEntry.recorded_at >= week_start
    ).all()

    avg_mood       = None
    dominant_mood  = "No data"
    recent_summaries = []

    if entries:
        scores = [e.mood_score for e in entries if e.mood_score is not None]
        if scores:
            avg_mood = round(sum(scores) / len(scores), 2)
        mood_counts = {}
        for e in entries:
            if e.mood_label:
                mood_counts[e.mood_label] = mood_counts.get(e.mood_label, 0) + 1
        if mood_counts:
            dominant_mood = max(mood_counts, key=mood_counts.get)
        recent_summaries = [e.ai_summary for e in entries[:5] if e.ai_summary]

    # ── Elder + caregiver info ─────────────────────────────────────────────────
    elder     = db.query(models.Elder).filter(models.Elder.id == elder_id).first()
    caregiver = db.query(models.User).filter(models.User.id == elder.caregiver_id).first()

    # ── AI narrative (Gemini) ─────────────────────────────────────────────────
    summary_text = generate_report_narrative(
        elder_name=elder.name,
        adherence_percent=percent,
        taken=taken,
        total=total,
        dominant_mood=dominant_mood,
        avg_mood_score=avg_mood or 0.0,
        journal_count=len(entries)
    )

    # ── PDF ────────────────────────────────────────────────────────────────────
    pdf_path = generate_weekly_pdf(
        elder_name=elder.name,
        caregiver_name=caregiver.name if caregiver else "Caregiver",
        week_start=week_start.strftime("%d %b %Y"),
        week_end=week_end.strftime("%d %b %Y"),
        adherence_percent=percent,
        taken=taken,
        missed=missed,
        snoozed=snoozed,
        total=total,
        dominant_mood=dominant_mood,
        avg_mood_score=avg_mood,
        journal_count=len(entries),
        summary_text=summary_text,
        recent_summaries=recent_summaries,
        output_dir=settings.REPORTS_DIR
    )

    # ── Save to DB ─────────────────────────────────────────────────────────────
    report = models.WeeklyReport(
        elder_id=elder_id,
        week_start=week_start,
        week_end=week_end,
        total_reminders=total,
        taken_count=taken,
        missed_count=missed,
        adherence_percent=percent,
        avg_mood_score=avg_mood,
        dominant_mood=dominant_mood,
        summary_text=summary_text,
        pdf_path=pdf_path
    )
    db.add(report)
    db.commit()
    db.refresh(report)

    # ── Email caregiver ────────────────────────────────────────────────────────
    if send_email and caregiver:
        email_fn = lambda: send_weekly_report_email(
            caregiver_name=caregiver.name,
            caregiver_email=caregiver.email,
            elder_name=elder.name,
            adherence_percent=percent,
            taken=taken,
            total=total,
            missed=missed,
            dominant_mood=dominant_mood,
            journal_count=len(entries),
            summary_text=summary_text,
            week_start=week_start.strftime("%d %b %Y"),
            week_end=week_end.strftime("%d %b %Y"),
            pdf_path=pdf_path
        )
        if background_tasks:
            background_tasks.add_task(email_fn)
        else:
            email_fn()

    logger.info(f"✅ Weekly report generated for elder {elder.name} (id={elder_id})")
    return report


# ── GET latest report ──────────────────────────────────────────────────────────
@router.get("/weekly/{elder_id}", response_model=schemas.WeeklyReportResponse)
def get_latest_report(
    elder_id: int,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    report = db.query(models.WeeklyReport).filter(
        models.WeeklyReport.elder_id == elder_id
    ).order_by(models.WeeklyReport.generated_at.desc()).first()

    if not report:
        raise HTTPException(status_code=404, detail="No reports yet. Generate one first.")
    return report


# ── POST generate report ───────────────────────────────────────────────────────
@router.post("/generate/{elder_id}", response_model=schemas.WeeklyReportResponse)
def trigger_report(
    elder_id: int,
    background_tasks: BackgroundTasks,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    return generate_weekly_report(
        elder_id=elder_id,
        db=db,
        send_email=True,
        background_tasks=background_tasks
    )


# ── GET report history ─────────────────────────────────────────────────────────
@router.get("/history/{elder_id}", response_model=List[schemas.WeeklyReportResponse])
def get_report_history(
    elder_id: int,
    limit: int = 10,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    return db.query(models.WeeklyReport).filter(
        models.WeeklyReport.elder_id == elder_id
    ).order_by(models.WeeklyReport.generated_at.desc()).limit(limit).all()


# ── GET download PDF ───────────────────────────────────────────────────────────
@router.get("/download/{report_id}")
def download_report_pdf(
    report_id: int,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Download the PDF for a specific report."""
    report = db.query(models.WeeklyReport).join(models.Elder).filter(
        models.WeeklyReport.id == report_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not report:
        raise HTTPException(status_code=404, detail="Report not found")

    if not report.pdf_path or not os.path.exists(report.pdf_path):
        raise HTTPException(status_code=404, detail="PDF file not found. Try regenerating the report.")

    return FileResponse(
        path=report.pdf_path,
        media_type="application/pdf",
        filename=os.path.basename(report.pdf_path)
    )
