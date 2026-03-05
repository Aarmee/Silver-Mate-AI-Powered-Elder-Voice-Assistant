# 🧪 TEST MULTI-LANGUAGE - STEP BY STEP

## ⚠️ CRITICAL: You MUST restart backend!

The backend code has been updated, but **Python doesn't reload automatically** even with `--reload` flag for some changes.

---

## 🔄 STEP 1: RESTART BACKEND (REQUIRED!)

### Stop Current Backend:
```bash
# In backend terminal, press Ctrl+C
```

### Start Fresh:
```bash
cd silvermate-backend
.\venv\Scripts\Activate.ps1
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

**Wait for:**
```
✅ Database connection successful
✅ Database tables created/verified
🤖 Pre-loading AI models...
✅ AI models pre-loaded
INFO: Uvicorn running on http://0.0.0.0:8000
```

---

## 🔄 STEP 2: RESTART FLUTTER (REQUIRED!)

### In Flutter terminal:
```bash
# Press 'R' (capital R for full restart)
R
```

**Or stop and restart:**
```bash
# Press 'q' to quit
# Then run again:
flutter run
```

---

## 🧪 STEP 3: TEST

### Test Hindi:
1. Open app
2. Select elder with **Hindi** language
3. Go to Home screen
   - Should hear: "सुप्रभात [name]। आज आप कैसे हैं?"
4. Go to Journal screen
   - Should hear: "नमस्ते [name]। आज आप कैसा महसूस कर रहे हैं?"
5. Press mic and say in Hindi: "मैं आज खुश हूं"
6. Wait for AI response
   - Should see Hindi text
   - Should hear Hindi TTS

---

## 🐛 IF STILL ENGLISH

### Check Backend Logs:

Look for this line when you save journal:
```
📝 Processing journal entry for elder [name]: '...'
   Mood detected: happy (score: 0.85)
   AI Summary generated: '...'
```

### Check if language is being sent:

Add this debug line to see what backend receives:

**File:** `silvermate-backend/routers/journal.py`

After line 28, add:
```python
logger.info(f"🌍 Language received: {data.language}")
```

Then restart backend and check logs.

---

## 🔍 DEBUG CHECKLIST

### Backend:
- [ ] Backend restarted (not just --reload)
- [ ] No errors in backend logs
- [ ] Gemini API key is valid
- [ ] Backend logs show language being received

### Flutter:
- [ ] Flutter restarted (capital R)
- [ ] Elder profile has correct language set
- [ ] No errors in Flutter logs
- [ ] API call includes language field

---

## 📝 VERIFY ELDER LANGUAGE

### Check elder's language in database:

```bash
# In backend terminal
cd silvermate-backend
.\venv\Scripts\Activate.ps1
python
```

```python
from database import SessionLocal
from models import Elder

db = SessionLocal()
elders = db.query(Elder).all()
for e in elders:
    print(f"Elder: {e.name}, Language: {e.language}")
db.close()
```

**Expected output:**
```
Elder: abc, Language: hi
```

If it shows `Language: en`, then the elder profile wasn't created with Hindi!

---

## 🔧 FIX: Update Elder Language

If elder has wrong language, update it:

```python
from database import SessionLocal
from models import Elder

db = SessionLocal()
elder = db.query(Elder).filter(Elder.name == "abc").first()
elder.language = "hi"  # Change to Hindi
db.commit()
print(f"Updated {elder.name} to language: {elder.language}")
db.close()
```

Then restart Flutter app.

---

## 🎯 EXPECTED BEHAVIOR

### When language = "hi":

**Home Screen:**
```
TTS: "सुप्रभात abc। आज आप कैसे हैं?"
```

**Journal Screen:**
```
TTS: "नमस्ते abc। आज आप कैसा महसूस कर रहे हैं?"
```

**After speaking "मैं आज खुश हूं":**
```
AI Response (text): "आप आज खुश लग रहे हैं। यह बहुत अच्छा है! मुस्कुराते रहें।"
TTS: "I understand. आप आज खुश लग रहे हैं..."
```

---

## ⚡ QUICK FIX SCRIPT

Create a new elder with Hindi to test:

**In Flutter app:**
1. Go to Elder Selection screen
2. Tap "Add Elder"
3. Name: "Test Hindi"
4. Language: Hindi (हिंदी)
5. Tap "Add Elder"
6. Select this elder
7. Test journal

---

## 🆘 IF STILL NOT WORKING

### Send me these logs:

**Backend log when saving journal:**
```
📝 Processing journal entry for elder...
🌍 Language received: ???
   Mood detected: ???
   AI Summary generated: ???
```

**Flutter log when saving journal:**
```
📝 Saving journal: "..."
✅ Journal saved!
   Mood: ???
   AI Summary: ???
```

Then I can see exactly what's happening!

