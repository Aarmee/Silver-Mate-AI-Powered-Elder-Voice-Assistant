"""
ai_service.py — Silver-Mate AI Layer
Groq   → Intent detection (fast, real-time)
Gemini → Journal summary + weekly report (quality, multilingual)
Transformers → Local sentiment analysis (offline)
Rule-based → Fallback for everything
"""

import logging
from config import settings

logger = logging.getLogger(__name__)

_groq_client        = None
_gemini_model       = None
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
            _gemini_model = genai.GenerativeModel("gemini-1.5-flash")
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
    t = text.lower()
    if any(w in t for w in ["remind", "medicine", "tablet", "pill", "याद", "दवाई", "દવા", "மருந்து", "మందు"]):
        return "REMINDER"
    elif any(w in t for w in ["call", "phone", "dial", "daughter", "son", "बेटी", "बेटा", "फोन", "દીકરી", "ফোন"]):
        return "CALL"
    elif any(w in t for w in ["play", "music", "bhajan", "song", "गाना", "भजन", "ગીત", "பாட்டு"]):
        return "MUSIC"
    else:
        return "JOURNAL"


def detect_intent(text: str) -> str:
    client = get_groq()
    if client is None or not settings.GROQ_API_KEY:
        return _intent_rules(text)
    try:
        response = client.chat.completions.create(
            model="llama-3.1-8b-instant",
            messages=[
                {
                    "role": "system",
                    "content": (
                        "You are an intent classifier for a voice assistant for elderly Indian people. "
                        "The user may speak in Hindi, Gujarati, Marathi, Tamil, Telugu, Bengali, or English. "
                        "Classify into exactly ONE: REMINDER, CALL, MUSIC, or JOURNAL. "
                        "Reply with ONLY that one word."
                    )
                },
                {"role": "user", "content": text}
            ],
            max_tokens=5,
            temperature=0.0
        )
        intent = response.choices[0].message.content.strip().upper()
        return intent if intent in {"REMINDER", "CALL", "MUSIC", "JOURNAL"} else "JOURNAL"
    except Exception as e:
        logger.warning(f"Groq intent failed: {e}")
        return _intent_rules(text)


# ── MOOD ANALYSIS ─────────────────────────────────────────────────────────────

def _mood_rules(text: str) -> tuple:
    t = text.lower()
    positive = ["happy", "good", "great", "joy", "love", "blessed", "fine", "well", "nice", "smile",
                "खुश", "अच्छा", "ठीक", "सुखी", "ખુશ", "સારું", "ઠીક", "மகிழ்ச்சி", "బాగు"]
    negative = ["sad", "pain", "lonely", "tired", "sick", "worry", "bad", "afraid", "cry",
                "दर्द", "अकेला", "थका", "बीमार", "दुखी", "ચિંता", "દુઃખ", "வலி", "బాధ"]
    pos = sum(1 for w in positive if w in t)
    neg = sum(1 for w in negative if w in t)
    total = pos + neg
    if total == 0:
        return 0.0, "neutral"
    score = (pos - neg) / total
    if score > 0.3:    label = "happy"
    elif score < -0.3: label = "sad"
    elif neg > 0:      label = "anxious"
    else:              label = "neutral"
    return round(score, 2), label


def analyze_mood(text: str) -> tuple:
    pipe = get_sentiment_pipeline()
    if pipe is None:
        return _mood_rules(text)
    try:
        result = pipe(text[:512])[0]
        if isinstance(result, list):
            result = result[0]
        label_raw = result["label"].lower()
        score     = result["score"]
        if "positive" in label_raw:   return round(score, 2),  "happy"
        elif "negative" in label_raw: return round(-score, 2), "sad"
        else:                         return 0.0, "neutral"
    except Exception as e:
        logger.warning(f"Transformers mood failed: {e}")
        return _mood_rules(text)


# ── JOURNAL SUMMARY ───────────────────────────────────────────────────────────
# Each language gets its own native-script prompt so Gemini NEVER defaults to English.

def _summary_template(text: str, mood_label: str) -> str:
    phrases = {
        "happy":   "Elder appears to be in good spirits today.",
        "sad":     "Elder expressed some sadness or loneliness today.",
        "anxious": "Elder seems worried or uncomfortable today.",
        "neutral": "Elder's mood appears stable today."
    }
    base    = phrases.get(mood_label, "Elder shared their thoughts today.")
    excerpt = text[:80] + "..." if len(text) > 80 else text
    return f'{base} They said: "{excerpt}"'


