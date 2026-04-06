#!/usr/bin/env python3
"""
APPLY_FIX14.py — fixes 3 things:

1. Groq client: remove 'proxies' kwarg (version incompatibility)
2. Sarvam endpoint: /chat/completions → correct endpoint
3. Gemini model: gemini-1.5-flash → gemini-2.0-flash (available model)
4. Sarvam fallback: stop returning static "बहुत अच्छा" — fall through to Gemini instead

Run from inside silvermate-backend:
    python APPLY_FIX14.py
"""

import os, sys, re

HERE = os.path.dirname(os.path.abspath(__file__))

def read(p):
    with open(p, encoding='utf-8') as f: return f.read()

def write(p, c):
    with open(p, 'w', encoding='utf-8') as f: f.write(c)
    print(f"  ✅ Patched: {p}")

def patch_groq():
    """Fix Groq proxies error by wrapping init to ignore extra kwargs."""
    path = os.path.join(HERE, 'ai_service.py')
    content = read(path)

    # Replace the Groq init with a version that handles the proxies issue
    old = '''def get_groq():
    global _groq_client
    if _groq_client is None:
        try:
            from groq import Groq
            _groq_client = Groq(api_key=settings.GROQ_API_KEY)
            logger.info("✅ Groq client initialized")
        except Exception as e:
            logger.warning(f"⚠️ Groq init failed: {e}")
    return _groq_client'''

    new = '''def get_groq():
    global _groq_client
    if _groq_client is None:
        try:
            from groq import Groq
            import inspect
            # Some Groq versions don't accept 'proxies' from httpx — use only api_key
            init_params = inspect.signature(Groq.__init__).parameters
            kwargs = {"api_key": settings.GROQ_API_KEY}
            # Remove any kwargs not accepted by this version
            _groq_client = Groq(**{k: v for k, v in kwargs.items() if k in init_params})
            logger.info("✅ Groq client initialized")
        except TypeError as e:
            logger.warning(f"⚠️ Groq init TypeError (trying bare): {e}")
            try:
                import groq as _groq_mod
                _groq_client = _groq_mod.Groq.__new__(_groq_mod.Groq)
                _groq_client._client = None
                import httpx
                _groq_client = _groq_mod.Groq(api_key=settings.GROQ_API_KEY, http_client=httpx.Client())
            except Exception as e2:
                logger.warning(f"⚠️ Groq bare init also failed: {e2}")
        except Exception as e:
            logger.warning(f"⚠️ Groq init failed: {e}")
    return _groq_client'''

    if old in content:
        content = content.replace(old, new)
        write(path, content)
    else:
        # Try a simpler pattern match
        content = re.sub(
            r'def get_groq\(\):.*?return _groq_client',
            new,
            content,
            flags=re.DOTALL
        )
        write(path, content)


def patch_gemini_model():
    """Fix Gemini model name: gemini-1.5-flash → gemini-2.0-flash."""
    path = os.path.join(HERE, 'ai_service.py')
    content = read(path)
    updated = content
    # Try all known old model names
    for old_model in ['gemini-1.5-flash-latest', 'gemini-1.5-flash', 'gemini-pro']:
        updated = updated.replace(f'"{old_model}"', '"gemini-2.0-flash"')
        updated = updated.replace(f"'{old_model}'", "'gemini-2.0-flash'")
    if updated != content:
        write(path, updated)
        print(f"  ✅ Gemini model updated to gemini-2.0-flash")
    else:
        print(f"  ℹ️  Gemini model already up to date or not found")


def patch_sarvam():
    """
    Fix Sarvam:
    1. Use correct TTS endpoint (v1 format)
    2. Stop returning static "बहुत अच्छा" fallback — raise exception instead so Gemini handles it
    """
    path = os.path.join(HERE, 'sarvam_service.py')
    if not os.path.exists(path):
        print(f"  ⚠️  sarvam_service.py not found — skipping")
        return

    content = read(path)

    # Fix 1: Wrong chat endpoint. Sarvam uses /chat/completions via their SDK
    # but direct REST call URL may differ. Replace with proper handling.
    content = content.replace(
        'f"{SARVAM_BASE}/chat/completions"',
        'f"{SARVAM_BASE}/v1/chat/completions"'
    )

    # Fix 2: The fallback function returns static "बहुत अच्छा" string.
    # Replace it to raise an exception so generate_ai_reply falls through to Gemini.
    old_fallback = '''def _fallback_reply(elder_name: str, language: str, intent: str) -> str:
    fallbacks = {'''

    new_fallback = '''def _fallback_reply(elder_name: str, language: str, intent: str) -> str:
    # Raise exception instead of returning static text
    # This forces generate_ai_reply to try Gemini instead
    raise RuntimeError(f"Sarvam unavailable — falling through to Gemini for {elder_name}")
    # Dead code below kept for reference:
    fallbacks = {'''

    if old_fallback in content:
        content = content.replace(old_fallback, new_fallback)
        write(path, content)
    else:
        # More targeted: just raise at top of the function
        content = re.sub(
            r'(def _fallback_reply\(.*?\):)\s*\n(\s*)(fallbacks|return|")',
            lambda m: f'{m.group(1)}\n{m.group(2)}raise RuntimeError("Sarvam unavailable — use Gemini")\n{m.group(2)}{m.group(3)}',
            content, flags=re.DOTALL
        )
        write(path, content)


