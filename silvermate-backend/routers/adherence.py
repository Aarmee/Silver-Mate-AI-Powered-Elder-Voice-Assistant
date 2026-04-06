from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func
from typing import List
from datetime import datetime, timedelta, timezone

from database import get_db
from security import get_current_user
import models
import schemas

router = APIRouter()


@router.post("/log", response_model=schemas.AdherenceLogResponse, status_code=201)
def log_adherence(
    data: schemas.AdherenceLogCreate,
    db: Session = Depends(get_db)
    # No JWT — Flutter app logs directly with elder_id
):
    """Flutter app calls this when elder taps Taken/Missed button."""
    elder = db.query(models.Elder).filter(
        models.Elder.id == data.elder_id,
        models.Elder.is_active == True
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    log = models.AdherenceLog(
        elder_id=data.elder_id,
        reminder_id=data.reminder_id,
        status=data.status,
        response_method=data.response_method
    )
    db.add(log)
    db.commit()
    db.refresh(log)
    return log


@router.get("/elder/{elder_id}", response_model=List[schemas.AdherenceLogResponse])
def get_adherence_history(
    elder_id: int,
    days: int = 7,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Get adherence logs for past N days (default 7)."""
    # Verify caregiver owns this elder
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    since = datetime.now(timezone.utc) - timedelta(days=days)
    return db.query(models.AdherenceLog).filter(
        models.AdherenceLog.elder_id == elder_id,
        models.AdherenceLog.logged_at >= since
    ).order_by(models.AdherenceLog.logged_at.desc()).all()


@router.get("/stats/{elder_id}", response_model=schemas.AdherenceStats)
def get_adherence_stats(
    elder_id: int,
    days: int = 30,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Returns adherence % stats for dashboard chart."""
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    since = datetime.now(timezone.utc) - timedelta(days=days)
    logs = db.query(models.AdherenceLog).filter(
        models.AdherenceLog.elder_id == elder_id,
        models.AdherenceLog.logged_at >= since
    ).all()

    total   = len(logs)
    taken   = sum(1 for l in logs if l.status == "taken")
    missed  = sum(1 for l in logs if l.status == "missed")
    snoozed = sum(1 for l in logs if l.status == "snoozed")
    percent = round((taken / total * 100), 1) if total > 0 else 0.0

    return schemas.AdherenceStats(
        elder_id=elder_id,
        total=total,
        taken=taken,
        missed=missed,
        snoozed=snoozed,
        adherence_percent=percent
    )
