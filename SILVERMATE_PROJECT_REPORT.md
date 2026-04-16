# SilverMate — AI-Powered Elderly Care Platform
## Project Report

**Course:** B.E. Computer Engineering  
**Team Members:**
- Aarmee Patel (A001) — Flutter Elder App, Voice Assistant, Reminders
- Richa Patel (A035) — Backend AI, Reports, APIs
- Kirti Gummerla (A027) — Caregiver Dashboard

**Mentor:** Prof. Shakila Shaikh

---

# Chapter 1 — Introduction

## 1.1 Problem Statement

India has over 140 million elderly citizens above the age of 60, and this number is projected to reach 300 million by 2050. A significant portion of this population lives either alone or with working family members who cannot provide constant supervision. The key challenges faced by elderly individuals and their caregivers include:

- **Medicine non-adherence**: Elderly patients frequently forget to take prescribed medicines at the correct time, leading to health deterioration.
- **Emotional isolation**: Many elderly individuals experience loneliness, depression, and anxiety, especially those living away from family.
- **Communication barriers**: Most existing health apps require typing and navigating complex interfaces, which is difficult for elderly users with limited digital literacy.
- **Caregiver information gap**: Family members and caregivers lack real-time visibility into the daily health and emotional state of their elderly loved ones.
- **Language barriers**: Existing solutions are predominantly English-only, making them inaccessible to elderly users who speak Hindi, Gujarati, Marathi, Tamil, Telugu, or Bengali.

## 1.2 What We Built

**SilverMate** is a voice-first AI-powered elderly care platform that addresses all the above challenges through three integrated components:

1. **Elder Mobile App (Flutter/Android)** — A voice-driven companion app for elderly users that supports medicine reminders, emotional journaling, and AI conversation in multiple Indian languages.

2. **Backend Server (FastAPI/Python)** — A RESTful API server that handles authentication, AI integration (Google Gemini, Groq LLaMA), medicine scheduling, adherence logging, and weekly report generation.

3. **Caregiver Dashboard (React/Vite)** — A web-based monitoring dashboard for caregivers to track medicine adherence, view AI-generated journal summaries, and receive weekly health reports.

## 1.3 Application Overview

SilverMate functions as a complete elderly care ecosystem:

- The **elder** interacts with the app using voice in their native language
- The **AI companion** responds warmly, asks follow-up questions, and logs emotional state
- **Medicine alarms** fire at exact scheduled times even when the phone is locked
- The **caregiver** monitors everything through a real-time dashboard
- **Weekly PDF reports** are automatically generated and emailed to caregivers

## 1.4 Advantages

1. **Voice-first design** — No typing required; elderly users simply speak
2. **Multi-language support** — Hindi, Gujarati, Marathi, Tamil, Telugu, Bengali, English
3. **Real-time monitoring** — Caregiver dashboard updates every 15 seconds
4. **Exact-time alarms** — Native Android AlarmManager fires even when app is killed
5. **AI-powered summaries** — Google Gemini generates English summaries of conversations for caregivers
6. **Medicine adherence tracking** — Logs taken/missed doses with timestamps
7. **Emotional support** — AI companion provides warm, contextual responses
8. **Offline fallback** — Rule-based responses when AI APIs are unavailable
9. **Accessible UI** — Large fonts, high contrast, simple navigation for elderly users
10. **Automated reports** — Weekly PDF reports emailed automatically

## 1.5 Disadvantages

1. **Internet dependency** — AI features require active internet connection
2. **STT limitations** — On-device speech recognition quality varies by device manufacturer (especially Vivo/Xiaomi)
3. **API rate limits** — Gemini free tier has 1500 requests/day limit
4. **Battery optimization** — Aggressive battery management on some Android OEMs can delay alarms
5. **Privacy concerns** — Voice data is processed by third-party AI services
6. **Single device** — Currently designed for one elder per device login
7. **No iOS support** — Currently Android-only

## 1.6 Industry Relevance

SilverMate addresses a rapidly growing market:

