"""
sarvam_service.py  —  Silver-Mate × Sarvam AI Integration
──────────────────────────────────────────────────────────
Sarvam AI is an Indian-built AI platform purpose-built for Indian languages.
We use it for THREE things in Silver-Mate:

  1. STT  — Saarika v2.5  → transcribes elder's speech (hi/mr/gu/ta/te/bn/en)
  2. TTS  — Bulbul v3     → generates natural Indian-accented speech audio
  3. Chat — Sarvam-M      → AI companion conversation in elder's language

All three are far superior to Whisper / flutter_tts / Groq for Indian languages.

API Docs: https://docs.sarvam.ai
Get key : https://dashboard.sarvam.ai
"""

import logging
import base64
import io
import requests
from typing import Optional
from config import settings

logger = logging.getLogger(__name__)

# ── Base URL ──────────────────────────────────────────────────────────────────
SARVAM_BASE = "https://api.sarvam.ai"

# ── Language code mapping: our codes → Sarvam BCP-47 codes ───────────────────
# STT language codes
STT_LANG = {
    "hi": "hi-IN",
    "en": "en-IN",
    "mr": "mr-IN",
    "gu": "gu-IN",
    "ta": "ta-IN",
    "te": "te-IN",
    "bn": "bn-IN",
    "kn": "kn-IN",
    "ml": "ml-IN",
    "pa": "pa-IN",
}

# TTS language codes
TTS_LANG = {
    "hi": "hi-IN",
    "en": "en-IN",
    "mr": "mr-IN",
    "gu": "gu-IN",
    "ta": "ta-IN",
    "te": "te-IN",
    "bn": "bn-IN",
    "kn": "kn-IN",
    "ml": "ml-IN",
    "pa": "pa-IN",
}

# Best speaker voice per language (warm, natural voices for elderly care)
TTS_SPEAKER = {
    "hi": "anushka",   # warm Hindi female voice
    "en": "meera",     # Indian English female
    "mr": "anushka",   # Marathi
    "gu": "anushka",   # Gujarati
    "ta": "anushka",   # Tamil
    "te": "anushka",   # Telugu
    "bn": "anushka",   # Bengali
    "kn": "anushka",   # Kannada
    "ml": "anushka",   # Malayalam
    "pa": "anushka",   # Punjabi
}

# Sarvam-M chat language codes (for system prompt)
CHAT_LANG_NAME = {
    "hi": "Hindi (हिंदी)",
    "en": "English",
    "mr": "Marathi (मराठी)",
    "gu": "Gujarati (ગુજરાતી)",
    "ta": "Tamil (தமிழ்)",
    "te": "Telugu (తెలుగు)",
    "bn": "Bengali (বাংলা)",
    "kn": "Kannada (ಕನ್ನಡ)",
    "ml": "Malayalam (മലയാളം)",
    "pa": "Punjabi (ਪੰਜਾਬੀ)",
}


def _headers():
    """Auth headers for all Sarvam API calls."""
    return {
        "api-subscription-key": settings.SARVAM_API_KEY,
        "Content-Type": "application/json",
    }


def _available() -> bool:
    """Check if Sarvam API key is configured."""
    return bool(settings.SARVAM_API_KEY)


# ── 1. SPEECH-TO-TEXT (Saarika v2.5) ─────────────────────────────────────────

def sarvam_transcribe(audio_bytes: bytes, filename: str, language: str = "hi") -> str:
    """
    Transcribe audio using Sarvam Saarika v2.5.
    Handles Hindi, Marathi, Gujarati, Tamil, Telugu, Bengali, English (Indian).
    Supports code-mixing (Hinglish etc.) automatically.

    Args:
        audio_bytes: Raw audio bytes (WAV or MP3)
        filename:    Original filename (used to detect format)
        language:    Language code ('hi', 'en', 'mr', etc.)

    Returns:
        Transcribed text string. Empty string on failure.
    """
    if not _available():
        logger.warning("Sarvam STT skipped — SARVAM_API_KEY not set")
        return ""

    try:
        lang_code = STT_LANG.get(language, "hi-IN")
        ext       = filename.rsplit(".", 1)[-1].lower() if "." in filename else "wav"
        mime_type = "audio/wav" if ext == "wav" else "audio/mpeg"

        # Sarvam STT is multipart/form-data
        files   = {"file": (filename, io.BytesIO(audio_bytes), mime_type)}
        payload = {
            "model":         "saarika:v2.5",
            "language_code": lang_code,
            "with_timestamps": "false",
        }
        headers = {"api-subscription-key": settings.SARVAM_API_KEY}

        resp = requests.post(
            f"{SARVAM_BASE}/speech-to-text",
            headers=headers,
            files=files,
            data=payload,
            timeout=30,
        )
        resp.raise_for_status()
        data       = resp.json()
        transcript = data.get("transcript", "").strip()
        logger.info(f"✅ Sarvam STT ({lang_code}): '{transcript[:60]}'")
        return transcript

    except Exception as e:
        logger.error(f"❌ Sarvam STT failed: {e}")
        return ""


