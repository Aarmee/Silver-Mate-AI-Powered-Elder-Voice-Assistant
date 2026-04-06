"""
routers/journal.py — Silver-Mate Journal & AI Conversation
Complete working file — replace existing journal.py with this.
"""
import re
import logging
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from pydantic import BaseModel
from typing import List, Optional

from database import get_db
from security import get_current_user
from ai_service import analyze_mood, generate_journal_summary
import models
import schemas

logger = logging.getLogger(__name__)
router = APIRouter()


def _clean(text: str) -> str:
    """Strip <think> tags and AI reasoning artifacts."""
    if not text:
        return ""
    text = re.sub(r'<think>.*?</think>', '', text, flags=re.DOTALL)
    text = re.sub(r'</?think>', '', text)
    text = re.sub(r'\*\*(.*?)\*\*', r'\1', text)
    text = re.sub(r"^(Okay,?\s*let'?s?\s*see\.?\s*)", '', text, flags=re.IGNORECASE)
    text = re.sub(r'\n+', ' ', text)
    return text.strip()


# ── Request model for /conversation ──────────────────────────────────────────
class ConvBody(BaseModel):
    elder_id: int
    text:     str
    language: str            = "hi"
    context:  Optional[list] = []


# ── Save journal entry ────────────────────────────────────────────────────────
@router.post("/entry", response_model=schemas.JournalResponse, status_code=201)
def create_journal_entry(
    data: schemas.JournalCreate,
    db:   Session = Depends(get_db)
):
    elder = db.query(models.Elder).filter(
        models.Elder.id == data.elder_id,
        models.Elder.is_active == True
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    try:
        mood_score, mood_label = analyze_mood(data.raw_text)
        summary = generate_journal_summary(
            text=data.raw_text, mood_label=mood_label,
            elder_name=elder.name)
    except Exception as e:
        logger.warning(f"AI processing failed: {e}")
        mood_score, mood_label, summary = 0.0, "neutral", ""

    entry = models.JournalEntry(
        elder_id=data.elder_id, raw_text=data.raw_text,
        mood_score=mood_score, mood_label=mood_label, ai_summary=summary)
    db.add(entry); db.commit(); db.refresh(entry)
    return entry


# ── AI Conversation (called by Flutter on every voice turn) ──────────────────
@router.post("/conversation")
def conversation_turn(body: ConvBody, db: Session = Depends(get_db)):
    """
    Main endpoint Flutter calls for every voice message.
    Returns: { reply, intent, tts_text, save_entry }
    """
    from ai_service import detect_intent, generate_ai_reply

    text     = (body.text or "").strip()
    language = body.language or "hi"
    context  = body.context or []

    if not text:
        raise HTTPException(status_code=400, detail="text is required")
    if len(text) < 2:
        raise HTTPException(status_code=400, detail="Text too short")

    elder = db.query(models.Elder).filter(
        models.Elder.id == body.elder_id,
        models.Elder.is_active == True
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    # 1. Detect intent
    try:
        intent = detect_intent(text)
    except Exception as e:
        logger.warning(f"Intent detection failed: {e}")
        intent = "JOURNAL"

    logger.info(f"💬 {elder.name} | {intent} | '{text[:50]}'")

    # 2. Generate reply — responds specifically to what elder said
    try:
        raw_reply = generate_ai_reply(
            text=text,
            intent=intent,
            elder_name=elder.name,
            language=language,
            context=context
        )
        reply = _clean(raw_reply or "")
    except Exception as e:
        logger.error(f"generate_ai_reply error: {e}")
        reply = ""

    # Emergency fallback — should almost never reach here
    if not reply or len(reply) < 3:
        fallback = {
            "hi": f"{elder.name}जी, मैं सुन रहा हूँ। कृपया फिर से बोलें।",
            "mr": f"{elder.name}, मी ऐकतो. पुन्हा सांगा.",
            "gu": f"{elder.name}, હું સાંભળું છું. ફરી કહો.",
            "ta": f"{elder.name}, நான் கேட்கிறேன். மீண்டும் சொல்லுங்கள்.",
            "te": f"{elder.name}, నేను వింటున్నాను. మళ్ళీ చెప్పండి.",
            "bn": f"{elder.name}, আমি শুনছি। আবার বলুন।",
            "en": f"I'm listening, {elder.name}. Please say that again.",
        }
        reply = fallback.get(language, fallback["en"])

    logger.info(f"✅ Reply: '{reply[:80]}'")

    # 3. Save JOURNAL entries
    save_entry = False
    if intent == "JOURNAL" and len(text) >= 5:
        try:
            mood_score, mood_label = analyze_mood(text)
            summary = generate_journal_summary(
                text=text, mood_label=mood_label,
                elder_name=elder.name, language=language)
            db.add(models.JournalEntry(
                elder_id=body.elder_id, raw_text=text,
                mood_score=mood_score, mood_label=mood_label,
                ai_summary=_clean(summary or "")))
            db.commit()
            save_entry = True
        except Exception as e:
            logger.warning(f"Journal save failed: {e}")

    return {
        "reply":      reply,
        "intent":     intent,
        "tts_text":   reply,
        "save_entry": save_entry,
    }


# ── Intent detection endpoint ─────────────────────────────────────────────────
@router.post("/intent")
def detect_intent_ep(payload: dict, db: Session = Depends(get_db)):
    from ai_service import detect_intent
    text = payload.get("text", "")
    if not text:
        raise HTTPException(status_code=400, detail="text required")
    return {"text": text, "intent": detect_intent(text)}


# ── List journal entries ──────────────────────────────────────────────────────
@router.get("/elder/{elder_id}", response_model=List[schemas.JournalResponse])
def get_journal_entries(
    elder_id: int, limit: int = 20,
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


# ── Mood summary ──────────────────────────────────────────────────────────────
@router.get("/summary/{elder_id}")
def get_mood_summary(
    elder_id: int, days: int = 7,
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
    since   = datetime.now(timezone.utc) - timedelta(days=days)
    entries = db.query(models.JournalEntry).filter(
        models.JournalEntry.elder_id == elder_id,
        models.JournalEntry.recorded_at >= since
    ).all()

    if not entries:
        return {"elder_id": elder_id, "total_entries": 0,
                "avg_mood_score": None, "dominant_mood": None,
                "mood_distribution": {}}

    scores  = [e.mood_score for e in entries if e.mood_score is not None]
    avg     = round(sum(scores) / len(scores), 2) if scores else 0.0
    counts: dict = {}
    for e in entries:
        if e.mood_label:
            counts[e.mood_label] = counts.get(e.mood_label, 0) + 1
    dominant = max(counts, key=counts.get) if counts else None

    return {
        "elder_id":          elder_id,
        "period_days":       days,
        "total_entries":     len(entries),
        "avg_mood_score":    avg,
        "dominant_mood":     dominant,
        "mood_distribution": counts,
        "recent_summaries":  [e.ai_summary for e in entries[:5]],
    }
