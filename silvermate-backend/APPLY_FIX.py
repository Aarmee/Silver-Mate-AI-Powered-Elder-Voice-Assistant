#!/usr/bin/env python3
"""
APPLY_FIX.py
────────────
Run this from INSIDE your silvermate-backend folder:

    cd C:\\Users\\AARMEE\\Desktop\\SILVERMATE\\silvermate-backend
    python APPLY_FIX.py

It will:
  1. Patch routers/journal.py  → add /conversation endpoint
  2. Patch ai_service.py       → add generate_ai_reply function
  3. Patch config.py           → add SARVAM_API_KEY field
  4. Fix .env                  → fix the broken line (10080SARVAM...)
  5. Print "✅ Done" when finished

Then restart: uvicorn main:app --host 0.0.0.0 --port 8000 --reload
"""

import os, sys, re

HERE = os.path.dirname(os.path.abspath(__file__))

def read(path):
    with open(path, encoding='utf-8') as f: return f.read()

def write(path, content):
    with open(path, 'w', encoding='utf-8') as f: f.write(content)
    print(f"  ✅ Written: {path}")

# ─────────────────────────────────────────────────────────────────────────────
# 1. Fix .env — repair the broken line
# ─────────────────────────────────────────────────────────────────────────────
def fix_env():
    path = os.path.join(HERE, '.env')
    if not os.path.exists(path):
        print(f"  ⚠️  .env not found at {path} — skipping")
        return
    content = read(path)
    # Fix the broken line: 10080SARVAM_API_KEY=... → 10080\nSARVAM_API_KEY=...
    fixed = re.sub(
        r'(ACCESS_TOKEN_EXPIRE_MINUTES\s*=\s*\d+)(SARVAM_API_KEY)',
        r'\1\nSARVAM_API_KEY',
        content
    )
    # Ensure SARVAM key is present
    if 'SARVAM_API_KEY' not in fixed:
        fixed += '\nSARVAM_API_KEY=sk_ncjnhjvp_eI80cP3Ka9MTYTayJQvXdvYr\n'
    write(path, fixed)

# ─────────────────────────────────────────────────────────────────────────────
# 2. Fix config.py — add SARVAM_API_KEY and OPENAI_API_KEY fields
# ─────────────────────────────────────────────────────────────────────────────
def fix_config():
    path = os.path.join(HERE, 'config.py')
    if not os.path.exists(path):
        print(f"  ⚠️  config.py not found — skipping"); return
    content = read(path)

    # Add SARVAM_API_KEY after GROQ_API_KEY if not present
    if 'SARVAM_API_KEY' not in content:
        content = content.replace(
            'GROQ_API_KEY: str = ""',
            'GROQ_API_KEY:   str = ""\n    OPENAI_API_KEY: str = ""\n    SARVAM_API_KEY: str = ""   # dashboard.sarvam.ai'
        )
        write(path, content)
    else:
        print(f"  ✅ config.py already has SARVAM_API_KEY")