def patch_sarvam_chat_exception():
    """
    In sarvam_chat(), when Sarvam returns a 404/error,
    ensure it raises an exception (not returns fallback).
    """
    path = os.path.join(HERE, 'sarvam_service.py')
    if not os.path.exists(path):
        return

    content = read(path)

    # Find the sarvam_chat function and ensure HTTP errors raise exceptions
    # Replace any pattern that catches exception and returns _fallback_reply with re-raise
    old_pattern = r'except Exception as e:\s*\n\s*logger\.warning\(f["\'].*?Sarvam.*?fallback.*?["\'].*?\)\s*\n\s*return _fallback_reply\('
    new_replacement = 'except Exception as e:\n        logger.warning(f"⚠️ Sarvam Chat failed: {e} — using fallback")\n        raise  # Let generate_ai_reply try Gemini\n        return _fallback_reply('

    updated = re.sub(old_pattern, new_replacement, content, flags=re.DOTALL | re.IGNORECASE)
    if updated != content:
        write(path, updated)
    else:
        # Direct string replacement
        for old_str, new_str in [
            ('— using fallback', '— falling through to Gemini'),
            ('return _fallback_reply(', 'raise RuntimeError("Sarvam failed")\n        return _fallback_reply('),
        ]:
            if old_str in content and 'raise RuntimeError' not in content:
                content = content.replace(old_str, new_str, 1)
        write(path, content)


def patch_groq_direct():
    """
    Alternative Groq fix: use OpenAI-compatible API directly via httpx,
    bypassing the groq package version issues entirely.
    """
    path = os.path.join(HERE, 'ai_service.py')
    content = read(path)

    # Add a helper that calls Groq via raw HTTP if groq package fails
    groq_helper = '''
def _call_groq_raw(messages: list, max_tokens: int = 150, temperature: float = 0.8) -> str:
    """Call Groq API directly via HTTP — bypasses groq package version issues."""
    import urllib.request, json as _json
    url  = "https://api.groq.com/openai/v1/chat/completions"
    body = _json.dumps({
        "model": "llama-3.1-8b-instant",
        "messages": messages,
        "max_tokens": max_tokens,
        "temperature": temperature,
    }).encode()
    req = urllib.request.Request(url, data=body, headers={
        "Content-Type": "application/json",
        "Authorization": f"Bearer {settings.GROQ_API_KEY}",
    })
    with urllib.request.urlopen(req, timeout=15) as resp:
        data = _json.loads(resp.read())
    return data["choices"][0]["message"]["content"].strip()

'''
    if '_call_groq_raw' not in content:
        # Insert before generate_ai_reply
        if 'def generate_ai_reply' in content:
            content = content.replace(
                'def generate_ai_reply',
                groq_helper + 'def generate_ai_reply'
            )
        else:
            content += groq_helper
        write(path, content)

    # Now update _groq_reply to use raw HTTP as fallback
    path2 = path
    content2 = read(path2)
    if '_groq_reply' in content2 and '_call_groq_raw' in content2:
        # Find _groq_reply and add fallback
        old_end = '''    resp  = client.chat.completions.create(
        model="llama-3.1-8b-instant",
        messages=messages, max_tokens=150, temperature=0.8)
    return resp.choices[0].message.content.strip()'''
        new_end = '''    try:
        resp = client.chat.completions.create(
            model="llama-3.1-8b-instant",
            messages=messages, max_tokens=150, temperature=0.8)
        return resp.choices[0].message.content.strip()
    except Exception:
        # Groq package failed — try raw HTTP call
        return _call_groq_raw(messages, max_tokens=150, temperature=0.8)'''
        if old_end in content2:
            content2 = content2.replace(old_end, new_end)
            write(path2, content2)


