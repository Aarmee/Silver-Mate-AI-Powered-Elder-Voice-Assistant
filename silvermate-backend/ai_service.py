"""
ai_service.py — Silver-Mate AI Layer
Gemini  → Conversation replies (specific to what elder said, correct language)
Groq    → Intent detection (fast, llama-3.1-8b-instant)
Gemini  → Journal summary + weekly report
Transformers → Sentiment analysis (offline)
Rule-based → Fallback for everything
"""

import re
import logging
import urllib.request
import json as _json
from config import settings

logger = logging.getLogger(__name__)

_groq_client        = None
_gemini_model       = None
_sentiment_pipeline = None


def get_groq():
    global _groq_client
    if _groq_client is None:
        try:
            import httpx
            from groq import Groq
            # Older groq versions pass 'proxies' to httpx which no longer accepts it.
            # Create a clean httpx client without proxies to avoid the error.
            http_client = httpx.Client()
            _groq_client = Groq(api_key=settings.GROQ_API_KEY, http_client=http_client)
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
            # Use gemini-1.5-flash — 1500 req/day free tier
            _gemini_model = genai.GenerativeModel("gemini-1.5-flash")
            logger.info("✅ Gemini client initialized (gemini-1.5-flash)")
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
                top_k=1)
            logger.info("✅ Sentiment pipeline loaded")
        except Exception as e:
            logger.warning(f"⚠️ Transformers init failed: {e}")
    return _sentiment_pipeline


# ── CLEAN AI OUTPUT ───────────────────────────────────────────────────────────

def _clean(text: str) -> str:
    """Remove reasoning artifacts from AI output."""
    if not text:
        return ""
    # Remove <think> blocks (reasoning models)
    text = re.sub(r'<think>.*?</think>', '', text, flags=re.DOTALL)
    text = re.sub(r'</?think>', '', text)
    # Remove English reasoning preambles
    text = re.sub(r"^(Okay,?\s*let'?s?\s*see\.?\s*|Sure,?\s*|The user is.*?\n|I understand.*?\n)", '', text, flags=re.IGNORECASE)
    # Remove markdown bold
    text = re.sub(r'\*\*(.*?)\*\*', r'\1', text)
    # Collapse newlines
    text = re.sub(r'\n+', ' ', text)
    return text.strip()


# ── INTENT DETECTION ──────────────────────────────────────────────────────────

def _intent_rules(text: str) -> str:
    t = text.lower()
    if any(w in t for w in ["remind","medicine","tablet","pill","याद","दवाई","दवा",
                             "औषध","ਦਵਾਈ","ওষুধ","மருந்து","మందు","દવા"]):
        return "REMINDER"
    elif any(w in t for w in ["call","phone","dial","daughter","son","बेटी","बेटा",
                               "फोन","कॉल","मुलगी","মেয়ে","ছেলে","அழைக்க","కాల్"]):
        return "CALL"
    elif any(w in t for w in ["play","music","bhajan","song","गाना","भजन","बजाओ",
                               "संगीत","गाणं","பாட்டு","పాట","গান","ਗਾਣਾ"]):
        return "MUSIC"
    else:
        return "JOURNAL"


def detect_intent(text: str) -> str:
    client = get_groq()
    if client is None or not settings.GROQ_API_KEY:
        return _intent_rules(text)
    try:
        response = client.chat.completions.create(
            model="llama-3.1-8b-instant",  # non-reasoning model
            messages=[
                {"role": "system", "content": (
                    "Classify into exactly ONE: REMINDER, CALL, MUSIC, JOURNAL. "
                    "REMINDER=medicine. CALL=phone family. MUSIC=songs. "
                    "JOURNAL=feelings/thoughts. Reply ONLY the single word.")},
                {"role": "user", "content": text}
            ],
            max_tokens=5, temperature=0.0)
        intent = response.choices[0].message.content.strip().upper()
        result = intent if intent in {"REMINDER","CALL","MUSIC","JOURNAL"} else "JOURNAL"
        logger.info(f"Intent: '{text[:30]}' → {result}")
        return result
    except Exception as e:
        logger.warning(f"Groq intent failed: {e}")
        return _intent_rules(text)