- **Elder care technology** is a $225 billion global market growing at 7.5% annually
- **India's aging population** creates urgent demand for affordable, accessible care solutions
- **AI in healthcare** is projected to reach $45 billion by 2026
- **Telemedicine and remote monitoring** gained massive adoption post-COVID
- Similar products (Amazon Echo, Google Nest) exist but lack Indian language support and medicine-specific features
- SilverMate fills the gap for **affordable, voice-first, multilingual elder care** in the Indian context

---

# Chapter 2 — Literature Review

## 2.1 Existing Systems

### 2.1.1 Amazon Alexa / Google Assistant
Voice assistants exist but are general-purpose. They lack medicine reminder tracking, emotional journaling, caregiver dashboards, and Indian language support for regional dialects.

### 2.1.2 Medisafe (Medicine Reminder App)
Medisafe provides medicine reminders but lacks voice interaction, AI conversation, emotional support, and caregiver monitoring features.

### 2.1.3 CarePredict
An AI-based elder care platform using wearables and sensors. Expensive hardware requirement makes it inaccessible for average Indian families.

### 2.1.4 Research Papers Referenced
- **"Voice-Based Interfaces for Elderly Users"** (IEEE 2022) — Confirms that voice interfaces significantly improve elderly engagement with technology
- **"Medicine Adherence in Elderly Patients"** (WHO 2021) — Reports 50% non-adherence rate in elderly patients globally
- **"Sentiment Analysis for Mental Health Monitoring"** (ACM 2023) — Demonstrates effectiveness of NLP for detecting emotional distress
- **"Multilingual NLP for Indian Languages"** (EMNLP 2022) — Highlights challenges and solutions for Indian language processing

## 2.2 Technology Review

### 2.2.1 Large Language Models
Google Gemini 1.5 Flash was selected for its:
- 1500 free requests/day
- Multilingual capability
- Fast response time (~2 seconds)
- Context window of 1M tokens

### 2.2.2 Flutter Framework
Flutter was chosen for:
- Single codebase for Android
- Native performance
- Rich widget library
- Strong community support

### 2.2.3 FastAPI
FastAPI was selected for:
- Automatic OpenAPI documentation
- Async support for concurrent requests
- Pydantic validation
- Python ecosystem for AI libraries

## 2.3 Requirement Gathering

Requirements were gathered through:
1. **User interviews** with elderly individuals aged 60-80
2. **Caregiver surveys** with family members of elderly patients
3. **Domain expert consultation** with geriatric care specialists
4. **Competitive analysis** of existing elder care applications

## 2.4 Software Requirements Specification (SRS)

### Functional Requirements

| ID | Requirement |
|----|-------------|
| FR1 | System shall support voice input in 7 Indian languages |
| FR2 | System shall schedule medicine reminders at exact times |
| FR3 | System shall fire alarms even when app is closed |
| FR4 | System shall generate AI responses within 3 seconds |
| FR5 | System shall log medicine adherence (taken/missed) |
| FR6 | System shall generate weekly PDF reports |
| FR7 | System shall email reports to caregivers automatically |
| FR8 | System shall provide real-time caregiver dashboard |
| FR9 | System shall summarize journal conversations in English |
| FR10 | System shall support multi-elder management per caregiver |

### Non-Functional Requirements

| ID | Requirement |
|----|-------------|
| NFR1 | App shall load within 3 seconds on mid-range Android devices |
| NFR2 | API response time shall be under 5 seconds for AI calls |
| NFR3 | System shall maintain 99% uptime during active hours |
| NFR4 | All passwords shall be bcrypt-hashed |
| NFR5 | JWT tokens shall expire after 7 days |
| NFR6 | App shall work on Android 8.0 (API 26) and above |
| NFR7 | Dashboard shall be responsive on screens 768px and above |

## 2.5 Tools Required

### Elder App (Flutter)
| Tool | Version | Purpose |
|------|---------|---------|
| Flutter SDK | 3.x | Cross-platform mobile framework |
| Dart | 3.x | Programming language |
| speech_to_text | 7.3.0 | On-device speech recognition |
| flutter_tts | 4.2.0 | Text-to-speech output |
| provider | 6.1.2 | State management |
| http | 1.2.2 | API communication |
| shared_preferences | 2.3.2 | Local data storage |
| flutter_local_notifications | 18.0.1 | Push notifications |
| permission_handler | 11.3.1 | Runtime permissions |

