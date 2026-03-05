from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List
from datetime import datetime, timedelta, timezone

from database import get_db
from security import get_current_user
from ai_service import generate_report_narrative
import models
import schemas

router = APIRouter()


def generate_weekly_report(elder_id: int, db: Session) -> models.WeeklyReport:
    """Core logic: compute weekly stats and generate AI narrative."""
    now = datetime.now(timezone.utc)
    week_end = now
    week_start = now - timedelta(days=7)

    # ── Adherence stats ───────────────────────────────────────────────────────
    logs = db.query(models.AdherenceLog).filter(
        models.AdherenceLog.elder_id == elder_id,
        models.AdherenceLog.logged_at >= week_start
    ).all()
    total   = len(logs)
    taken   = sum(1 for l in logs if l.status == "taken")
    missed  = sum(1 for l in logs if l.status == "missed")
    percent = round((taken / total * 100), 1) if total > 0 else 0.0

    # ── Journal/mood stats ────────────────────────────────────────────────────
    entries = db.query(models.JournalEntry).filter(
        models.JournalEntry.elder_id == elder_id,
        models.JournalEntry.recorded_at >= week_start
    ).all()
    avg_mood = None
    dominant_mood = "No data"
    if entries:
        scores = [e.mood_score for e in entries if e.mood_score is not None]
        if scores:  # Check if we have any valid scores
            avg_mood = round(sum(scores) / len(scores), 2)
        mood_counts = {}
        for e in entries:
            if e.mood_label:  # Only count non-null mood labels
                mood_counts[e.mood_label] = mood_counts.get(e.mood_label, 0) + 1
        if mood_counts:  # Only get dominant if we have data
            dominant_mood = max(mood_counts, key=mood_counts.get)

    # ── Get elder name for personalized Gemini narrative ─────────────────────
    elder = db.query(models.Elder).filter(models.Elder.id == elder_id).first()

    # ── Gemini generates warm narrative ──────────────────────────────────────
    summary_text = generate_report_narrative(
        elder_name=elder.name,
        adherence_percent=percent,
        taken=taken,
        total=total,
        dominant_mood=dominant_mood,
        avg_mood_score=avg_mood or 0.0,
        journal_count=len(entries)
    )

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
        summary_text=summary_text
    )
    db.add(report)
    db.commit()
    db.refresh(report)
    return report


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


@router.post("/generate/{elder_id}", response_model=schemas.WeeklyReportResponse)
def trigger_report(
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

    return generate_weekly_report(elder_id, db)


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