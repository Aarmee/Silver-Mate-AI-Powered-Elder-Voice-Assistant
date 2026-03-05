"""
ai_service.py — Silver-Mate AI Layer
Groq  → Intent detection (fast, real-time)
Gemini → Journal summary + weekly report narrative (quality)
Transformers → Local sentiment analysis (offline, no API cost)
Rule-based → Fallback for everything (always works)
"""

import logging
from config import settings

logger = logging.getLogger(__name__)

# ── Load models/clients lazily (only when first used) ────────────────────────
_groq_client = None
_gemini_model = None
_sentiment_pipeline = None


def get_groq():
    global _groq_client
    if _groq_client is None:
        try:
            from groq import Groq
            _groq_client = Groq(api_key=settings.GROQ_API_KEY)
            logger.info("✅ Groq client initialized")
        except Exception as e:
            logger.warning(f"⚠️ Groq init failed: {e}")
    return _groq_client


def get_gemini():
    global _gemini_model
    if _gemini_model is None:
        try:
            import google.generativeai as genai
            genai.configure(api_key=settings.GEMINI_API_KEY)
            _gemini_model = genai.GenerativeModel("gemini-1.5-flash-latest")  # Fixed model name
            logger.info("✅ Gemini client initialized")
        except Exception as e:
            logger.warning(f"⚠️ Gemini init failed: {e}")
    return _gemini_model


def get_sentiment_pipeline():
    global _sentiment_pipeline
    if _sentiment_pipeline is None:
        try:
            from transformers import pipeline
            _sentiment_pipeline = pipeline(
                "sentiment-analysis",
                model="cardiffnlp/twitter-roberta-base-sentiment-latest",
                top_k=1
            )
            logger.info("✅ Sentiment pipeline loaded")
        except Exception as e:
            logger.warning(f"⚠️ Transformers init failed: {e}")
    return _sentiment_pipeline


# ── INTENT DETECTION ──────────────────────────────────────────────────────────

def _intent_rules(text: str) -> str:
    """Rule-based fallback intent detection. Always works, zero latency."""
    t = text.lower()
    if any(w in t for w in ["remind", "medicine", "tablet", "pill", "याद", "दवाई"]):
        return "REMINDER"
    elif any(w in t for w in ["call", "phone", "dial", "daughter", "son", "बेटी", "बेटा", "फोन"]):
        return "CALL"
    elif any(w in t for w in ["play", "music", "bhajan", "song", "गाना", "भजन", "बजाओ"]):
        return "MUSIC"
    else:
        return "JOURNAL"


def detect_intent(text: str) -> str:
    """
    Detect intent from elder's speech using Groq (fast).
    Falls back to rule-based if Groq is unavailable.
    Returns: REMINDER | CALL | MUSIC | JOURNAL
    """
    client = get_groq()

    if client is None or not settings.GROQ_API_KEY:
        logger.info("Using rule-based intent (Groq not available)")
        return _intent_rules(text)

    try:
        response = client.chat.completions.create(
            model="llama-3.1-8b-instant",
            messages=[
                {
                    "role": "system",
                    "content": (
                        "You are an intent classifier for a voice assistant app for elderly people. "
                        "Classify the user's text into exactly ONE of these intents: "
                        "REMINDER, CALL, MUSIC, or JOURNAL. "
                        "REMINDER = wants to set/hear medicine reminders. "
                        "CALL = wants to call family member. "
                        "MUSIC = wants to play music or bhajan. "
                        "JOURNAL = sharing feelings, thoughts, daily happenings. "
                        "Reply with ONLY the single intent word. No explanation."
                    )
                },
                {
                    "role": "user",
                    "content": text
                }
            ],
            max_tokens=5,
            temperature=0.0    # deterministic, no creativity
        )
        intent = response.choices[0].message.content.strip().upper()
        valid = {"REMINDER", "CALL", "MUSIC", "JOURNAL"}
        result = intent if intent in valid else "JOURNAL"
        logger.info(f"Groq intent: '{text[:30]}' → {result}")
        return result

    except Exception as e:
        logger.warning(f"Groq intent failed, using rules: {e}")
        return _intent_rules(text)


# ── MOOD / SENTIMENT ANALYSIS ─────────────────────────────────────────────────