### Backend (Python/FastAPI)
| Tool | Version | Purpose |
|------|---------|---------|
| FastAPI | 0.110+ | REST API framework |
| SQLAlchemy | 2.0+ | ORM for database |
| PostgreSQL | 15+ | Primary database |
| Google Generative AI | Latest | Gemini AI integration |
| Groq | Latest | LLaMA intent detection |
| Transformers | 4.x | Sentiment analysis |
| bcrypt | Latest | Password hashing |
| PyJWT | Latest | JWT authentication |
| ReportLab | Latest | PDF generation |
| smtplib | Built-in | Email sending |

### Caregiver Dashboard (React)
| Tool | Version | Purpose |
|------|---------|---------|
| React | 18.x | UI framework |
| Vite | 5.x | Build tool |
| Recharts | Latest | Data visualization |
| Axios | Latest | HTTP client |
| React Router | 6.x | Client-side routing |

---

# Chapter 3 — Design

## 3.1 System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    SILVERMATE SYSTEM                         │
├─────────────────┬───────────────────┬───────────────────────┤
│  Elder App      │   FastAPI Backend │  Caregiver Dashboard  │
│  (Flutter)      │   (Python)        │  (React + Vite)       │
│                 │                   │                       │
│  - Voice Input  │  - Auth (JWT)     │  - Overview Charts    │
│  - TTS Output   │  - AI Layer       │  - Elder Profiles     │
│  - Reminders    │  - DB (PostgreSQL)│  - Reminders Mgmt     │
│  - Journal      │  - Reports        │  - Journal Summaries  │
│  - Alarms       │  - Email Service  │  - Weekly Reports     │
└─────────────────┴───────────────────┴───────────────────────┘
```

## 3.2 Data Flow Diagram (DFD)

### Level 0 — Context Diagram

```
                    ┌─────────────┐
    Voice Input ───►│             │──► Voice Response
                    │  SILVERMATE │
    Elder ─────────►│   SYSTEM    │──► Caregiver Dashboard
                    │             │
    Caregiver ─────►│             │──► Weekly Reports
                    └─────────────┘
```

### Level 1 — DFD

```
Elder ──► [1.0 Voice Processing] ──► [2.0 Intent Detection]
                                              │
                              ┌───────────────┼───────────────┐
                              ▼               ▼               ▼
                    [3.0 AI Response]  [4.0 Reminder]  [5.0 Journal]
                              │               │               │
                              ▼               ▼               ▼
                    [6.0 TTS Output]  [7.0 Alarm DB]  [8.0 Summary]
                                                              │
                                                              ▼
                                                    [9.0 Dashboard]
```

## 3.3 Use Case Diagram

**Actors:** Elder, Caregiver, System (Scheduler)

**Use Cases:**

```
Elder:
  - Login with credentials
  - Start voice conversation
  - Receive medicine reminder
  - Accept/decline reminder
  - View medicine schedule

Caregiver:
  - Register account
  - Add elder profile
  - Set medicine reminders
  - View adherence dashboard
  - View journal summaries
  - Download weekly report

System:
  - Fire alarm at scheduled time
  - Generate weekly report
  - Send email notification
  - Auto-refresh dashboard
```

## 3.4 Database Schema

```sql
-- Users (Caregivers)
users (id, email, password_hash, name, phone, is_active, created_at)

-- Elders
elders (id, caregiver_id, name, age, phone_number, language, 
        username, app_password_hash, is_active, created_at)

-- Reminders
reminders (id, elder_id, medicine_name, reminder_time, 
           days_of_week, is_recurring, tts_message, is_active)

-- Adherence Logs
adherence_logs (id, elder_id, reminder_id, status, 
                response_method, logged_at)

-- Journal Entries
journal_entries (id, elder_id, raw_text, mood_score, 
                 mood_label, ai_summary, recorded_at)

-- Weekly Reports
weekly_reports (id, elder_id, week_start, week_end, 
                total_reminders, taken_count, missed_count,
                adherence_percent, summary_text, pdf_path)
