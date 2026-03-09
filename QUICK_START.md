# 🚀 SILVERMATE - QUICK START GUIDE

## 🎯 CURRENT TASK: TEST CALL-LIKE REMINDER UI

The call-like reminder UI is fully implemented and ready to test!

---

## 📱 STEP 1: BUILD AND RUN

```bash
cd silvermate_app
flutter clean
flutter pub get
flutter run
```

Wait for the app to build and install on your phone (takes 2-3 minutes).

---

## 🧪 STEP 2: TEST THE CALL UI

### Option A: Add Temporary Test Button (Recommended)

To test immediately without waiting for a real reminder:

1. Open `silvermate_app/lib/screens/home_screen.dart`
2. Find the `Scaffold` widget (around line 100)
3. Add this `floatingActionButton` property:

```dart
floatingActionButton: FloatingActionButton(
  onPressed: () async {
    await CallUIService.showReminderCall(
      medicineName: 'BP Tablet',
      elderName: widget.elder.name,
      elderId: widget.elder.id,
      reminderId: 1,
      time: '8:00 AM',
      elderLanguage: widget.elder.language,
    );
  },
  child: const Icon(Icons.phone),
  backgroundColor: const Color(0xFF7C3AED),
),
```

4. Add import at top: `import '../services/call_ui_service.dart';`
5. Hot restart: Press `R` (capital R) in terminal
6. Tap the floating phone button on home screen

### Option B: Wait for Real Reminder

1. Go to Reminders screen
2. Set a reminder for current time + 1 minute
3. Wait for the call UI to appear

---

## 📱 EXPECTED BEHAVIOR

### When Call UI Appears:

```
┌─────────────────────────────────┐
│                                 │
│         🔵 [Avatar]             │
│                                 │
│    Medicine Reminder            │
│                                 │
│      BP Tablet                  │
│      8:00 AM                    │
│                                 │
│                                 │
│   [� Accept]  [🔴 Decline]    │
│                                 │
└─────────────────────────────────┘
```

1. **Full screen appears** (covers everything)
2. **Screen turns on** (even if phone was locked)
3. Shows medicine name and time
4. Green "Accept" and Red "Decline" buttons

### When You Press "Accept":

1. Screen changes to listening mode
2. AI speaks: "Hello [name]. Have you taken your [medicine]?"
3. Microphone icon appears
4. You can:
   - **Say "Yes"** → Logs as TAKEN, says "Thank you", closes
   - **Say "No"** → Logs as MISSED, says "Please take it soon", closes
   - **Press "Taken" button** → Same as saying "Yes"
   - **Press "Not Yet" button** → Same as saying "No"

### When You Press "Decline":

1. Logs as MISSED
2. Screen closes immediately

---

## 🐛 TROUBLESHOOTING

### Issue: Call UI doesn't appear

**Solution:**
1. Make sure you did `flutter clean` before `flutter run`
2. Check Flutter logs for errors
3. Verify permissions are granted (Settings → Apps → Silver-Mate → Permissions)

### Issue: Screen doesn't turn on when locked

**Solution:**
1. Check Android version (works on Android 8+)
2. Go to Settings → Apps → Silver-Mate → Display over other apps → Allow
3. Disable battery optimization for Silver-Mate

### Issue: Voice doesn't work

**Solution:**
1. Grant microphone permission
2. Check Flutter logs for STT errors
3. Use the "Taken" / "Not Yet" buttons instead

### Issue: App crashes when testing

**Solution:**
1. Check Flutter logs: Look for error messages
2. Make sure elder is logged in (elder context is loaded)
3. Try restarting the app completely

---

## 📝 WHAT'S NEXT

After testing works:

1. ✅ Remove test button (if you added one)
2. ⏳ Integrate with background service (so it triggers automatically)
3. ⏳ Add DELAYED status to backend (for snooze functionality)
4. ⏳ Add vibration/ringtone when call appears
5. ⏳ Add snooze button (remind again in 10 minutes)

---

## 🎉 SUCCESS CRITERIA

You'll know it's working when:

1. ✅ Full screen appears when triggered
2. ✅ Shows over lock screen
3. ✅ Accept button works
4. ✅ Voice interaction works (or buttons work)
5. ✅ Logs to backend correctly
6. ✅ Screen closes after action

---

## 📞 TESTING CHECKLIST

- [ ] Build and run app successfully
- [ ] Add test button (or set real reminder)
- [ ] Trigger call UI
- [ ] Press "Accept" button
- [ ] Hear AI question
- [ ] Say "Yes" or press "Taken"
- [ ] Verify it logs to backend
- [ ] Verify screen closes
- [ ] Test "Decline" button
- [ ] Test "Not Yet" button

---

# 📋 GENERAL QUICK START

## ✅ ALL CRASHES FIXED!

---

## 📱 RUNNING THE APP