def _mood_rules(text: str) -> tuple[float, str]:
    """Rule-based mood fallback. Works offline, supports Hindi keywords."""
    t = text.lower()
    positive = ["happy", "good", "great", "wonderful", "joy", "love", "blessed",
                "thankful", "fine", "well", "better", "nice", "smile", "content",
                "peaceful", "खुश", "अच्छा", "ठीक", "सुखी", "प्रसन्न"]
    negative = ["sad", "pain", "hurt", "lonely", "tired", "weak", "sick", "miss",
                "worry", "anxious", "bad", "worse", "afraid", "angry", "cry",
                "दर्द", "अकेला", "थका", "बीमार", "दुखी", "चिंता", "डर"]

    pos = sum(1 for w in positive if w in t)
    neg = sum(1 for w in negative if w in t)
    total = pos + neg

    if total == 0:
        return 0.0, "neutral"

    score = (pos - neg) / total
    if score > 0.3:   label = "happy"
    elif score < -0.3: label = "sad"
    elif neg > 0:      label = "anxious"
    else:              label = "neutral"

    return round(score, 2), label


def analyze_mood(text: str) -> tuple[float, str]:
    """
    Analyze mood from journal text using local Transformers model.
    Falls back to rule-based if model not loaded.
    Returns: (mood_score, mood_label)
    """
    pipe = get_sentiment_pipeline()

    if pipe is None:
        logger.info("Using rule-based mood (Transformers not available)")
        return _mood_rules(text)

    try:
        # Truncate to 512 chars (model limit)
        result = pipe(text[:512])[0]
        if isinstance(result, list):
            result = result[0]

        label_raw = result["label"].lower()
        score = result["score"]

        if "positive" in label_raw:
            return round(score, 2), "happy"
        elif "negative" in label_raw:
            return round(-score, 2), "sad"
        else:
            return 0.0, "neutral"

    except Exception as e:
        logger.warning(f"Transformers mood failed, using rules: {e}")
        return _mood_rules(text)


# ── JOURNAL SUMMARY ───────────────────────────────────────────────────────────

def _summary_template(text: str, mood_label: str) -> str:
    """Template-based fallback summary."""
    mood_phrases = {
        "happy":   "Elder appears to be in good spirits today.",
        "sad":     "Elder expressed some sadness or loneliness today.",
        "anxious": "Elder seems worried or uncomfortable today.",
        "neutral": "Elder's mood appears stable and neutral today."
    }
    base = mood_phrases.get(mood_label, "Elder shared their thoughts today.")
    excerpt = text[:80] + "..." if len(text) > 80 else text
    return f"{base} They said: \"{excerpt}\""