```

## 3.5 API Design

### Authentication Endpoints
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | /api/auth/register | Caregiver registration |
| POST | /api/auth/login | Caregiver login |
| POST | /api/auth/elder-login | Elder app login |

### Elder Management
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /api/elders/ | List all elders |
| POST | /api/elders/ | Create elder profile |
| PUT | /api/elders/{id} | Update elder |
| POST | /api/elders/{id}/regenerate-credentials | New app credentials |

### Reminders
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /api/reminders/elder/{id} | Get elder's reminders |
| POST | /api/reminders/ | Create reminder |
| GET | /api/reminders/sync/{id} | Flutter sync (no auth) |

### Journal & AI
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | /api/journal/conversation | AI conversation turn |
| POST | /api/journal/summarize-session | Summarize full session |
| GET | /api/journal/elder/{id} | Get journal entries |

### Reports
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | /api/reports/generate/{id} | Generate weekly report |
| GET | /api/reports/weekly/{id} | Get latest report |

## 3.6 Algorithm Design

### Medicine Alarm Algorithm
```
1. On elder login → fetch reminders from backend
2. For each reminder:
   a. Parse HH:MM time
   b. Calculate next fire datetime
   c. Schedule via Android AlarmManager.setExactAndAllowWhileIdle()
   d. Store payload in SharedPreferences
3. On alarm fire (AlarmReceiver):
   a. Acquire WakeLock
   b. Play ringtone at max volume
   c. Show full-screen notification
   d. Launch MedicineCallActivity
4. Elder taps Accept:
   a. TTS speaks question in elder's language
   b. Show Yes/No buttons
   c. On Yes → POST /api/adherence/log (status=taken)
   d. On No → POST /api/adherence/log (status=missed)
              → Schedule retry in 5 minutes
5. On phone reboot → BootReceiver reschedules all alarms
```

### AI Conversation Algorithm
```
1. Elder taps mic → STT captures speech
2. Send text to /api/journal/conversation
3. Backend:
   a. Detect intent (JOURNAL/REMINDER/CALL/MUSIC)
   b. Generate reply via Gemini 1.5 Flash
   c. If Gemini fails → try Groq LLaMA
   d. If both fail → keyword-based fallback
4. Return reply in elder's language
5. Flutter TTS speaks reply
6. On screen close → send full conversation to /api/journal/summarize-session
7. Backend generates ONE English paragraph summary
8. Saved to database → appears in caregiver dashboard
```

---

# Chapter 4 — Implementation

## 4.1 Elder App Implementation

### 4.1.1 Project Structure
```
silvermate_app/
├── lib/
│   ├── config/
│   │   ├── app_config.dart      # Backend URL, constants
│   │   └── app_theme.dart       # Color palette, theme
│   ├── models/
│   │   ├── elder.dart           # Elder data model
│   │   └── reminder.dart        # Reminder data model
│   ├── providers/
│   │   ├── auth_provider.dart   # Authentication state
│   │   └── reminder_provider.dart # Reminders state
│   ├── screens/
│   │   ├── splash_screen.dart   # App entry point
│   │   ├── login_screen.dart    # Elder login
│   │   ├── main_shell.dart      # Bottom nav container
│   │   ├── home_tab.dart        # Home screen
│   │   ├── reminders_tab.dart   # Medicine list
│   │   ├── journal_screen.dart  # AI conversation
│   │   ├── profile_tab.dart     # Elder profile
│   │   └── reminder_call_screen.dart # Call-like reminder UI
│   ├── services/
│   │   ├── api_service.dart     # HTTP API calls
│   │   ├── alarm_service.dart   # Native alarm scheduling
│   │   ├── tts_service.dart     # Text-to-speech
│   │   └── background_service_simple.dart # Timer-based checker
│   └── main.dart                # App entry, navigator key
└── android/
    └── app/src/main/kotlin/
        ├── MainActivity.kt      # Flutter + MethodChannel
        ├── AlarmReceiver.kt     # Fires at alarm time
        ├── MedicineCallActivity.kt # Native call UI
        ├── NativeAlarmScheduler.kt # AlarmManager wrapper
        └── BootReceiver.kt      # Reschedule after reboot