def generate_journal_summary(text: str, mood_label: str,
                              elder_name: str = "the elder",
                              language: str = "en") -> str:
    """
    Generate a warm journal summary via Gemini in the elder's language.
    Every language has a native-script prompt so Gemini cannot default to English.
    """
    model = get_gemini()
    if model is None or not settings.GEMINI_API_KEY:
        return _summary_template(text, mood_label)

    # ── Native-script prompts ─────────────────────────────────────────────────
    if language == "hi":
        prompt = f"""आप एक दयालु AI हैं।
बुजुर्ग का नाम: {elder_name}
मूड: {mood_label}
उन्होंने कहा: "{text}"

देखभाल करने वाले के लिए हिंदी में 2 वाक्यों में गर्म सारांश लिखें।
पूरा जवाब केवल हिंदी में। अंग्रेजी का एक भी शब्द नहीं।"""

    elif language == "gu":
        prompt = f"""તમે એક દયાળુ AI છો.
વૃદ્ધ વ્યક્તિનું નામ: {elder_name}
મૂડ: {mood_label}
તેઓએ કહ્યું: "{text}"

સંભાળ રાખનાર માટે ગુજરાતીમાં 2 વાક્યોમાં ઉષ્મા ભરેલો સારાંશ લખો.
સંપૂર્ણ જવાબ ફક્ત ગુજરાતીમાં. અંગ્રેજીનો એક પણ શબ્દ નહીં."""

    elif language == "mr":
        prompt = f"""तुम्ही एक दयाळू AI आहात.
वृद्ध व्यक्तीचे नाव: {elder_name}
मूड: {mood_label}
त्यांनी सांगितले: "{text}"

काळजी घेणाऱ्यासाठी मराठीत 2 वाक्यांत उबदार सारांश लिहा.
संपूर्ण उत्तर फक्त मराठीत. इंग्रजीचा एकही शब्द नाही."""

    elif language == "ta":
        prompt = f"""நீங்கள் ஒரு இரக்கமுள்ள AI.
முதியவரின் பெயர்: {elder_name}
மனநிலை: {mood_label}
அவர்கள் சொன்னார்கள்: "{text}"

பராமரிப்பாளருக்கு தமிழில் 2 வாக்கியங்களில் அன்பான சுருக்கம் எழுதுங்கள்.
முழு பதிலும் தமிழில் மட்டுமே. ஆங்கிலம் இல்லை."""

    elif language == "te":
        prompt = f"""మీరు ఒక దయగల AI.
వృద్ధుల పేరు: {elder_name}
మూడ్: {mood_label}
వారు చెప్పారు: "{text}"

సంరక్షకుడికి తెలుగులో 2 వాక్యాలలో వెచ్చని సారాంశం రాయండి.
మొత్తం సమాధానం తెలుగులో మాత్రమే. ఇంగ్లీష్ వద్దు."""

    elif language == "bn":
        prompt = f"""আপনি একজন সহানুভূতিশীল AI।
বয়স্ক ব্যক্তির নাম: {elder_name}
মেজাজ: {mood_label}
তারা বলেছেন: "{text}"

পরিচর্যাকারীর জন্য বাংলায় ২টি বাক্যে উষ্ণ সারসংক্ষেপ লিখুন।
সম্পূর্ণ উত্তর শুধুমাত্র বাংলায়। ইংরেজি একটি শব্দও নয়।"""

    else:  # English
        prompt = f"""You are a compassionate AI helping caregivers understand their elderly family member.
Elder's name: {elder_name}
Mood: {mood_label}
What they said: "{text}"

Write a warm 2-sentence summary in English for the caregiver.
Sentence 1: what the elder felt/expressed. Sentence 2: one actionable suggestion.
Max 60 words."""

    try:
        logger.info(f"🤖 Gemini summary: elder={elder_name}, lang={language}")
        response = model.generate_content(prompt)
        summary  = response.text.strip()
        logger.info(f"✅ Summary: {summary[:80]}...")
        return summary
    except Exception as e:
        logger.warning(f"Gemini summary failed: {e}")
        return _summary_template(text, mood_label)


# ── CONVERSATIONAL REPLY ──────────────────────────────────────────────────────
# For multi-turn journal conversations — elder speaks, AI responds warmly,
# elder speaks again. History is passed from Flutter.