# ── AI CONVERSATION REPLY ─────────────────────────────────────────────────────

def generate_ai_reply(
    text: str,
    intent: str,
    elder_name: str,
    language: str = "hi",
    context: list = None,
) -> str:
    """
    Generate a reply that DIRECTLY addresses what the elder actually said.
    Uses Gemini (best), then Groq with explicit model, then smart fallback.
    Never generic. Never in wrong language. Never with reasoning preamble.
    """
    # Language instructions — strict
    lang_names = {
        "hi": "हिंदी", "mr": "मराठी", "gu": "ગુજરાતી",
        "ta": "தமிழ்", "te": "తెలుగు", "bn": "বাংলা", "en": "English",
    }
    lang_name = lang_names.get(language, "हिंदी")

    # Strict language rule
    if language == "en":
        lang_rule = "Reply ONLY in English. No Hindi. No other language."
    else:
        lang_rule = (
            f"Reply ONLY in {lang_name}. "
            f"हिंदी में नहीं। English में नहीं। "
            f"केवल {lang_name} में लिखें। "
            f"Not a single word in English or Hindi."
        )

    # Build conversation context
    ctx_lines = ""
    if context:
        recent = (context or [])[-6:]
        ctx_lines = "\n".join([
            f"{'Elder' if m['role'] == 'user' else 'SilverMate'}: {m['content']}"
            for m in recent
        ])
        if ctx_lines:
            ctx_lines = f"\nRecent conversation:\n{ctx_lines}\n"

    # The key prompt — forces model to respond to specific content
    prompt = f"""You are SilverMate, a caring voice companion for {elder_name}, an elderly person in India.

STRICT RULE: {lang_rule}
DO NOT write in any other language. DO NOT use English words.

{ctx_lines}
The elder just said: "{text}"

Your task:
1. Listen carefully to exactly what {elder_name} said
2. Respond DIRECTLY and SPECIFICALLY to their exact words
3. Show you understood — mention what they said
4. Ask a relevant follow-up question if appropriate
5. Be warm like talking to a beloved grandparent

Examples of BAD responses (never do this):
- "बहुत अच्छा, मैं यहाँ हूँ" (generic, ignores what was said)
- "I understand you." (wrong language + generic)

Example of GOOD response if elder said "मेरे पैर में दर्द है":
- "अरे {elder_name}जी, पैर में दर्द हो रहा है? कब से है यह तकलीफ? दवाई ली आपने?"

Write 1-2 sentences in {lang_name} ONLY, directly responding to: "{text}"
Reply:"""

    # 1. Try Gemini first — most reliable, correct language
    try:
        model = get_gemini()
        if model and settings.GEMINI_API_KEY:
            response = model.generate_content(prompt)
            reply    = _clean(response.text)
            if reply and len(reply) > 5:
                logger.info(f"✅ Gemini reply ({language}): {reply[:70]}")
                return reply
    except Exception as e:
        logger.warning(f"Gemini reply failed: {e}")

    # 2. Try Groq with the initialized client (fixes proxies error)
    if settings.GROQ_API_KEY:
        try:
            client = get_groq()
            if client:
                messages = [
                    {"role": "system", "content": (
                        f"You are SilverMate for {elder_name}. "
                        f"{lang_rule} "
                        f"Max 2 sentences. Warm. "
                        f"Respond SPECIFICALLY to what the elder said. "
                        f"No reasoning. No preamble. Start your reply directly."
                    )},
                    {"role": "user", "content": f'Elder said: "{text}"\nReply in {lang_name}:'}
                ]
                response = client.chat.completions.create(
                    model="llama-3.1-8b-instant",
                    messages=messages,
                    max_tokens=150,
                    temperature=0.7,
                )
                reply = _clean(response.choices[0].message.content)
                if reply and len(reply) > 5:
                    logger.info(f"✅ Groq reply ({language}): {reply[:70]}")
                    return reply
        except Exception as e:
            logger.warning(f"Groq reply failed: {e}")

    # 3. Smart fallback — keyword-based, contextual, correct language
    return _smart_fallback(text, intent, elder_name, language)


