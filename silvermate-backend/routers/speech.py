"""
routers/speech.py — Speech endpoints for Flutter app
──────────────────────────────────────────────────────
POST /api/speech/transcribe   → STT (Sarvam Saarika)
POST /api/speech/tts          → TTS (Sarvam Bulbul v3) — returns WAV bytes
"""

from fastapi import APIRouter, UploadFile, File, Form, HTTPException
from fastapi.responses import Response
from ai_service import transcribe_audio, generate_tts_audio
import logging

router = APIRouter()
logger = logging.getLogger(__name__)


@router.post("/api/speech/transcribe")
async def transcribe(
    audio:    UploadFile = File(...),
    language: str        = Form(default="hi"),
):
    """
    Transcribe audio using Sarvam Saarika v2.5.
    Flutter sends recorded WAV/MP3 here, gets back transcribed text.
    Supports hi, mr, gu, ta, te, bn, en-IN with code-mixing.
    """
    if not audio.filename:
        raise HTTPException(status_code=400, detail="No audio file provided")

    audio_bytes = await audio.read()
    if not audio_bytes:
        raise HTTPException(status_code=400, detail="Empty audio file")

    import io
    f      = io.BytesIO(audio_bytes)
    f.name = audio.filename or "audio.wav"

    text = transcribe_audio(f, language=language)
    if not text:
        raise HTTPException(status_code=422, detail="Could not transcribe audio. Please speak clearly.")

    logger.info(f"STT result ({language}): '{text[:60]}'")
    return {"text": text, "language": language}


@router.post("/api/speech/tts")
async def text_to_speech(payload: dict):
    """
    Generate TTS audio using Sarvam Bulbul v3.
    Returns WAV audio bytes directly.
    Flutter plays this for:
      - Medicine reminder announcements
      - Any server-triggered voice message

    Body: { "text": "...", "language": "hi" }
    """
    text     = payload.get("text", "").strip()
    language = payload.get("language", "hi")

    if not text:
        raise HTTPException(status_code=400, detail="text is required")
    if len(text) > 1000:
        text = text[:1000]

    audio_bytes = generate_tts_audio(text, language)
    if not audio_bytes:
        raise HTTPException(
            status_code=503,
            detail="TTS unavailable. Set SARVAM_API_KEY in .env"
        )

    return Response(
        content=audio_bytes,
        media_type="audio/wav",
        headers={"Content-Disposition": "inline; filename=speech.wav"},
    )