def generate_conversation_reply(
    user_message: str,
    history: list,          # [{"role": "user"|"model", "parts": "text"}, ...]
    elder_name: str,
    language: str = "en"
) -> str:
    """
    Generate a warm conversational reply in the elder's language.
    history = previous turns so Gemini has context.
    """
    model = get_gemini()
    if model is None or not settings.GEMINI_API_KEY:
        return _simple_reply(user_message, language)

    lang_instruction = {
        "hi": "हिंदी में जवाब दें। अंग्रेजी बिल्कुल नहीं।",
        "gu": "ગુજરાતીમાં જવાબ આપો. અંગ્રેજી બિલ્કુલ નહીં.",
        "mr": "मराठीत उत्तर द्या. इंग्रजी अजिबात नाही.",
        "ta": "தமிழில் பதில் சொல்லுங்கள். ஆங்கிலம் வேண்டாம்.",
        "te": "తెలుగులో సమాధానం ఇవ్వండి. ఇంగ్లీష్ వద్దు.",
        "bn": "বাংলায় উত্তর দিন। ইংরেজি একদম নয়।",
        "en": "Reply in English.",
    }.get(language, "Reply in English.")

    system_msg = (
        f"You are a warm, caring voice companion for an elderly person named {elder_name}. "
        f"You speak like a gentle friend, not a medical system. "
        f"Keep replies SHORT — 2-3 sentences max. Ask one follow-up question to keep them talking. "
        f"IMPORTANT: {lang_instruction}"
    )

    # Build Gemini chat history
    try:
        chat = model.start_chat(history=history)
        # Prepend system instruction as first user turn if history is empty
        if not history:
            full_msg = f"[{system_msg}]\n\n{elder_name} says: {user_message}"
        else:
            full_msg = user_message

        response = chat.send_message(full_msg)
        reply    = response.text.strip()
        logger.info(f"✅ Conversation reply for {elder_name} ({language}): {reply[:60]}...")
        return reply
    except Exception as e:
        logger.warning(f"Gemini conversation failed: {e}")
        return _simple_reply(user_message, language)


def _simple_reply(text: str, language: str) -> str:
    """Offline fallback reply."""
    replies = {
        "hi": "मैं समझता हूँ। आप बहुत अच्छा कर रहे हैं। क्या आप और बताना चाहेंगे?",
        "gu": "હું સમજું છું. તમે ઘણું સારું કરી રહ્યા છો. શું તમે વધુ કહેવા માગો છો?",
        "mr": "मला समजले. तुम्ही खूप चांगले करत आहात. तुम्हाला आणखी सांगायचे आहे का?",
        "ta": "நான் புரிந்துகொள்கிறேன். நீங்கள் மிகவும் நன்றாக இருக்கிறீர்கள். இன்னும் சொல்ல விரும்புகிறீர்களா?",
        "te": "నాకు అర్థమైంది. మీరు చాలా బాగున్నారు. మీరు ఇంకా చెప్పాలనుకుంటున్నారా?",
        "bn": "আমি বুঝতে পেরেছি। আপনি খুব ভালো করছেন। আরো বলতে চান?",
    }
    return replies.get(language, "I understand. Thank you for sharing. Would you like to tell me more?")


# ── WEEKLY REPORT ─────────────────────────────────────────────────────────────

def generate_report_narrative(elder_name, adherence_percent, taken,
                               total, dominant_mood, avg_mood_score,
                               journal_count) -> str:
    model = get_gemini()
    data_summary = (
        f"Weekly Report for {elder_name}:\n"
        f"• Medicine adherence: {adherence_percent}% ({taken}/{total})\n"
        f"• Dominant mood: {dominant_mood}\n"
        f"• Journal entries: {journal_count}\n"
    )
    if adherence_percent < 50:
        data_summary += "⚠️ Low adherence — please check in.\n"
    elif adherence_percent >= 80:
        data_summary += "✅ Great adherence this week!\n"

    if model is None or not settings.GEMINI_API_KEY:
        return data_summary

    try:
        prompt = f"""Weekly health summary for caregiver:
Elder: {elder_name}
Adherence: {adherence_percent}% ({taken}/{total} reminders taken)
Mood: {dominant_mood} (avg score: {avg_mood_score})
Journal entries: {journal_count}

Write a warm 3-sentence English summary for the caregiver.
Mention adherence, emotional wellbeing, and 1 suggestion. Under 80 words."""
        response = model.generate_content(prompt)
        return response.text.strip()
    except Exception as e:
        logger.warning(f"Gemini report failed: {e}")
        return data_summary