```

### 4.1.2 Key Implementation Details

**Voice Conversation (journal_screen.dart)**
- Uses `speech_to_text` package for STT
- Manual mic control (tap to start, tap to stop)
- Sends conversation to backend on screen close
- TTS speaks AI replies using `flutter_tts`

**Medicine Alarm (alarm_service.dart + AlarmReceiver.kt)**
- Flutter schedules alarms via MethodChannel
- Native `AlarmManager.setExactAndAllowWhileIdle()` fires at exact time
- `MedicineCallActivity` shows on lock screen
- Logs adherence directly to backend via HTTP

## 4.2 Backend Implementation

### 4.2.1 Project Structure
```
silvermate-backend/
├── main.py              # FastAPI app, startup, CORS
├── config.py            # Environment variables
├── database.py          # SQLAlchemy connection
├── models.py            # Database models
├── schemas.py           # Pydantic request/response models
├── security.py          # JWT auth, password hashing
├── ai_service.py        # Gemini, Groq, Transformers
├── email_service.py     # SMTP email sending
└── routers/
    ├── auth.py          # Login, register, elder-login
    ├── elders.py        # Elder CRUD
    ├── reminders.py     # Reminder management
    ├── adherence.py     # Medicine log tracking
    ├── journal.py       # AI conversation, summaries
    └── reports.py       # Weekly report generation
```

### 4.2.2 AI Service Architecture
```python
# Priority chain for AI responses:
1. Google Gemini 1.5 Flash (primary)
   - 1500 req/day free tier
   - Best multilingual support
   
2. Groq LLaMA 3.1 8B (fallback)
   - Fast inference
   - Good English/Hindi support
   
3. Keyword-based rules (offline fallback)
   - No API dependency
   - Handles common phrases
