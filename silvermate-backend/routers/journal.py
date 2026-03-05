from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List

from database import get_db
from security import get_current_user
from ai_service import analyze_mood, generate_journal_summary
import models
import schemas

router = APIRouter()


@router.post("/entry", response_model=schemas.JournalResponse, status_code=201)
def create_journal_entry(
    data: schemas.JournalCreate,
    db: Session = Depends(get_db)
):
    import logging
    logger = logging.getLogger(__name__)
    
    # ── Validate input length ─────────────────────────────────────────────────
    if len(data.raw_text) > 5000:
        raise HTTPException(status_code=400, detail="Journal text too long (max 5000 characters)")
    
    if len(data.raw_text.strip()) < 3:
        raise HTTPException(status_code=400, detail="Journal text too short")
    
    elder = db.query(models.Elder).filter(
        models.Elder.id == data.elder_id,
        models.Elder.is_active == True
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    logger.info(f"📝 Processing journal entry for elder {elder.name}: '{data.raw_text[:50]}...'")
    logger.info(f"🌍 Language received: {data.language}")  # DEBUG: Check language

    # ── Real AI: Transformers sentiment → Gemini summary ─────────────────────
    try:
        mood_score, mood_label = analyze_mood(data.raw_text)
        logger.info(f"   Mood detected: {mood_label} (score: {mood_score})")
        
        summary = generate_journal_summary(
            text=data.raw_text,
            mood_label=mood_label,
            elder_name=elder.name,
            language=data.language  # Pass elder's language
        )
        logger.info(f"   AI Summary generated: '{summary[:100]}...'")
    except Exception as e:
        logger.warning(f"   AI processing failed: {e}, using fallback")
        # Fallback if AI fails
        mood_score, mood_label = 0.0, "neutral"
        summary = f"Elder shared: {data.raw_text[:100]}..."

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
    
    logger.info(f"✅ Journal entry saved (ID: {entry.id})")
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

    scores = [e.mood_score for e in entries if e.mood_score is not None]
    avg_score = round(sum(scores) / len(scores), 2) if scores else 0.0
    mood_counts = {}
    for e in entries:
        mood_counts[e.mood_label] = mood_counts.get(e.mood_label, 0) + 1
    dominant = max(mood_counts, key=mood_counts.get)

    return {
        "elder_id": elder_id,
        "period_days": days,
        "total_entries": len(entries),
        "avg_mood_score": avg_score,
        "dominant_mood": dominant,
        "mood_distribution": mood_counts,
        "recent_summaries": [e.ai_summary for e in entries[:5]]
    }


# ── Intent detection endpoint (called by Flutter) ────────────────────────────
@router.post("/intent")
def detect_intent_endpoint(payload: dict, db: Session = Depends(get_db)):
    """
    Flutter sends elder's speech text here.
    Returns detected intent using Groq AI.
    """
    from ai_service import detect_intent
    text = payload.get("text", "")
    if not text:
        raise HTTPException(status_code=400, detail="text is required")
    intent = detect_intent(text)
    return {"text": text, "intent": intent}