def generate_journal_summary(text: str, mood_label: str, elder_name: str = "the elder", language: str = "en") -> str:
    """
    Generate a warm, caring journal summary using Gemini.
    Falls back to template if Gemini unavailable.
    Responds in the elder's language.
    """
    model = get_gemini()

    if model is None or not settings.GEMINI_API_KEY:
        logger.info("Using template summary (Gemini not available)")
        return _summary_template(text, mood_label)

    # Language mapping for Gemini
    language_names = {
        "en": "English",
        "hi": "Hindi (हिंदी)",
        "mr": "Marathi (मराठी)",
        "gu": "Gujarati (ગુજરાતી)",
        "ta": "Tamil (தமிழ்)",
        "te": "Telugu (తెలుగు)",
        "bn": "Bengali (বাংলা)"
    }
    lang_name = language_names.get(language, "English")

    try:
        # Make the language instruction VERY strong for Gemini
        if language == "hi":
            prompt = f"""आप एक दयालु AI हैं जो देखभाल करने वालों को उनके बुजुर्ग परिवार के सदस्य को समझने में मदद करते हैं।

बुजुर्ग का नाम: {elder_name}
आज उनका मूड: {mood_label}
उन्होंने क्या कहा: "{text}"

महत्वपूर्ण: केवल हिंदी में जवाब दें। अंग्रेजी में बिल्कुल नहीं।

देखभाल करने वाले के लिए हिंदी में 2 वाक्यों में एक गर्मजोशी भरा सारांश लिखें:
- वाक्य 1: बुजुर्ग ने आज क्या व्यक्त किया या महसूस किया (विशिष्ट रहें)।
- वाक्य 2: देखभाल करने वाले के लिए एक छोटा सा कार्रवाई योग्य सुझाव।
कुल 60 शब्दों से कम रखें। गर्मजोशी भरा और मानवीय रहें, नैदानिक नहीं।

याद रखें: आपकी पूरी प्रतिक्रिया हिंदी में होनी चाहिए। अंग्रेजी का एक भी शब्द नहीं।"""
        elif language == "ta":
            prompt = f"""நீங்கள் ஒரு இரக்கமுள்ள AI ஆவீர்கள், பராமரிப்பாளர்களுக்கு அவர்களின் வயதான குடும்ப உறுப்பினரைப் புரிந்துகொள்ள உதவுகிறீர்கள்.

முதியவரின் பெயர்: {elder_name}
இன்று அவர்களின் மனநிலை: {mood_label}
அவர்கள் என்ன சொன்னார்கள்: "{text}"

முக்கியம்: தமிழில் மட்டுமே பதிலளிக்கவும். ஆங்கிலத்தில் இல்லை.

பராமரிப்பாளருக்கு தமிழில் 2 வாக்கியங்களில் அன்பான சுருக்கத்தை எழுதுங்கள்:
- வாக்கியம் 1: முதியவர் இன்று என்ன வெளிப்படுத்தினார் அல்லது உணர்ந்தார் (குறிப்பிட்டதாக இருங்கள்).
- வாக்கியம் 2: பராமரிப்பாளருக்கு ஒரு சிறிய செயல்படுத்தக்கூடிய பரிந்துரை.
மொத்தம் 60 வார்த்தைகளுக்குள் வைத்திருங்கள். அன்பாகவும் மனிதாபிமானமாகவும் இருங்கள், மருத்துவமாக இல்லை.

நினைவில் கொள்ளுங்கள்: உங்கள் முழு பதிலும் தமிழில் இருக்க வேண்டும். ஆங்கிலத்தில் ஒரு வார்த்தை கூட இல்லை."""
        else:
            # For other languages, use English prompt with strong instruction
            prompt = f"""You are a compassionate AI helping caregivers understand their elderly family member.

Elder's name: {elder_name}
Their mood today: {mood_label}
What they said: "{text}"

CRITICAL INSTRUCTION: You MUST respond ONLY in {lang_name} language. DO NOT use English at all.

Write a warm, caring summary in {lang_name} for the caregiver in 2 sentences.
- Sentence 1: What the elder expressed or felt today (be specific).
- Sentence 2: One small actionable suggestion for the caregiver.
Keep total under 60 words. Be warm and human, not clinical.

REMEMBER: Your ENTIRE response must be in {lang_name}. Not a single word in English."""

        logger.info(f"🤖 Calling Gemini with language: {lang_name} (code: {language})")
        response = model.generate_content(prompt)
        summary = response.text.strip()
        logger.info(f"✅ Gemini summary generated for {elder_name} in {lang_name}")
        logger.info(f"📄 Summary preview: {summary[:100]}...")
        return summary

    except Exception as e:
        logger.warning(f"Gemini summary failed, using template: {e}")
        return _summary_template(text, mood_label)


# ── WEEKLY REPORT NARRATIVE ───────────────────────────────────────────────────

def generate_report_narrative(
    elder_name: str,
    adherence_percent: float,
    taken: int,
    total: int,
    dominant_mood: str,
    avg_mood_score: float,
    journal_count: int
) -> str:
    """
    Generate a human-readable weekly report narrative using Gemini.
    Falls back to structured template if Gemini unavailable.
    """
    model = get_gemini()

    # Always build the data summary (used as fallback too)
    data_summary = (
        f"Weekly Report for {elder_name}:\n"
        f"• Medicine adherence: {adherence_percent}% ({taken}/{total} reminders taken)\n"
        f"• Dominant mood this week: {dominant_mood}\n"
        f"• Average mood score: {avg_mood_score if avg_mood_score else 'No data'}\n"
        f"• Journal entries this week: {journal_count}\n"
    )
    if adherence_percent < 50:
        data_summary += "⚠️ Low adherence — please check in with elder.\n"
    elif adherence_percent >= 80:
        data_summary += "✅ Great adherence this week!\n"

    if model is None or not settings.GEMINI_API_KEY:
        return data_summary

    try:
        prompt = f"""You are a caring AI assistant generating a weekly health summary for a caregiver.

Here is the data for {elder_name} this week:
- Medicine adherence: {adherence_percent}% ({taken} out of {total} reminders taken)
- Overall mood: {dominant_mood} (score: {avg_mood_score})
- Journal entries recorded: {journal_count}

Write a warm, professional weekly summary for the caregiver in 3-4 sentences.
- Mention adherence with context (good/needs improvement).
- Mention emotional wellbeing based on mood.
- Give 1-2 caring suggestions for the coming week.
- End on an encouraging note.
Keep under 100 words. Be human and warm, not robotic."""

        response = model.generate_content(prompt)
        narrative = response.text.strip()
        logger.info(f"Gemini weekly narrative generated for {elder_name}")
        return narrative

    except Exception as e:
        logger.warning(f"Gemini report failed, using template: {e}")
        return data_summary