def _smart_fallback(text: str, intent: str, name: str, lang: str) -> str:
    """Context-aware fallback. Reads keywords and responds specifically."""
    t = text.lower()

    # Intent-based responses
    if intent == "MUSIC":
        return {
            "hi": f"{name}जी, आपके लिए भजन लगा रहे हैं! 🎵",
            "mr": f"{name}, तुमच्यासाठी भजन लावतो!",
            "gu": f"{name}, તમારા માટે ભજન ચાલુ કરું છું!",
            "ta": f"{name}, உங்களுக்காக பாடல் போடுகிறேன்!",
            "te": f"{name}, మీకోసం పాట వేస్తున్నాను!",
            "bn": f"{name}, আপনার জন্য গান চালাচ্ছি!",
            "en": f"Playing music for you, {name}! 🎵",
        }.get(lang, f"{name}जी, भजन लगा रहे हैं!")

    if intent == "CALL":
        return {
            "hi": f"{name}जी, किसे फोन करना चाहते हैं?",
            "mr": f"{name}, कोणाला फोन करायचा आहे?",
            "gu": f"{name}, કોને ફોન કરવો છે?",
            "ta": f"{name}, யாரை அழைக்கணும்?",
            "te": f"{name}, ఎవరికి కాల్ చేయాలి?",
            "bn": f"{name}, কাকে ফোন করবেন?",
            "en": f"Who would you like to call, {name}?",
        }.get(lang, f"{name}जी, किसे फोन करना है?")

    if intent == "REMINDER":
        return {
            "hi": f"{name}जी, दवाई समय पर लेना बहुत ज़रूरी है।",
            "mr": f"{name}, वेळेवर औषध घेणे फार महत्त्वाचे आहे.",
            "gu": f"{name}, સમયસર દવા લેવી ખૂબ જ જરૂરી છે.",
            "ta": f"{name}, சரியான நேரத்தில் மருந்து எடுங்கள்.",
            "te": f"{name}, సమయానికి మందు తీసుకోవడం చాలా ముఖ్యం.",
            "bn": f"{name}, সময়মতো ওষুধ খাওয়া অত্যন্ত জরুরি।",
            "en": f"Please take your medicine on time, {name}.",
        }.get(lang, f"{name}जी, दवाई लें।")

    # JOURNAL — detect what specifically was said
    pain    = any(w in t for w in ["दर्द","pain","तकलीफ","ache","hurt","सिर","पीठ","घुटना","पैर","head","back","knee","leg","ব্যথা","నొప్పి","வலி"])
    lonely  = any(w in t for w in ["अकेला","lonely","alone","अकेली","एकटा","alnız","தனிமை","ఒంటరి","একা"])
    family  = any(w in t for w in ["बेटा","बेटी","पोता","पोती","son","daughter","grandchild","परिवार","family","मुलगा","মেয়ে","ছেলে"])
    food    = any(w in t for w in ["खाना","खाया","भूख","food","eat","hungry","lunch","dinner","breakfast","जेवण","ভাত","అన్నం","சாப்பாடு"])
    sleep   = any(w in t for w in ["नींद","सोया","जागा","sleep","awake","रात","night","जाग","ঘুম","నిద్ర","தூக்கம்"])
    happy   = any(w in t for w in ["अच्छा","खुश","ठीक","good","happy","well","fine","better","मजेत","ভালো","బాగా","நல்லா"])
    sad     = any(w in t for w in ["दुखी","उदास","रोना","sad","cry","upset","worry","tension","तनाव","দুঃখ","దుఃఖం","சோர்வு"])
    tired   = any(w in t for w in ["थका","tired","थकान","exhausted","weak","कमज़ोर","ক্লান্ত","అలసట","களைப்பு"])
    weather = any(w in t for w in ["गर्मी","ठंड","बारिश","hot","cold","rain","मौसम","weather","ছদ্দর","వేడి","வெயில்"])

    if pain:
        r = {
            "hi": f"{name}जी, दर्द हो रहा है यह सुनकर मन दुखी हुआ। कहाँ दर्द है? दवाई ली?",
            "mr": f"{name}, दुखणे आहे हे ऐकून मला वाईट वाटले. कुठे दुखतंय? औषध घेतलं का?",
            "gu": f"{name}, દુઃખ/દર્દ છે? ક્યાં દર્દ થાય છે? દવા લીધી?",
            "ta": f"{name}, வலி இருக்கா? எங்க வலிக்குது? மருந்து சாப்பிட்டீங்களா?",
            "te": f"{name}, నొప్పిగా ఉందా? ఎక్కడ నొప్పి? మందు తీసుకున్నారా?",
            "bn": f"{name}, ব্যথা হচ্ছে? কোথায় ব্যথা? ওষুধ খেয়েছেন?",
            "en": f"I'm sorry you're in pain, {name}. Where does it hurt? Have you taken your medicine?",
        }
    elif lonely:
        r = {
            "hi": f"{name}जी, अकेलापन बहुत तकलीफदेह होता है। क्या परिवार से बात करना चाहेंगे?",
            "mr": f"{name}, एकटेपणा खूप कठीण असतो. कुटुंबाशी बोलायचे आहे का?",
            "gu": f"{name}, એકલાપણું ઘણું કષ્ટ આપે છે. પરિવાર સાથે વાત કરવી છે?",
            "ta": f"{name}, தனிமை மிகவும் கஷ்டமானது. குடும்பத்தினரிடம் பேசணுமா?",
            "te": f"{name}, ఒంటరిగా ఉండటం చాలా కష్టం. కుటుంబంతో మాట్లాడాలా?",
            "bn": f"{name}, একাকীত্ব অনেক কষ্টের। পরিবারের সাথে কথা বলবেন?",
            "en": f"Loneliness is hard, {name}. Would you like to call your family?",
        }
    elif family and not lonely:
        r = {
            "hi": f"{name}जी, परिवार की बात बताई! आज उनसे बात हुई?",
            "mr": f"{name}, कुटुंबाबद्दल सांगितले! आज त्यांच्याशी बोललात का?",
            "gu": f"{name}, પરિવારની વાત કરી! આજે એમની સાથે વાત કરી?",
            "ta": f"{name}, குடும்பத்தைப் பத்தி சொன்னீங்க! இன்னைக்கு பேசினீங்களா?",
            "te": f"{name}, కుటుంబం గురించి చెప్పారు! ఈరోజు వారితో మాట్లాడారా?",
            "bn": f"{name}, পরিবারের কথা বললেন! আজ তাদের সাথে কথা হলো?",
            "en": f"You mentioned your family, {name}! Did you speak with them today?",
        }
    elif food:
        r = {
            "hi": f"{name}जी, खाने की बात बताई। अच्छे से खाना खाया? क्या खाया?",
            "mr": f"{name}, जेवणाबद्दल सांगितले. चांगले जेवलात का? काय खाल्लं?",
            "gu": f"{name}, ભોજનની વાત કરી. સારી રીતે ખાધું? શું ખાધું?",
            "ta": f"{name}, சாப்பாட்டைப் பத்தி சொன்னீங்க. நல்லா சாப்பிட்டீங்களா?",
            "te": f"{name}, భోజనం గురించి చెప్పారు. బాగా తిన్నారా? ఏం తిన్నారు?",
            "bn": f"{name}, খাওয়ার কথা বললেন। ভালো করে খেয়েছেন? কী খেয়েছেন?",
            "en": f"You mentioned food, {name}. Did you eat well? What did you have?",
        }
    elif sleep:
        r = {
            "hi": f"{name}जी, नींद की बात बताई। रात को अच्छी नींद आई?",
            "mr": f"{name}, झोपेबद्दल सांगितले. रात्री चांगली झोप झाली का?",
            "gu": f"{name}, ઊંઘ વિશે વાત કરી. રાત્રે સારી ઊંઘ આવી?",
            "ta": f"{name}, தூக்கத்தைப் பத்தி சொன்னீங்க. நேத்து நல்லா தூங்கினீங்களா?",
            "te": f"{name}, నిద్ర గురించి చెప్పారు. రాత్రి బాగా నిద్రపోయారా?",
            "bn": f"{name}, ঘুমের কথা বললেন। রাতে ভালো ঘুম হলো?",
            "en": f"You mentioned sleep, {name}. Did you sleep well last night?",
        }
    elif tired:
        r = {
            "hi": f"{name}जी, थकान हो रही है। थोड़ा आराम कीजिए। पानी पिया?",
            "mr": f"{name}, थकवा आला आहे. थोडी विश्रांती घ्या. पाणी प्यालात का?",
            "gu": f"{name}, થાક લાગ્યો છે. થોડો આરામ કરો. પાણી પીધું?",
            "ta": f"{name}, களைப்பா இருக்கீங்க. கொஞ்சம் ரெஸ்ட் எடுங்க. தண்ணீர் குடிச்சீங்களா?",
            "te": f"{name}, అలసట గా ఉందా. కొంచెం విశ్రాంతి తీసుకోండి. నీళ్ళు తాగారా?",
            "bn": f"{name}, ক্লান্ত বোধ করছেন। একটু বিশ্রাম নিন। জল খেয়েছেন?",
            "en": f"You sound tired, {name}. Please rest. Have you had some water?",
        }
    elif weather:
        r = {
            "hi": f"{name}जी, मौसम की बात बताई। इस मौसम में अपना ख्याल रखिए।",
            "mr": f"{name}, हवामानाबद्दल सांगितले. या मोसमात काळजी घ्या.",
            "gu": f"{name}, હવામાન વિશે વાત કરી. આ ઋતુમાં ખ્યાલ રાખો.",
            "ta": f"{name}, வானிலையைப் பத்தி சொன்னீங்க. இந்த வெப்பத்தில் கவலிக்காதீங்க.",
            "te": f"{name}, వాతావరణం గురించి చెప్పారు. ఈ వేసవిలో జాగ్రత్తగా ఉండండి.",
            "bn": f"{name}, আবহাওয়ার কথা বললেন। এই আবহাওয়ায় নিজের যত্ন নিন।",
            "en": f"Thanks for telling me about the weather, {name}. Please take care of yourself.",
        }
    elif happy:
        r = {
            "hi": f"यह सुनकर मन बहुत खुश हुआ {name}जी! क्या हुआ आज कुछ खास?",
            "mr": f"हे ऐकून खूप आनंद झाला {name}! आज काही विशेष घडलं का?",
            "gu": f"આ સાંભળી ઘણો આનંદ થયો {name}! આજે કંઈ ખાસ થયું?",
            "ta": f"கேட்கவே சந்தோஷமாகுது {name}! இன்னைக்கு என்னா நடந்துச்சு?",
            "te": f"చాలా సంతోషంగా ఉంది {name}! ఈరోజు ఏదైనా ప్రత్యేకంగా జరిగిందా?",
            "bn": f"শুনে খুব ভালো লাগলো {name}! আজ কিছু বিশেষ হলো?",
            "en": f"That makes me so happy, {name}! Did something special happen today?",
        }
    elif sad:
        r = {
            "hi": f"{name}जी, आपकी बात सुनकर मन भारी हुआ। क्या हुआ? मुझे बताइए।",
            "mr": f"{name}, तुमची बात ऐकून मन जड झालं. काय झालं? मला सांगा.",
            "gu": f"{name}, સાંભળીને મન ભારે થઈ ગયું. શું થયું? મને કહો.",
            "ta": f"{name}, கேட்டு மனசு கஷ்டமாகுது. என்னாச்சு? என்கிட்ட சொல்லுங்க.",
            "te": f"{name}, విన్నందుకు మనసు బాధగా ఉంది. ఏం జరిగింది? నాకు చెప్పండి.",
            "bn": f"{name}, শুনে মনটা ভারী হয়ে গেল। কী হলো? আমাকে বলুন।",
            "en": f"I'm sorry to hear that, {name}. What happened? Please tell me.",
        }
    else:
        # Generic but still language-correct and asks follow-up
        r = {
            "hi": f"{name}जी, आपने जो कहा वो ध्यान से सुना। और कुछ बताना चाहेंगे?",
            "mr": f"{name}, तुम्ही जे सांगितले ते नीट ऐकले. आणखी काही सांगायचे आहे का?",
            "gu": f"{name}, તમે જે કહ્યું તે ધ્યાનથી સાંભળ્યું. બીજું કંઈ કહેવું છે?",
            "ta": f"{name}, நீங்கள் சொன்னதை கவனமாக கேட்டேன். இன்னும் சொல்ல வேண்டுமா?",
            "te": f"{name}, మీరు చెప్పింది శ్రద్ధగా విన్నాను. ఇంకేమైనా చెప్పాలా?",
            "bn": f"{name}, আপনি যা বললেন মনোযোগ দিয়ে শুনলাম। আর কিছু বলবেন?",
            "en": f"I heard you, {name}. Is there anything else you'd like to share?",
        }

    return r.get(lang, r.get("en", f"{name}जी, मैं सुन रहा हूँ।"))