# ── 2. TEXT-TO-SPEECH (Bulbul v3) ────────────────────────────────────────────

def sarvam_tts(text: str, language: str = "hi", pace: float = 0.85) -> Optional[bytes]:
    """
    Convert text to speech using Sarvam Bulbul v3.
    Returns WAV audio bytes, or None on failure.

    Args:
        text:     Text to speak (handles Hinglish, mixed scripts automatically)
        language: Language code ('hi', 'en', 'mr', etc.)
        pace:     Speech pace — 0.5 (slow) to 2.0 (fast). 0.85 is good for elders.

    Returns:
        WAV audio bytes, or None if failed.
    """
    if not _available():
        logger.warning("Sarvam TTS skipped — SARVAM_API_KEY not set")
        return None

    try:
        lang_code = TTS_LANG.get(language, "hi-IN")
        speaker   = TTS_SPEAKER.get(language, "anushka")

        payload = {
            "inputs":               [text[:500]],   # v3 supports longer, but 500 is safe
            "target_language_code": lang_code,
            "speaker":              speaker,
            "model":                "bulbul:v3",
            "pace":                 pace,
            "enable_preprocessing": True,           # handles numbers, dates, mixed text
            "speech_sample_rate":   22050,
        }

        resp = requests.post(
            f"{SARVAM_BASE}/text-to-speech",
            headers=_headers(),
            json=payload,
            timeout=20,
        )
        resp.raise_for_status()
        data = resp.json()

        # Sarvam returns base64-encoded audio
        audio_b64 = data.get("audios", [None])[0]
        if not audio_b64:
            logger.warning("Sarvam TTS returned empty audio")
            return None

        audio_bytes = base64.b64decode(audio_b64)
        logger.info(f"✅ Sarvam TTS ({lang_code}): {len(audio_bytes)} bytes")
        return audio_bytes

    except Exception as e:
        logger.error(f"❌ Sarvam TTS failed: {e}")
        return None


# ── 3. CHAT COMPLETION (Sarvam-M) ─────────────────────────────────────────────