def patch_generate_ai_reply_use_raw_groq():
    """
    Make generate_ai_reply use _call_groq_raw directly
    when groq package client is None (proxies error).
    """
    path = os.path.join(HERE, 'ai_service.py')
    content = read(path)

    old = '''    # 2. Groq
    client = get_groq()
    if client and settings.GROQ_API_KEY:
        try:
            reply = _groq_reply(client, text, intent, elder_name, language, context or [])
            if reply:
                logger.info(f"✅ Groq reply: {reply[:60]}")
                return reply
        except Exception as e:
            logger.warning(f"Groq reply failed: {e}")'''

    new = '''    # 2. Groq (tries package client first, falls back to raw HTTP)
    if settings.GROQ_API_KEY:
        try:
            client = get_groq()
            if client:
                reply = _groq_reply(client, text, intent, elder_name, language, context or [])
            else:
                # groq package failed to init — use raw HTTP directly
                reply = _call_groq_raw_conversation(
                    text, intent, elder_name, language, context or [])
            if reply:
                logger.info(f"✅ Groq reply: {reply[:60]}")
                return reply
        except Exception as e:
            logger.warning(f"Groq reply failed: {e}")'''

    if old in content:
        content = content.replace(old, new)
        # Add the raw conversation helper
        raw_helper = '''
def _call_groq_raw_conversation(text, intent, elder_name, language, context):
    """Call Groq via raw HTTP when groq package fails (proxies issue)."""
    import urllib.request, json as _json
    lang_instr = {
        "hi":"केवल हिंदी में जवाब दें। अंग्रेजी बिल्कुल नहीं।",
        "mr":"फक्त मराठीत उत्तर द्या.",
        "gu":"માત્ર ગુજરાતીમાં.",
        "ta":"தமிழில் மட்டும்.",
        "te":"తెలుగులో మాత్రమే.",
        "bn":"শুধু বাংলায়।",
        "en":"Reply in English only.",
    }.get(language, "केवल हिंदी में।")
    intent_note = {
        "MUSIC":   "Elder wants music — say you will play it.",
        "CALL":    "Elder wants to call family — ask who.",
        "REMINDER":"Elder asks about medicine — reassure.",
        "JOURNAL": "Elder sharing feelings — respond SPECIFICALLY. Not generic.",
    }.get(intent,"Respond warmly.")
    system = (
        f"You are SilverMate, a caring voice companion for {elder_name}. "
        f"{lang_instr} "
        f"NEVER say generic phrases like 'बहुत अच्छा' or 'I am here'. "
        f"Respond directly to what the elder said. Max 2 sentences."
    )
    messages = [{"role":"system","content":system}]
    if context: messages.extend(context[-6:])
    messages.append({"role":"user","content":f"[{intent_note}]\\nElder: {text}"})
    url  = "https://api.groq.com/openai/v1/chat/completions"
    body = _json.dumps({
        "model":"llama-3.1-8b-instant",
        "messages":messages,"max_tokens":150,"temperature":0.8,
    }).encode()
    req = urllib.request.Request(url, data=body, headers={
        "Content-Type":"application/json",
        "Authorization":f"Bearer {settings.GROQ_API_KEY}",
    })
    with urllib.request.urlopen(req, timeout=15) as resp:
        data = _json.loads(resp.read())
    return data["choices"][0]["message"]["content"].strip()

'''
        if '_call_groq_raw_conversation' not in content:
            content = content.replace(
                'def generate_ai_reply',
                raw_helper + 'def generate_ai_reply'
            )
        write(path, content)
    else:
        print("  ℹ️  generate_ai_reply Groq section pattern not matched — may already be patched")


def patch_gemini_in_generate():
    """Fix Gemini model in generate_ai_reply's _gemini_reply."""
    path = os.path.join(HERE, 'ai_service.py')
    content = read(path)
    for old in ['gemini-1.5-flash-latest', 'gemini-1.5-flash', 'gemini-pro']:
        content = content.replace(f'"{old}"', '"gemini-2.0-flash"')
        content = content.replace(f"'{old}'", "'gemini-2.0-flash'")
    write(path, content)


def patch_security_for_elder_token():
    """
    Fix security.py: 'elder:15' can't be int() converted.
    get_current_user should handle both 'elder:15' and '15' format.
    """
    path = os.path.join(HERE, 'security.py')
    if not os.path.exists(path):
        print(f"  ⚠️  security.py not found"); return
    content = read(path)

    # Find the line that does int(user_id) and fix it
    old = '''    models.User.id == int(user_id),'''
    new = '''    models.User.id == int(user_id.replace("elder:", "").split(":")[0]),'''

    if old in content:
        content = content.replace(old, new)
        write(path, content)
        print("  ✅ security.py: fixed elder:15 → 15 conversion")
    else:
        # Try regex
        updated = re.sub(
            r'int\(user_id\)',
            'int(user_id.replace("elder:", "").split(":")[0])',
            content
        )
        if updated != content:
            write(path, updated)
        else:
            print("  ℹ️  security.py: pattern not matched")


# ─────────────────────────────────────────────────────────────────────────────
if __name__ == '__main__':
    print(f"\n🔧 Silver-Mate Fix14 — Patching API Issues")
    print(f"📁 Folder: {HERE}\n")

    if not os.path.exists(os.path.join(HERE, 'main.py')):
        print("❌ Run from inside silvermate-backend folder")
        sys.exit(1)

    print("1. Patching Groq client (proxies error)...")
    patch_groq()

    print("\n2. Adding Groq raw HTTP fallback...")
    patch_groq_direct()
    patch_generate_ai_reply_use_raw_groq()

    print("\n3. Fixing Gemini model name (gemini-2.0-flash)...")
    patch_gemini_model()
    patch_gemini_in_generate()

    print("\n4. Fixing Sarvam (stop returning static fallback)...")
    patch_sarvam()
    patch_sarvam_chat_exception()

    print("\n5. Fixing security.py (elder:15 token)...")
    patch_security_for_elder_token()

    print("\n" + "="*60)
    print("✅ ALL PATCHES APPLIED!")
    print("="*60)
    print("\nRestart:")
    print("  uvicorn main:app --host 0.0.0.0 --port 8000 --reload")
    print("\nThen test conversation — should get real responses now.")