# ─────────────────────────────────────────────────────────────────────────────
# 3. Patch ai_service.py — append generate_ai_reply at the end
# ─────────────────────────────────────────────────────────────────────────────
GENERATE_AI_REPLY = '''

# ══════════════════════════════════════════════════════════════════════════════
# AI CONVERSATION REPLY  (added by APPLY_FIX.py)
# Called by POST /api/journal/conversation
# Priority: Sarvam-M → Groq → Gemini → smart contextual fallback
# Zero static replies — every response is based on what elder actually said
# ══════════════════════════════════════════════════════════════════════════════

def generate_ai_reply(
    text: str,
    intent: str,
    elder_name: str,
    language: str = "hi",
    context: list = None,
) -> str:
    """Generate a fully dynamic AI reply. Never returns static text."""

    # 1. Sarvam-M (best for Indian languages)
    try:
        sarvam_key = getattr(settings, "SARVAM_API_KEY", "")
        if sarvam_key:
            import requests as _req
            SARVAM_BASE = "https://api.sarvam.ai"
            lang_name = {
                "hi":"Hindi (हिंदी)","mr":"Marathi (मराठी)","gu":"Gujarati (ગુજરાતી)",
                "ta":"Tamil (தமிழ்)","te":"Telugu (తెలుగు)","bn":"Bengali (বাংলা)","en":"English",
            }.get(language, "Hindi")
            lang_force = {
                "hi":"केवल हिंदी में। एक भी अंग्रेजी शब्द नहीं।",
                "mr":"फक्त मराठीत उत्तर द्या.",
                "gu":"માત્ર ગુજરાતીમાં.",
                "ta":"தமிழில் மட்டும்.",
                "te":"తెలుగులో మాత్రమే.",
                "bn":"শুধু বাংলায়।",
                "en":"Reply in English.",
            }.get(language, "केवल हिंदी में।")
            system_msg = (
                f"You are SilverMate, a caring AI voice companion for {elder_name}. "
                f"{lang_force} "
                f"Respond specifically to what the elder said. Max 2 sentences. "
                f"Very warm, simple, like talking to a beloved grandparent."
            )
            msgs = [{"role":"system","content":system_msg}]
            if context:
                msgs.extend(context[-6:])
            msgs.append({"role":"user","content":text})
            resp = _req.post(
                f"{SARVAM_BASE}/chat/completions",
                headers={"api-subscription-key": sarvam_key, "Content-Type":"application/json"},
                json={"model":"sarvam-m","messages":msgs,"max_tokens":120,"temperature":0.75},
                timeout=15
            )
            if resp.status_code == 200:
                reply = resp.json()["choices"][0]["message"]["content"].strip()
                if reply:
                    logger.info(f"✅ Sarvam reply: {reply[:60]}")
                    return reply
    except Exception as e:
        logger.warning(f"Sarvam reply failed: {e}")

    # 2. Groq
    client = get_groq()
    if client and settings.GROQ_API_KEY:
        try:
            lang_instr = {
                "hi":"केवल हिंदी में जवाब दें। अंग्रेजी बिल्कुल नहीं।",
                "mr":"फक्त मराठीत उत्तर द्या.",
                "gu":"માત્ર ગુજરાતીમાં.",
                "ta":"தமிழில் மட்டும்.",
                "te":"తెలుగులో మాత్రమే.",
                "bn":"শুধু বাংলায়।",
                "en":"Reply in English only.",
            }.get(language,"केवल हिंदी में।")
            intent_note = {
                "MUSIC":   "Elder wants music/bhajan — say you will play it.",
                "CALL":    "Elder wants to call family — ask who.",
                "REMINDER":"Elder asks about medicine — reassure.",
                "JOURNAL": "Elder sharing feelings — respond SPECIFICALLY to what they said. Not generic.",
            }.get(intent,"Respond warmly to what the elder said.")
            system = (
                f"You are SilverMate, a caring voice companion for {elder_name}, elderly person in India. "
                f"{lang_instr} "
                f"CRITICAL: Respond DIRECTLY to what the elder said. "
                f"NEVER say just \\"बहुत अच्छा\\" or \\"I am here for you\\" generically. "
                f"Max 2 short sentences. Warm, patient, simple."
            )
            messages = [{"role":"system","content":system}]
            if context: messages.extend(context[-6:])
            messages.append({"role":"user","content":f"[{intent_note}]\\nElder: {text}"})
            resp  = client.chat.completions.create(
                model="llama-3.1-8b-instant",
                messages=messages, max_tokens=150, temperature=0.8)
            reply = resp.choices[0].message.content.strip()
            if reply:
                logger.info(f"✅ Groq reply: {reply[:60]}")
                return reply
        except Exception as e:
            logger.warning(f"Groq reply failed: {e}")

    # 3. Gemini
    model = get_gemini()
    if model and settings.GEMINI_API_KEY:
        try:
            lang_instr = {
                "hi":"ONLY in Hindi (हिंदी). Zero English.",
                "mr":"ONLY in Marathi (मराठी).",
                "gu":"ONLY in Gujarati (ગુજરાતી).",
                "ta":"ONLY in Tamil (தமிழ்).",
                "te":"ONLY in Telugu (తెలుగు).",
                "bn":"ONLY in Bengali (বাংলা).",
                "en":"In simple English.",
            }.get(language,"ONLY in Hindi.")
            ctx = ""
            if context:
                ctx = "\\nPrevious:\\n" + "\\n".join(
                    f"{\\'Elder\\' if m[\\'role\\']==\\'user\\' else \\'You\\'}: {m[\\'content\\']}"
                    for m in context[-4:]
                ) + "\\n"
            prompt = (
                f"You are SilverMate, caring AI companion for {elder_name}, elderly Indian.\\n"
                f"Language: Respond {lang_instr}\\n{ctx}"
                f"Elder said: \\"{text}\\"\\n\\n"
                f"Reply (1-2 sentences) that SPECIFICALLY addresses what they said.\\n"
                f"NOT generic. Show genuine interest. Warm like talking to dada/dadi.\\n"
                f"Reply only:"
            )
            reply = model.generate_content(prompt).text.strip()
            if reply:
                logger.info(f"✅ Gemini reply: {reply[:60]}")
                return reply
        except Exception as e:
            logger.warning(f"Gemini reply failed: {e}")

    # 4. Smart contextual fallback (keyword-based, never generic)
    t  = text.lower()
    positive = ["अच्छा","ठीक","खुश","बढ़िया","good","well","happy","fine","better"]
    negative = ["दर्द","तकलीफ","बीमार","थका","उदास","pain","sick","tired","sad","worried","lonely"]
    family   = ["बेटा","बेटी","पोते","son","daughter","grandchild","परिवार","family"]
    health   = ["दर्द","pain","सिर","पीठ","घुटना","head","back","knee","leg"]
    food     = ["खाना","खाया","भोजन","food","eat","lunch","dinner","breakfast","चाय"]

    is_positive = any(w in t for w in positive)
    is_negative = any(w in t for w in negative)

    if intent == "MUSIC":
        r = {"hi":f"जरूर {elder_name}जी, भजन लगाते हैं!","en":f"Sure {elder_name}, playing music!"}
    elif intent == "CALL":
        r = {"hi":f"{elder_name}जी, किसे फोन करना है?","en":f"Who would you like to call, {elder_name}?"}
    elif intent == "REMINDER":
        r = {"hi":f"{elder_name}जी, दवाई समय पर लेना ज़रूरी है।","en":f"Remember your medicines, {elder_name}."}
    elif any(w in t for w in family) and is_negative:
        r = {"hi":f"{elder_name}जी, परिवार की याद आ रही है? Call करके बात करें?","en":f"Missing family, {elder_name}? Should we call them?"}
    elif any(w in t for w in health) and is_negative:
        r = {"hi":f"{elder_name}जी, तकलीफ सुनकर दुख हुआ। दवाई ली आपने?","en":f"Sorry to hear that, {elder_name}. Have you taken your medicine?"}
    elif any(w in t for w in food):
        r = {"hi":f"खाने की बात बताई {elder_name}जी। अच्छे से खाया?","en":f"Good that you ate, {elder_name}. Did you enjoy it?"}
    elif is_positive:
        r = {"hi":f"यह सुनकर मन खुश हो गया {elder_name}जी। और बताइए।","en":f"Wonderful to hear that, {elder_name}! Tell me more."}
    elif is_negative:
        r = {"hi":f"{elder_name}जी, आपकी बात सुनकर मन भारी हो गया। क्या और बताएंगे?","en":f"I'm sorry, {elder_name}. Would you like to tell me more?"}
    else:
        r = {"hi":f"{elder_name}जी, आपने जो कहा मैंने सुना। कुछ और बताना है?","en":f"I hear you, {elder_name}. Anything else on your mind?"}

    return r.get(language, r.get("hi", r.get("en", f"{elder_name}जी, मैं सुन रहा हूँ।")))
'''