def sarvam_chat(
    text: str,
    elder_name: str,
    language: str = "hi",
    intent: str = "JOURNAL",
    context: list = None,
) -> str:
    """
    Generate AI companion reply using Sarvam-M.
    Sarvam-M is natively trained on Indian languages — far better than Groq
    for Hindi/Marathi/Gujarati/Tamil/Telugu/Bengali conversations.

    Args:
        text:       Elder's speech text
        elder_name: Elder's name for personalisation
        language:   Language code ('hi', 'en', 'mr', etc.)
        intent:     JOURNAL | MUSIC | CALL | REMINDER
        context:    Previous conversation turns [{role, content}]

    Returns:
        AI reply string in elder's language.
    """
    if not _available():
        logger.warning("Sarvam Chat skipped — SARVAM_API_KEY not set")
        return _fallback_reply(elder_name, language, intent)

    lang_name = CHAT_LANG_NAME.get(language, "Hindi")
    intent_guidance = {
        "MUSIC":    f"Elder wants to play music or bhajan. Acknowledge warmly and say you are arranging music.",
        "CALL":     f"Elder wants to call family. Ask who they want to call.",
        "REMINDER": f"Elder is asking about medicines. Reassure them about their medicine schedule.",
        "JOURNAL":  f"Elder is sharing feelings or daily thoughts. Respond with warmth and empathy.",
    }
    guidance = intent_guidance.get(intent, intent_guidance["JOURNAL"])

    # Strong language instruction in the system prompt
    lang_instructions = {
        "hi": "आपको केवल हिंदी में जवाब देना है। एक भी अंग्रेजी शब्द नहीं।",
        "mr": "तुम्हाला फक्त मराठीत उत्तर द्यायचे आहे।",
        "gu": "તમારે માત્ર ગુજરાતીમાં જ જવાબ આપવો છે.",
        "ta": "நீங்கள் தமிழில் மட்டுமே பதில் சொல்ல வேண்டும்.",
        "te": "మీరు తెలుగులో మాత్రమే జవాబు చెప్పాలి.",
        "bn": "আপনাকে শুধুমাত্র বাংলায় উত্তর দিতে হবে।",
        "en": "Reply in simple, clear English.",
    }
    lang_instr = lang_instructions.get(language, lang_instructions["hi"])

    system = (
        f"You are SilverMate, a kind and caring AI companion for elderly people in India. "
        f"You are talking with {elder_name}. {lang_instr} "
        f"Keep your reply to 1-2 sentences maximum. "
        f"Be very warm, patient, and simple. Speak like talking to a beloved grandparent. "
        f"Never use technical terms."
    )

    messages = [{"role": "system", "content": system}]
    if context:
        messages.extend(context[-6:])   # last 6 turns for context
    messages.append({
        "role":    "user",
        "content": f"[{guidance}]\n{text}",
    })

    try:
        resp = requests.post(
            f"{SARVAM_BASE}/v1/chat/completions",
            headers=_headers(),
            json={
                "model":       "sarvam-m",
                "messages":    messages,
                "max_tokens":  120,
                "temperature": 0.75,
            },
            timeout=15,
        )
        resp.raise_for_status()
        data  = resp.json()
        reply = data["choices"][0]["message"]["content"].strip()
        logger.info(f"✅ Sarvam Chat ({language}): '{reply[:80]}'")
        return reply

    except Exception as e:
        logger.warning(f"⚠️ Sarvam Chat failed: {e} — using fallback")
        raise  # Let generate_ai_reply try Gemini
        return _fallback_reply(elder_name, language, intent)


# ── Fallback replies (when Sarvam is unavailable) ─────────────────────────────

def _fallback_reply(elder_name: str, language: str, intent: str) -> str:
    # Raise exception instead of returning static text
    # This forces generate_ai_reply to try Gemini instead
    raise RuntimeError(f"Sarvam unavailable — falling through to Gemini for {elder_name}")
    # Dead code below kept for reference:
    fallbacks = {
        "hi": {
            "MUSIC":    f"ठीक है {elder_name}जी, मैं आपके लिए भजन लगा रही हूँ। 🎵",
            "CALL":     f"{elder_name}जी, आप किसे फोन करना चाहते हैं?",
            "REMINDER": f"{elder_name}जी, आपकी दवाइयाँ समय पर लेना बहुत जरूरी है।",
            "JOURNAL":  f"बहुत अच्छा {elder_name}जी, मैं हमेशा आपकी बात सुनने के लिए यहाँ हूँ।",
        },
        "mr": {
            "MUSIC":    f"ठीक आहे {elder_name}, मी तुमच्यासाठी भजन लावते. 🎵",
            "CALL":     f"{elder_name}, तुम्हाला कोणाला फोन करायचा आहे?",
            "REMINDER": f"{elder_name}, वेळेवर औषधे घेणे खूप महत्त्वाचे आहे.",
            "JOURNAL":  f"धन्यवाद {elder_name}, मी नेहमी तुमचं ऐकायला इथे आहे.",
        },
        "en": {
            "MUSIC":    f"Sure {elder_name}! Let me play some music for you. 🎵",
            "CALL":     f"I'll help you call your family, {elder_name}. Who would you like to call?",
            "REMINDER": f"{elder_name}, your medicine reminders are set. I'll alert you at the right time.",
            "JOURNAL":  f"Thank you for sharing that, {elder_name}. I'm always here to listen.",
        },
    }
    lang_map = fallbacks.get(language, fallbacks["en"])
    return lang_map.get(intent, lang_map["JOURNAL"])