# ── MOOD ANALYSIS ─────────────────────────────────────────────────────────────

def _mood_rules(text: str) -> tuple:
    t = text.lower()
    positive = ["happy","good","great","wonderful","joy","love","blessed","thankful",
                "fine","well","better","nice","smile","peaceful",
                "खुश","अच्छा","ठीक","सुखी","प्रसन्न","बढ़िया"]
    negative = ["sad","pain","hurt","lonely","tired","weak","sick","miss","worry",
                "anxious","bad","afraid","angry","cry",
                "दर्द","अकेला","थका","बीमार","दुखी","चिंता","डर","रोना"]
    pos   = sum(1 for w in positive if w in t)
    neg   = sum(1 for w in negative if w in t)
    total = pos + neg
    if total == 0: return 0.0, "neutral"
    score = (pos - neg) / total
    if score > 0.3:    return round(score, 2), "happy"
    elif score < -0.3: return round(score, 2), "sad"
    elif neg > 0:      return round(score, 2), "anxious"
    else:              return 0.0, "neutral"


def analyze_mood(text: str) -> tuple:
    """
    Analyze mood from text in any language.
    Uses Gemini for non-English text (more accurate for Indian languages).
    Falls back to Transformers for English, then rule-based.
    """
    # Detect if text is likely non-English (contains non-ASCII chars = Indian language)
    is_non_english = any(ord(c) > 127 for c in text)

    if is_non_english:
        # Use Gemini for Indian language mood detection
        try:
            model = get_gemini()
            if model and settings.GEMINI_API_KEY:
                prompt = f"""Analyze the emotional mood of this text written in an Indian language.
Text: "{text}"

Classify the mood as exactly ONE of: happy, sad, anxious, neutral
Also give a score from -1.0 (very negative) to 1.0 (very positive).

Reply in this exact format only:
MOOD: <mood>
SCORE: <score>"""
                response = model.generate_content(prompt)
                lines = response.text.strip().split('\n')
                mood_line  = next((l for l in lines if l.startswith('MOOD:')),  None)
                score_line = next((l for l in lines if l.startswith('SCORE:')), None)
                if mood_line and score_line:
                    mood  = mood_line.split(':')[1].strip().lower()
                    score = float(score_line.split(':')[1].strip())
                    if mood in {'happy', 'sad', 'anxious', 'neutral'}:
                        logger.info(f"✅ Gemini mood: {mood} ({score}) for: {text[:40]}")
                        return round(score, 2), mood
        except Exception as e:
            logger.warning(f"Gemini mood failed: {e}")
        # Fall through to rule-based
        return _mood_rules(text)

    # English text — try Transformers first
    pipe = get_sentiment_pipeline()
    if pipe is None:
        return _mood_rules(text)
    try:
        result = pipe(text[:512])[0]
        if isinstance(result, list): result = result[0]
        label = result["label"].lower()
        score = result["score"]
        if "positive" in label:   return round(score, 2),  "happy"
        elif "negative" in label: return round(-score, 2), "sad"
        else:                     return 0.0, "neutral"
    except Exception as e:
        logger.warning(f"Transformers mood failed: {e}")
        return _mood_rules(text)