```

## 4.3 Caregiver Dashboard Implementation

### 4.3.1 Project Structure
```
silvermate-dashboard/
├── src/
│   ├── api/
│   │   ├── client.js        # Axios with JWT interceptor
│   │   └── index.js         # All API functions
│   ├── context/
│   │   ├── AuthContext.jsx  # Login state
│   │   └── ElderContext.jsx # Elder list state
│   ├── pages/
│   │   ├── LoginPage.jsx    # Caregiver login
│   │   ├── OverviewPage.jsx # Dashboard charts
│   │   ├── EldersPage.jsx   # Elder management
│   │   ├── RemindersPage.jsx # Reminder scheduling
│   │   ├── JournalPage.jsx  # AI summaries
│   │   └── ReportsPage.jsx  # Weekly reports
│   └── components/
│       ├── Card.jsx         # Reusable card
│       ├── ElderTabs.jsx    # Elder selector
│       └── Badge.jsx        # Status badges
```

---

# Chapter 5 — Results & Discussion

## 5.1 Output Description

### 5.1.1 Elder App — Splash Screen
The app opens with a clean white screen featuring the Silver-Mate logo (elderly person emoji in a teal circle), app name in bold, and tagline "Caring Companion for Your Loved Ones". A teal loading bar indicates initialization.

### 5.1.2 Elder App — Login Screen
Elder enters their username and password (auto-generated by caregiver). The screen features a teal-themed design with large, accessible input fields and a prominent "Sign In" button.

### 5.1.3 Elder App — Home Screen
The home screen displays:
- Teal gradient header with elder's name and greeting
- Medicine reminder alert card (if reminders exist)
- 4 action cards: Talk to AI, Medicines, Music, Call Family
- Bottom navigation with Today/Home/Profile tabs

### 5.1.4 Elder App — AI Conversation
The journal screen shows a chat interface where:
- AI greets elder in their language (Hindi/Gujarati/etc.)
- Elder taps mic button to speak
- AI responds with contextual, warm replies
- Conversation is summarized when elder closes the screen

### 5.1.5 Elder App — Medicine Reminder
When alarm fires:
- Phone rings with alarm sound
- Full-screen call-like UI appears
- Elder's initial shown in pulsing avatar
- Medicine name displayed prominently
- Accept (green) and Decline (red) buttons
- On Accept: TTS asks "Did you take your medicine?"
- Yes/No buttons appear after question

### 5.1.6 Caregiver Dashboard — Overview
The overview page shows:
- 4 stat cards: Adherence %, Dominant Mood, Journal sessions, Missed doses
- Medicine adherence progress bar (30-day)
- 7-day adherence bar chart
- Mood distribution pie chart

### 5.1.7 Caregiver Dashboard — Journal Summaries
The journal page shows:
- Each session as a card with date and time
- One AI-generated English paragraph per session
- Example: "Jiya had a conversation with the AI companion today. She mentioned feeling tired and mentioned that she hadn't eaten well. She also talked about missing her daughter. The caregiver may want to check in with her about her appetite and emotional state."

### 5.1.8 Caregiver Dashboard — Weekly Reports
Auto-generated PDF reports showing:
- Medicine adherence percentage
- Taken/missed dose counts
- AI narrative summary
- Downloadable PDF

## 5.2 Performance Results

| Metric | Result |
|--------|--------|
| App startup time | ~2.5 seconds |
| AI response time (Gemini) | 1.5-3 seconds |
| Alarm accuracy | ±1 second of scheduled time |
| Dashboard refresh rate | 15 seconds |
| Report generation time | 3-5 seconds |
| Supported languages | 7 (Hindi, Gujarati, Marathi, Tamil, Telugu, Bengali, English) |

## 5.3 Testing Results

| Test Case | Expected | Result |
|-----------|----------|--------|
| Login with valid credentials | Navigate to home | ✅ Pass |
| Login with invalid credentials | Show error | ✅ Pass |
| Alarm fires at scheduled time | Ringtone + UI | ✅ Pass |
| Alarm fires when app closed | Ringtone + notification | ✅ Pass |
| AI responds in Hindi | Hindi response | ✅ Pass |
| AI responds in Gujarati | Gujarati response | ✅ Pass |
| Medicine log saved on Yes | DB entry created | ✅ Pass |
| Retry alarm on No | 5-min retry scheduled | ✅ Pass |
| Journal summary appears in dashboard | Summary card shown | ✅ Pass |
| Weekly report generated | PDF created + emailed | ✅ Pass |

## 5.4 Discussion

SilverMate successfully demonstrates that AI-powered elder care is feasible on affordable Android smartphones. The key achievements are:

1. **Voice-first interaction** works reliably for elderly users who struggle with typing
2. **Multilingual AI** using Gemini correctly responds in the elder's chosen language
3. **Exact-time alarms** using native Android AlarmManager fire reliably even when the app is killed
4. **Real-time dashboard** gives caregivers immediate visibility into elder wellbeing
5. **Automated summaries** reduce caregiver burden by converting conversations to readable English paragraphs

The main limitation encountered was device-specific STT quality — some Android manufacturers (Vivo, Xiaomi) have aggressive battery optimization that can interfere with background processes. This was mitigated by requesting battery optimization exemption and using native AlarmManager instead of Flutter-based timers.

---

# Conclusion

SilverMate addresses a critical gap in elderly care technology for the Indian market. By combining voice-first interaction, multilingual AI, medicine reminders, and caregiver monitoring in a single affordable platform, it provides a comprehensive solution for the growing elderly population.

The project demonstrates practical application of:
- Large Language Models (Google Gemini) for conversational AI
- Native Android development for reliable background alarms
- Real-time web dashboards for remote monitoring
- Automated report generation for caregiver communication

Future enhancements could include fall detection using phone accelerometers, emergency alert systems, WhatsApp integration for family notifications, and predictive health analytics based on long-term adherence patterns.

---

# References

1. World Health Organization. (2021). *Medication Adherence in Elderly Patients*. WHO Press.
2. IEEE. (2022). *Voice-Based Interfaces for Elderly Users: A Systematic Review*. IEEE Transactions on Human-Machine Systems.
3. Google. (2024). *Gemini API Documentation*. https://ai.google.dev/docs
4. Flutter Team. (2024). *Flutter Documentation*. https://flutter.dev/docs
5. FastAPI. (2024). *FastAPI Documentation*. https://fastapi.tiangolo.com
6. ACM. (2023). *Sentiment Analysis for Mental Health Monitoring Using NLP*. ACM Digital Library.
7. EMNLP. (2022). *Multilingual NLP for Indian Languages: Challenges and Solutions*.
8. Ministry of Statistics, India. (2021). *Elderly in India 2021 Report*. Government of India.
9. SQLAlchemy. (2024). *SQLAlchemy 2.0 Documentation*. https://docs.sqlalchemy.org
10. React. (2024). *React Documentation*. https://react.dev