### 1. Start Backend
```bash
cd silvermate-backend
.\venv\Scripts\Activate.ps1
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

**Expected Output:**
```
✅ Database connection successful
✅ Database tables created/verified
INFO: Uvicorn running on http://0.0.0.0:8000
```

### 2. Run Flutter App
```bash
cd silvermate_app
flutter run
```

**Expected Output:**
```
✅ Reminder service started
Launching app...
```

---

## 🔧 WHAT WAS FIXED

### Backend Issues ✅
1. Database connection error (SQLAlchemy 2.0 syntax)
2. CORS blocking Flutter app
3. Missing input validation
4. Division by zero errors
5. No error logging

### Flutter Issues ✅
1. Null safety crash (empty elder name)
2. JSON parsing crashes
3. Background service crash on Android 13+
4. No error handling in splash screen
5. Network timeout crashes

### Android Service ✅
1. Replaced complex foreground service with simple Timer
2. Added notification permissions
3. Fixed AndroidManifest permissions
4. No more crashes on startup!

---

## 🎯 KEY CHANGES

### Simple Reminder Service (NEW!)
- **File**: `lib/services/background_service_simple.dart`
- Uses `Timer.periodic` instead of isolate
- No foreground mode = no Android 13+ issues
- Checks reminders every minute
- Shows notifications + speaks via TTS

### Better Error Handling
- All API calls now catch timeouts
- JSON responses validated before parsing
- User-friendly error messages
- App never crashes, always recovers

---

## 📋 TESTING CHECKLIST

### Backend Tests
- [ ] Visit http://localhost:8000 - Should show "Silver-Mate API is running 🟣"
- [ ] Visit http://localhost:8000/docs - Should show API documentation
- [ ] Check logs for "✅ Database connection successful"

### Flutter Tests
- [ ] App launches without crash
- [ ] Notification permission dialog appears
- [ ] Can register new account
- [ ] Can login with credentials
- [ ] Can create elder profile
- [ ] Can view home screen
- [ ] Reminders load successfully

### Reminder Service Tests
- [ ] Create a reminder for current time + 1 minute
- [ ] Wait 1 minute
- [ ] Should see notification
- [ ] Should hear TTS announcement

---

## 🐛 TROUBLESHOOTING

### Backend Won't Start
```bash
# Check if PostgreSQL is running
Get-Process -Name postgres

# Test database connection
cd silvermate-backend
.\venv\Scripts\Activate.ps1
python test_db.py
```

### Flutter Build Fails
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter build apk --debug
```

### App Crashes on Startup
```bash
# Check logs
flutter logs

# Or Android logs
adb logcat | findstr "silvermate"
```

### Notifications Not Working
1. Check if permission was granted
2. Go to Settings > Apps > Silver-Mate > Permissions
3. Enable "Notifications"

### Reminders Not Firing
1. Check if elder context is saved (login and select elder)
2. Check backend is running and accessible
3. Check reminder time matches current time (HH:MM format)

---

## 🔐 SECURITY WARNINGS

### ⚠️ BEFORE DEPLOYING TO PRODUCTION

1. **Remove .env from Git**
   ```bash
   cd silvermate-backend
   git rm --cached .env
   echo ".env" >> .gitignore
   ```

2. **Regenerate All Secrets**
   - JWT secret key
   - Gemini API key
   - Groq API key
   - Database password

3. **Add Authentication**
   - `/api/reminders/sync/{elder_id}` needs auth
   - `/api/adherence/log` needs auth
   - `/api/journal/entry` needs auth

4. **Update CORS for Production**
   - Remove wildcard `*`
   - Add only specific domains

---

## 📊 CURRENT STATUS

| Component | Status | Notes |
|-----------|--------|-------|
| Backend | ✅ Working | Running on port 8000 |
| Database | ✅ Connected | PostgreSQL on port 5433 |
| Flutter App | ✅ Building | Debug APK created |
| Notifications | ✅ Working | Permission requested |
| Reminder Service | ✅ Active | Simple timer-based |
| TTS | ✅ Working | Multi-language support |
| API Integration | ✅ Working | CORS fixed |
| Call UI | ✅ Ready | Needs testing |

---

## 🎉 SUCCESS CRITERIA

Your app is working if:
1. ✅ Backend starts without errors
2. ✅ Flutter app launches without crash
3. ✅ You can register/login
4. ✅ You can create elder profile
5. ✅ You can see home screen
6. ✅ Notifications appear
7. ✅ TTS speaks reminders
8. ⏳ Call UI appears for reminders

---

## 📞 NEED HELP?

Check these files for details:
- `CALL_UI_IMPLEMENTATION.md` - Complete call UI guide
- `TEST_CALL_UI.md` - Testing instructions
- Backend logs - Look for ✅ or ❌ messages
- Flutter logs - `flutter logs`
- Android logs - `adb logcat`

---

**Last Updated**: March 6, 2026
**Status**: ✅ Ready for Testing Call UI
