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


@router.get("/streak/{elder_id}")
def get_medicine_streak(
    elder_id: int,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """
    Returns the current consecutive-day streak where elder took ALL medicines.
    A day counts if taken > 0 and missed == 0 for that day.
    """
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    # Get last 30 days of logs
    since = datetime.now(timezone.utc) - timedelta(days=30)
    logs = db.query(models.AdherenceLog).filter(
        models.AdherenceLog.elder_id == elder_id,
        models.AdherenceLog.logged_at >= since
    ).all()

    # Group by date
    from collections import defaultdict
    by_date = defaultdict(lambda: {"taken": 0, "missed": 0})
    for log in logs:
        dt = log.logged_at
        if dt.tzinfo is None:
            from datetime import timezone as tz
            dt = dt.replace(tzinfo=tz.utc)
        date_key = dt.date()
        if log.status == "taken":
            by_date[date_key]["taken"] += 1
        elif log.status == "missed":
            by_date[date_key]["missed"] += 1

    # Count streak going backwards from today
    streak = 0
    today = datetime.now(timezone.utc).date()
    for i in range(30):
        day = today - timedelta(days=i)
        if day not in by_date:
            break
        d = by_date[day]
        if d["taken"] > 0 and d["missed"] == 0:
            streak += 1
        else:
            break

    return {
        "elder_id": elder_id,
        "streak_days": streak,
        "message": f"🔥 {streak} day streak!" if streak > 0 else "No streak yet"
    }


@router.post("/sos/{elder_id}")
def trigger_sos(
    elder_id: int,
    payload: dict = {},
    db: Session = Depends(get_db)
):
    """
    Elder taps SOS button → immediately emails caregiver with location if available.
    """
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.is_active == True
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    caregiver = db.query(models.User).filter(
        models.User.id == elder.caregiver_id
    ).first()
    if not caregiver:
        raise HTTPException(status_code=404, detail="Caregiver not found")

    from datetime import datetime, timezone
    timestamp = datetime.now(timezone.utc).strftime("%d %b %Y at %I:%M %p UTC")

    lat = payload.get("latitude")
    lng = payload.get("longitude")

    try:
        from email_service import send_sos_alert_email
        ok = send_sos_alert_email(
            caregiver_name=caregiver.name,
            caregiver_email=caregiver.email,
            elder_name=elder.name,
            timestamp=timestamp,
            latitude=lat,
            longitude=lng,
        )
        import logging
        logging.getLogger(__name__).info(
            f"🚨 SOS triggered by {elder.name} → {caregiver.email} "
            f"lat={lat} lng={lng} (sent={ok})"
        )
        return {"status": "ok", "message": "SOS alert sent to caregiver", "sent": ok}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"SOS email failed: {e}")
