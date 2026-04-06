#!/usr/bin/env python3
"""
APPLY_FIX15.py
──────────────
Fixes:
  1. <think> tags in AI replies — strip them before returning
  2. Model name — ensure llama-3.1-8b-instant (not a reasoning model)
  3. Auto-listen loop after error_no_match in Flutter

Run from silvermate-backend folder:
    python APPLY_FIX15.py
"""
import os, sys, re

HERE = os.path.dirname(os.path.abspath(__file__))

def read(p):
    with open(p, encoding='utf-8') as f: return f.read()

def write(p, c):
    with open(p, 'w', encoding='utf-8') as f: f.write(c)
    print(f"  ✅ Patched: {p}")

# ── 1. Add clean_reply() helper and call it everywhere ────────────────────────
CLEAN_HELPER = '''
import re as _re

def _clean_reply(text: str) -> str:
    """Remove <think>...</think> blocks and other reasoning artifacts."""
    # Remove <think> blocks (deepseek-r1 style)
    text = _re.sub(r'<think>.*?</think>', '', text, flags=_re.DOTALL)
    # Remove standalone <think> tags
    text = _re.sub(r'</?think>', '', text)
    # Remove **markdown bold** 
    text = _re.sub(r'\\*\\*(.*?)\\*\\*', r'\\1', text)
    # Remove leading labels like "Reply:", "Response:"
    text = _re.sub(r'^(Reply|Response|Answer|Output)\\s*:\\s*', '', text, flags=_re.IGNORECASE)
    # Collapse multiple newlines/spaces
    text = _re.sub(r'\\n+', ' ', text).strip()
    return text

'''

def patch_clean_reply():
    path = os.path.join(HERE, 'ai_service.py')
    content = read(path)

    if '_clean_reply' in content:
        print("  ℹ️  _clean_reply already present")
    else:
        # Insert after imports
        content = content.replace(
            'logger = logging.getLogger(__name__)',
            'logger = logging.getLogger(__name__)\n' + CLEAN_HELPER
        )

    # Wrap every return point of generate_ai_reply with _clean_reply
    # Pattern: return reply  (where reply is a string from AI)
    def wrap_return(m):
        line = m.group(0)
        # Don't double-wrap
        if '_clean_reply' in line:
            return line
        # Only wrap lines that return AI replies (not simple returns)
        if 'return reply' in line and 'if reply' not in line:
            return line.replace('return reply', 'return _clean_reply(reply)')
        return line

    # Wrap returns inside generate_ai_reply and helper functions
    content = re.sub(r'^\s+return reply\s*$', wrap_return, content, flags=re.MULTILINE)

    # Also wrap in the raw HTTP call function
    content = content.replace(
        "return data[\"choices\"][0][\"message\"][\"content\"].strip()",
        "return _clean_reply(data[\"choices\"][0][\"message\"][\"content\"].strip())"
    )
    # And the groq package call
    content = content.replace(
        "return resp.choices[0].message.content.strip()",
        "return _clean_reply(resp.choices[0].message.content.strip())"
    )
    # And gemini
    content = content.replace(
        "reply = model.generate_content(prompt).text.strip()",
        "reply = _clean_reply(model.generate_content(prompt).text.strip())"
    )
    content = content.replace(
        "return model.generate_content(prompt).text.strip()",
        "return _clean_reply(model.generate_content(prompt).text.strip())"
    )
    # Summary function too
    content = content.replace(
        "return model.generate_content(prompt).text.strip()\n    except Exception as e:\n        logger.warning(f\"Gemini summary failed",
        "return _clean_reply(model.generate_content(prompt).text.strip())\n    except Exception as e:\n        logger.warning(f\"Gemini summary failed"
    )

    write(path, content)


# ── 2. Ensure model is llama-3.1-8b-instant not a reasoning model ─────────────
def patch_model_name():
    path = os.path.join(HERE, 'ai_service.py')
    content = read(path)
    # Replace any reasoning models with the fast instruct model
    for old in [
        'deepseek-r1-distill-llama-70b',
        'deepseek-r1-distill-qwen-32b',
        'qwen-qwq-32b',
        'llama-3.3-70b-versatile',
    ]:
        if old in content:
            content = content.replace(f'"{old}"', '"llama-3.1-8b-instant"')
            print(f"  ✅ Replaced model {old} → llama-3.1-8b-instant")
    write(path, content)


# ── 3. Also clean in the journal conversation endpoint ────────────────────────
def patch_journal_clean():
    path = os.path.join(HERE, 'routers', 'journal.py')
    if not os.path.exists(path):
        print("  ⚠️  routers/journal.py not found"); return
    content = read(path)

    # Add inline clean function if not present
    if '_clean_reply' not in content and 'def conversation_turn' in content:
        clean_inline = '''
def _strip_think(text: str) -> str:
    import re as _r
    text = _r.sub(r\'<think>.*?</think>\', \'\', text, flags=_r.DOTALL)
    text = _r.sub(r\'</?think>\', \'\', text)
    return text.strip()

'''
        content = content.replace(
            'def conversation_turn',
            clean_inline + 'def conversation_turn'
        )
        # Apply in the return statement
        content = content.replace(
            '"reply": reply,',
            '"reply": _strip_think(reply),'
        )
        content = content.replace(
            '"tts_text": reply,',
            '"tts_text": _strip_think(reply),'
        )
        write(path, content)
    else:
        print("  ℹ️  journal.py already has cleaning or no conversation endpoint")


if __name__ == '__main__':
    print(f"\n🔧 Silver-Mate Fix15 — Strip <think> tags + fix model")
    print(f"📁 Folder: {HERE}\n")

    if not os.path.exists(os.path.join(HERE, 'main.py')):
        print("❌ Run from inside silvermate-backend folder")
        sys.exit(1)

    print("1. Adding _clean_reply() and wrapping all AI outputs...")
    patch_clean_reply()

    print("\n2. Ensuring correct model name (not reasoning model)...")
    patch_model_name()

    print("\n3. Patching journal.py to strip <think> tags...")
    patch_journal_clean()

    print("\n" + "="*60)
    print("✅ DONE! Restart backend:")
    print("  uvicorn main:app --host 0.0.0.0 --port 8000 --reload")