# ── JOURNAL SUMMARY ───────────────────────────────────────────────────────────

def _summary_template(text: str, mood_label: str) -> str:
    phrases = {
        "happy":   "Elder appears to be in good spirits today.",
        "sad":     "Elder expressed some sadness or loneliness today.",
        "anxious": "Elder seems worried or uncomfortable today.",
        "neutral": "Elder's mood appears stable and neutral today."
    }
    base    = phrases.get(mood_label, "Elder shared their thoughts today.")
    excerpt = text[:80] + "..." if len(text) > 80 else text
    return f'{base} They said: "{excerpt}"'


def generate_journal_summary(
    text: str, mood_label: str,
    elder_name: str = "the elder",
    language: str   = "en"
) -> str:
    model = get_gemini()
    if model is None or not settings.GEMINI_API_KEY:
        return _summary_template(text, mood_label)
    try:
        prompt = (
            f"You are a compassionate AI helping caregivers.\n"
            f"Elder: {elder_name} | Mood: {mood_label}\n"
            f'Said: "{text}"\n\n'
            f"Write a warm 2-sentence summary for the caregiver. "
            f"Be specific about what they expressed. Under 60 words."
        )
        reply = model.generate_content(prompt).text.strip()
        logger.info(f"Gemini summary generated for {elder_name}")
        return reply
    except Exception as e:
        logger.warning(f"Gemini summary failed: {e}")
        return _summary_template(text, mood_label)


