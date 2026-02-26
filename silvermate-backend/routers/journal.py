from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List

from database import get_db
from security import get_current_user
import models
import schemas

router = APIRouter()


def analyze_mood(text: str) -> tuple[float, str]:
    """
    Simple rule-based mood analysis.
    Returns: (mood_score, mood_label)
    mood_score: -1.0 (very negative) to 1.0 (very positive)
    """
    text_lower = text.lower()

    positive_words = [
        "happy", "good", "great", "wonderful", "joy", "love", "blessed",
        "thankful", "fine", "well", "better", "nice", "smile", "content",
        "peaceful", "खुश", "अच्छा", "ठीक", "सुखी"
    ]
    negative_words = [
        "sad", "pain", "hurt", "lonely", "tired", "weak", "sick", "miss",
        "worry", "anxious", "bad", "worse", "afraid", "angry", "cry",
        "दर्द", "अकेला", "थका", "बीमार", "दुखी", "चिंता"
    ]
    neutral_words = ["okay", "ok", "alright", "normal", "same", "usual"]

    pos_count = sum(1 for w in positive_words if w in text_lower)
    neg_count = sum(1 for w in negative_words if w in text_lower)

    total = pos_count + neg_count
    if total == 0:
        return 0.0, "neutral"

    score = (pos_count - neg_count) / total

    if score > 0.3:
        label = "happy"
    elif score < -0.3:
        label = "sad"
    elif neg_count > 0:
        label = "anxious"
    else:
        label = "neutral"

    return round(score, 2), label


def generate_summary(text: str, mood_label: str) -> str:
    """Generate a short caregiver-friendly summary of journal entry."""
    word_count = len(text.split())
    mood_phrases = {
        "happy":   "Elder appears to be in good spirits today.",
        "sad":     "Elder expressed some sadness or loneliness today.",
        "anxious": "Elder seems worried or uncomfortable today.",
        "neutral": "Elder's mood appears stable and neutral today."
    }
    base = mood_phrases.get(mood_label, "Elder shared their thoughts today.")
    excerpt = text[:100] + "..." if len(text) > 100 else text
    return f"{base} Entry ({word_count} words): \"{excerpt}\""


@router.post("/entry", response_model=schemas.JournalResponse, status_code=201)
def create_journal_entry(
    data: schemas.JournalCreate,
    db: Session = Depends(get_db)
    # No JWT — Flutter app posts directly
):
    elder = db.query(models.Elder).filter(
        models.Elder.id == data.elder_id,
        models.Elder.is_active == True
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    mood_score, mood_label = analyze_mood(data.raw_text)
    summary = generate_summary(data.raw_text, mood_label)

    entry = models.JournalEntry(
        elder_id=data.elder_id,
        raw_text=data.raw_text,
        mood_score=mood_score,
        mood_label=mood_label,
        ai_summary=summary
    )
    db.add(entry)
    db.commit()
    db.refresh(entry)
    return entry


@router.get("/elder/{elder_id}", response_model=List[schemas.JournalResponse])
def get_journal_entries(
    elder_id: int,
    limit: int = 20,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    return db.query(models.JournalEntry).filter(
        models.JournalEntry.elder_id == elder_id
    ).order_by(models.JournalEntry.recorded_at.desc()).limit(limit).all()


@router.get("/summary/{elder_id}")
def get_mood_summary(
    elder_id: int,
    days: int = 7,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """Returns mood trend summary for dashboard."""
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    from datetime import datetime, timedelta, timezone
    since = datetime.now(timezone.utc) - timedelta(days=days)
    entries = db.query(models.JournalEntry).filter(
        models.JournalEntry.elder_id == elder_id,
        models.JournalEntry.recorded_at >= since
    ).all()

    if not entries:
        return {"message": "No journal entries in this period", "entries": 0}

    avg_score = sum(e.mood_score for e in entries if e.mood_score is not None) / len(entries)
    mood_counts = {}
    for e in entries:
        mood_counts[e.mood_label] = mood_counts.get(e.mood_label, 0) + 1
    dominant = max(mood_counts, key=mood_counts.get)

    return {
        "elder_id": elder_id,
        "period_days": days,
        "total_entries": len(entries),
        "avg_mood_score": round(avg_score, 2),
        "dominant_mood": dominant,
        "mood_distribution": mood_counts,
        "recent_summaries": [e.ai_summary for e in entries[:5]]
    }