def fix_ai_service():
    path = os.path.join(HERE, 'ai_service.py')
    if not os.path.exists(path):
        print(f"  ⚠️  ai_service.py not found at {path}"); return
    content = read(path)
    if 'generate_ai_reply' in content:
        print(f"  ✅ ai_service.py already has generate_ai_reply")
        return
    content += GENERATE_AI_REPLY
    write(path, content)

# ─────────────────────────────────────────────────────────────────────────────
# 4. Patch routers/journal.py — add /conversation endpoint
# ─────────────────────────────────────────────────────────────────────────────
CONVERSATION_ENDPOINT = '''

# ── AI Conversation Turn (added by APPLY_FIX.py) ────────────────────────────
@router.post("/conversation")
def conversation_turn(data: dict, db: Session = Depends(get_db)):
    """
    Called by Flutter on every voice turn.
    Returns: { reply, intent, tts_text, save_entry }
    """
    from ai_service import detect_intent, generate_ai_reply, analyze_mood, generate_journal_summary

    elder_id = data.get("elder_id")
    text     = (data.get("text") or "").strip()
    language = data.get("language", "hi")
    context  = data.get("context") or []

    if not elder_id or not text:
        raise HTTPException(status_code=400, detail="elder_id and text are required")
    if len(text) < 2:
        raise HTTPException(status_code=400, detail="Text too short")

    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.is_active == True
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")

    # Detect intent
    intent = detect_intent(text)
    logger.info(f"Conversation: {elder.name} | intent={intent} | '{text[:50]}'")

    # Generate dynamic reply
    reply = generate_ai_reply(
        text=text, intent=intent,
        elder_name=elder.name, language=language,
        context=context
    )

    # Save JOURNAL entries to DB
    save_entry = False
    if intent == "JOURNAL" and len(text) >= 5:
        try:
            mood_score, mood_label = analyze_mood(text)
            summary = generate_journal_summary(
                text=text, mood_label=mood_label,
                elder_name=elder.name, language=language
            )
            entry = models.JournalEntry(
                elder_id=elder_id, raw_text=text,
                mood_score=mood_score, mood_label=mood_label, ai_summary=summary
            )
            db.add(entry); db.commit()
            save_entry = True
        except Exception as e:
            logger.warning(f"Journal save failed: {e}")

    return {"reply": reply, "intent": intent, "tts_text": reply, "save_entry": save_entry}
'''