# ── WEEKLY REPORT ─────────────────────────────────────────────────────────────

def generate_report_narrative(
    elder_name: str, adherence_percent: float,
    taken: int, total: int,
    dominant_mood: str, avg_mood_score: float,
    journal_count: int
) -> str:
    model    = get_gemini()
    fallback = (
        f"Weekly Report for {elder_name}:\n"
        f"• Medicine adherence: {adherence_percent}% ({taken}/{total})\n"
        f"• Mood: {dominant_mood} (avg {avg_mood_score})\n"
        f"• Journal entries: {journal_count}\n"
    )
    if adherence_percent < 50:    fallback += "⚠️ Low adherence.\n"
    elif adherence_percent >= 80: fallback += "✅ Great adherence!\n"
    if model is None or not settings.GEMINI_API_KEY:
        return fallback
    try:
        prompt = (
            f"Weekly health summary for caregiver. Elder: {elder_name}.\n"
            f"Adherence: {adherence_percent}% ({taken}/{total}). "
            f"Mood: {dominant_mood} (avg {avg_mood_score}). Sessions: {journal_count}.\n"
            f"3-4 warm sentences. Specific suggestions. Under 100 words."
        )
        return model.generate_content(prompt).text.strip()
    except Exception as e:
        logger.warning(f"Gemini report failed: {e}")
        return fallback
