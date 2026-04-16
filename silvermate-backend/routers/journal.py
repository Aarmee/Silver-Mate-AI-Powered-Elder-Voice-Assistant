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

    # 3. Do NOT save individual turns — summarize-session saves the whole session
    return {
        "reply":      reply,
        "intent":     intent,
        "tts_text":   reply,
        "save_entry": False,
    }


# ── Summarize Session (called when elder closes journal) ──────────────────────
class SummarizeRequest(BaseModel):
    elder_id:   int
    messages:   list   # full conversation lines: "Name: text"
    language:   str = "hi"
    elder_name: str = ""

@router.post("/summarize-session")
def summarize_session(body: SummarizeRequest, db: Session = Depends(get_db)):
    """
    Called by Flutter when elder closes the journal screen.
    Takes the full conversation, generates ONE English paragraph summary,
    saves to DB. No mood detection.
    """
    if not body.messages:
        raise HTTPException(status_code=400, detail="No messages to summarize")

    elder = db.query(models.Elder).filter(
        models.Elder.id == body.elder_id,
        models.Elder.is_active == True
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    name = body.elder_name or elder.name
    conversation = "\n".join(body.messages)

    if len(conversation.strip()) < 5:
        return {"status": "skipped", "reason": "too short"}

    # Generate ONE English paragraph — no mood, just summarize the conversation
    summary = ""
    try:
        from ai_service import get_gemini
        gemini = get_gemini()
        if gemini:
            prompt = f"""You are helping a caregiver understand what their elderly family member talked about today.

Elder's name: {name}
Full conversation with AI companion:
{conversation}

Write ONE paragraph in English (4-5 sentences) that summarizes this conversation for the caregiver.
- What topics did {name} talk about?
- What did they express or share?
- Any concerns or highlights the caregiver should know?
- Write naturally, like a caring observer describing the conversation
- Do NOT mention mood scores or labels
- Do NOT use bullet points — one flowing paragraph only"""

            response = gemini.generate_content(prompt)
            summary = _clean(response.text.strip())
            logger.info(f"✅ Session summary for {name}: {summary[:80]}")
    except Exception as e:
        logger.warning(f"Gemini session summary failed: {e}")

    # Fallback
    if not summary or len(summary) < 10:
        elder_lines = [m for m in body.messages if m.startswith(name + ":")]
        combined = " ".join(l.split(":", 1)[1].strip() for l in elder_lines[:5] if ":" in l)
        summary = f"{name} had a conversation with the AI companion. They shared: \"{combined[:200]}{'...' if len(combined) > 200 else ''}\""

    # Save — no mood fields
    entry = models.JournalEntry(
        elder_id=body.elder_id,
        raw_text=conversation[:2000],  # store full conversation (truncated)
        mood_score=None,
        mood_label=None,
        ai_summary=summary,
    )
    db.add(entry)
    db.commit()
    db.refresh(entry)
    logger.info(f"✅ Journal session saved for {name} (id={entry.id})")

    return {"status": "ok", "entry_id": entry.id, "summary": summary}



@router.get("/daily-digest/{elder_id}")
def get_daily_digest(
    elder_id: int,
    days: int = 7,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    """
    Groups all journal entries by date and generates ONE AI paragraph per day.
    Returns list of { date, summary, dominant_mood, mood_score, entry_count }
    """
    from ai_service import get_gemini
    from datetime import datetime, timedelta, timezone
    from collections import defaultdict

    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    since   = datetime.now(timezone.utc) - timedelta(days=days)
    # Use naive datetime for comparison (PostgreSQL stores without timezone)
    since_naive = since.replace(tzinfo=None)
    entries = db.query(models.JournalEntry).filter(
        models.JournalEntry.elder_id == elder_id,
        models.JournalEntry.recorded_at >= since_naive
    ).order_by(models.JournalEntry.recorded_at.asc()).all()

    if not entries:
        # Try without timezone filter to debug
        all_entries = db.query(models.JournalEntry).filter(
            models.JournalEntry.elder_id == elder_id
        ).order_by(models.JournalEntry.recorded_at.desc()).limit(5).all()
        logger.info(f"Daily digest: 0 entries in last {days} days. Total entries: {len(all_entries)}")
        if all_entries:
            logger.info(f"Latest entry: {all_entries[0].recorded_at} (type: {type(all_entries[0].recorded_at)})")
        return []

    # Group entries by date (local date string)
    by_date = defaultdict(list)
    for e in entries:
        dt = e.recorded_at
        if dt.tzinfo is None:
            dt = dt.replace(tzinfo=timezone.utc)
        date_key = dt.astimezone().strftime("%Y-%m-%d")
        by_date[date_key].append(e)

    result = []
    gemini = get_gemini()

    for date_str in sorted(by_date.keys(), reverse=True):
        day_entries = by_date[date_str]

        # Dominant mood for the day
        mood_counts: dict = {}
        scores = []
        for e in day_entries:
            if e.mood_label:
                mood_counts[e.mood_label] = mood_counts.get(e.mood_label, 0) + 1
            if e.mood_score is not None:
                scores.append(e.mood_score)
        dominant = max(mood_counts, key=mood_counts.get) if mood_counts else "neutral"
        avg_score = round(sum(scores) / len(scores), 2) if scores else 0.0

        # Combine all summaries/texts for the day
        combined_texts = []
        for e in day_entries:
            if e.ai_summary and e.ai_summary.strip():
                combined_texts.append(e.ai_summary.strip())
            elif e.raw_text and e.raw_text.strip():
                combined_texts.append(e.raw_text.strip()[:200])

        combined = " | ".join(combined_texts) if combined_texts else ""

        # Generate one AI paragraph for the whole day
        day_summary = ""
        if combined and gemini:
            try:
                dt_display = datetime.strptime(date_str, "%Y-%m-%d").strftime("%B %d, %Y")
                prompt = f"""You are a compassionate AI assistant helping a caregiver understand their elderly family member named {elder.name}.

Date: {dt_display}
Number of journal sessions today: {len(day_entries)}
Dominant mood detected: {dominant}
Average mood score: {avg_score}

What {elder.name} expressed today (from {len(day_entries)} AI conversation session(s)):
{combined}

Write a warm, detailed 3-4 sentence paragraph in English for the caregiver.
Requirements:
- Summarize what {elder.name} talked about and how they were feeling
- Mention specific things they expressed (health, family, food, emotions, etc.)
- Note any concerns the caregiver should be aware of
- End with a caring observation or suggestion
- Write in flowing prose, NOT bullet points
- Be specific and personal, not generic
- Minimum 3 sentences, maximum 5 sentences"""

                response = gemini.generate_content(prompt)
                day_summary = _clean(response.text.strip())
            except Exception as e:
                logger.warning(f"Gemini daily digest failed for {date_str}: {e}")

        # Rich fallback if Gemini fails — build from individual summaries
        if not day_summary:
            mood_phrases = {
                "happy":   f"{elder.name} was in good spirits today.",
                "sad":     f"{elder.name} seemed to be feeling low or sad today.",
                "anxious": f"{elder.name} appeared worried or anxious today.",
                "neutral": f"{elder.name} had a calm and stable day.",
            }
            opening = mood_phrases.get(dominant, f"{elder.name} had {len(day_entries)} journal session(s) today.")

            # Use individual summaries to build the paragraph
            if combined_texts:
                details = " ".join(combined_texts[:3])  # use up to 3 summaries
                day_summary = f"{opening} {details}"
                if len(day_entries) > 1:
                    day_summary += f" Overall, {elder.name} had {len(day_entries)} conversations with the AI companion today."
            else:
                day_summary = f"{opening} They had {len(day_entries)} conversation session(s) with the AI companion. Please check in with them to learn more about their day."

        result.append({
            "date":           date_str,
            "summary":        day_summary,
            "dominant_mood":  dominant,
            "avg_mood_score": avg_score,
            "entry_count":    len(day_entries),
            "mood_distribution": mood_counts,
        })

    return result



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
