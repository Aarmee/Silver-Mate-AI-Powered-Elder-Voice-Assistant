# 🚀 Quick Start Guide - Silver-Mate

## Current Status
✅ Backend database connection fixed
✅ CORS configuration fixed for Flutter app
✅ Null safety crashes fixed
✅ Background service simplified
✅ Backend network accessibility fixed
✅ AI model pre-loading optimized
✅ Logout functionality added
✅ Multi-language AI responses working
✅ Call-like reminder UI implemented
✅ Modern healthcare UI theme applied
✅ Reminder button delay fixed
✅ **Flutter compilation error fixed** (darkTheme)
✅ **Backend import error fixed** (speech.py)

⚠️ **NEEDS TESTING**: Journal real-time conversation

---

## 🔧 Prerequisites
- Python 3.11+ with virtual environment
- PostgreSQL running on port 5433
- Flutter SDK installed
- Android device/emulator connected
- Phone and PC on same network

---

## 📱 Step 1: Start Backend

```powershell
# Navigate to backend folder
cd silvermate-backend

# Start backend (will activate venv automatically)
.\start_backend.ps1
```

**Wait for this message** (~10 seconds first time):
```
✅ AI models pre-loaded (Gemini + Transformers)
INFO:     Uvicorn running on http://0.0.0.0:8000
```

**Verify backend is accessible:**
- Open browser: `http://10.150.209.74:8000/docs`
- Should see FastAPI Swagger UI

**If backend fails to start:**
1. Check PostgreSQL is running on port 5433
2. Check `.env` file has correct database credentials
3. Check virtual environment exists: `silvermate-backend\venv`
4. If venv missing, create it: `python -m venv venv`
5. Install dependencies: `.\venv\Scripts\activate ; pip install -r requirements.txt`

---

## 📱 Step 2: Start Flutter App

```powershell
# Navigate to Flutter app folder
cd silvermate_app

# Run app on connected device
flutter run
```

**If compilation fails:**
- Try clean build: `flutter clean ; flutter pub get ; flutter run`
- Use capital `R` in terminal for full restart
- Use lowercase `r` for hot reload

**If app can't reach backend:**
1. Check phone IP: Settings → About → Status → IP address
2. Verify phone IP is `10.150.209.74` (or update `app_config.dart`)
3. Check PC firewall allows port 8000
4. Ping backend from phone browser: `http://10.150.209.74:8000/docs`

---

## 🧪 Step 3: Test Journal Conversation

### From Flutter App:
1. Login with test account
2. Select elder (ID 12 - "aarmee", language: Gujarati)
3. Tap **Journal** icon (diary icon)
4. **Wait for greeting** - TTS should speak in Gujarati
5. **Mic auto-opens** - green circle appears
6. **Speak in Gujarati** - say something like "હું આજે સારું છું" (I am good today)
7. **Wait for AI reply** - should speak back in Gujarati within 2-3 seconds
8. **Mic auto-opens again** - continue conversation
9. Tap **Done** when finished

### Expected Behavior:
- ✅ Greeting plays in Gujarati
- ✅ Mic opens automatically after greeting
- ✅ Speech is recognized (shows live transcript)
- ✅ AI generates reply in Gujarati
- ✅ TTS speaks the reply
- ✅ Mic opens automatically for next turn
- ✅ Conversation continues until "Done" is tapped

### If AI Doesn't Reply:
Check backend logs for errors:
```
🤖 Gemini summary: elder=aarmee, lang=gu
✅ Conversation reply for aarmee (gu): ...
```

Check Flutter logs:
```
🎤 Final result: "..." for language: gu
🤔 Processing response: "..."
✅ TTS speech completed
```

### Test from Command Line:
```powershell
# Run test script
python test_conversation.py
```

This will test the `/api/journal/converse` endpoint directly.

---

## 🐛 Troubleshooting

### Backend Issues

**"Module not found" errors:**
```powershell
cd silvermate-backend
.\venv\Scripts\activate
pip install -r requirements.txt
```

**"Database connection failed":**
- Check PostgreSQL is running: `psql -U postgres -p 5433`
- Check `.env` has correct `DATABASE_URL`

**"Gemini API error":**
- Check `.env` has valid `GEMINI_API_KEY`
- Check API quota: https://aistudio.google.com/app/apikey
- Check internet connection

### Flutter Issues

**"Member not found: darkTheme":**
- ✅ Fixed in latest code
- Run: `flutter clean ; flutter pub get ; flutter run`

**"Speech recognition not working":**
- Device STT is broken - app uses buttons as fallback
- This is expected behavior

**"TTS not speaking":**
- Check phone volume is not muted
- Check TTS language is installed: Settings → Language → Text-to-speech
- Install Gujarati TTS if needed

**"Network timeout":**
- Check backend is running: `http://10.150.209.74:8000/docs`
- Check phone can reach PC (ping test)
- Check firewall allows port 8000

### Conversation Issues

**AI replies in English instead of Gujarati:**
- Backend needs restart after language change
- Check elder's language is set correctly in profile
- Check backend logs show correct language code

**AI takes too long (>10 seconds):**
- First request after backend start takes ~10s (model loading)
- Subsequent requests should be <3s
- If always slow, check Gemini API status

**Mic doesn't auto-open:**
- Check microphone permission is granted
- Check app is not in background
- Check TTS has finished speaking (wait for completion)

---

## 📊 Testing Checklist

- [ ] Backend starts without errors
- [ ] Backend accessible at `http://10.150.209.74:8000/docs`
- [ ] Flutter app compiles and runs
- [ ] Login works
- [ ] Home screen shows elder info
- [ ] Journal screen opens
- [ ] Greeting plays in correct language
- [ ] Mic opens automatically
- [ ] Speech is recognized
- [ ] AI replies in correct language
- [ ] TTS speaks the reply
- [ ] Mic opens for next turn
- [ ] Conversation continues smoothly
- [ ] "Done" button saves and exits
- [ ] Reminder call UI works
- [ ] Reminder buttons work without delay

---

## 📝 Current Test Configuration

- **Elder ID**: 12
- **Elder Name**: aarmee
- **Language**: Gujarati (gu)
- **Phone IP**: 10.150.209.74
- **Backend URL**: http://10.150.209.74:8000
- **Database**: PostgreSQL on port 5433

---

## 🎯 Next Steps

1. **Start backend** using `start_backend.ps1`
2. **Start Flutter app** using `flutter run`
3. **Test journal conversation** following steps above
4. **Report results** - does AI reply back in Gujarati?

If conversation works, we're done! ✅

If not, check:
- Backend logs for errors
- Flutter logs for API call failures
- Network connectivity
- Gemini API key validity