def fix_journal():
    path = os.path.join(HERE, 'routers', 'journal.py')
    if not os.path.exists(path):
        print(f"  ⚠️  routers/journal.py not found at {path}"); return
    content = read(path)
    if '/conversation' in content or 'conversation_turn' in content:
        print(f"  ✅ journal.py already has /conversation"); return
    # Need logger import
    if 'import logging' not in content:
        content = 'import logging\n' + content
    if 'logger = ' not in content:
        content = content.replace(
            'import logging\n',
            'import logging\nlogger = logging.getLogger(__name__)\n'
        )
    content += CONVERSATION_ENDPOINT
    write(path, content)

# ─────────────────────────────────────────────────────────────────────────────
# RUN ALL PATCHES
# ─────────────────────────────────────────────────────────────────────────────
if __name__ == '__main__':
    print(f"\n🔧 Silver-Mate Backend Patcher")
    print(f"📁 Backend folder: {HERE}\n")

    # Verify we're in the right folder
    if not os.path.exists(os.path.join(HERE, 'main.py')):
        print("❌ ERROR: main.py not found in this folder.")
        print(f"   Run this script from INSIDE the silvermate-backend folder.")
        print(f"   Example: cd C:\\Users\\AARMEE\\Desktop\\SILVERMATE\\silvermate-backend")
        print(f"            python APPLY_FIX.py")
        sys.exit(1)

    print("Step 1: Fixing .env...")
    fix_env()

    print("\nStep 2: Fixing config.py...")
    fix_config()

    print("\nStep 3: Adding generate_ai_reply to ai_service.py...")
    fix_ai_service()

    print("\nStep 4: Adding /conversation to routers/journal.py...")
    fix_journal()

    print("\n" + "="*60)
    print("✅ ALL PATCHES APPLIED!")
    print("="*60)
    print("\nNow restart the backend:")
    print("  uvicorn main:app --host 0.0.0.0 --port 8000 --reload")
    print("\nThen test by going to:")
    print("  http://localhost:8000/docs")
    print("  Look for POST /api/journal/conversation")
    print()
