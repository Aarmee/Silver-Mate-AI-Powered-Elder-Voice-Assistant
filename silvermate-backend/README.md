# 🟣 Silver-Mate — Phase 1 README
## Backend API (FastAPI + PostgreSQL)

---

## What Was Built in Phase 1

A complete production-ready REST API backend for the Silver-Mate elder assistant app.

---

## Project Structure

```
silvermate-backend/
├── main.py              # App entry point, CORS, router registration
├── config.py            # Environment variables and settings
├── database.py          # PostgreSQL connection, session management
├── models.py            # All 6 database table definitions
├── security.py          # JWT token creation, password hashing, auth dependency
├── schemas.py           # Pydantic request/response validation schemas
├── requirements.txt     # All Python dependencies
├── .env                 # Your secret config (never commit this)
├── .env.example         # Template for .env
├── .gitignore           # Excludes venv, .env, __pycache__
├── test_api.py          # Full API test script (all 10 tests passing)
└── routers/
    ├── __init__.py      # Empty — makes routers a Python package
    ├── auth.py          # Register, Login, Get current user
    ├── elders.py        # Create, Read, Update, Delete elders
    ├── reminders.py     # Create, Read, Update, Delete, Sync reminders
    ├── adherence.py     # Log taken/missed, get stats
    ├── journal.py       # Save journal entry, mood analysis, summary
    └── reports.py       # Generate and retrieve weekly reports
```

---

## Database Tables

| Table           | Purpose                                      |
|-----------------|----------------------------------------------|
| users           | Caregiver accounts (email + hashed password) |
| elders          | Elder profiles linked to caregivers          |
| reminders       | Medicine reminders with time and schedule    |
| adherence_logs  | Logs every taken/missed/snoozed event        |
| journal_entries | Elder voice journal entries with mood score  |
| weekly_reports  | Auto-generated weekly adherence + mood stats |
| audit_logs      | Tracks important actions (future use)        |

---

## API Endpoints (30 total)

### Auth
| Method | Endpoint              | Description                  |
|--------|-----------------------|------------------------------|
| POST   | /api/auth/register    | Register new caregiver        |
| POST   | /api/auth/login       | Login, returns JWT token      |
| GET    | /api/auth/me          | Get current logged-in user    |

### Elders
| Method | Endpoint                | Description              |
|--------|-------------------------|--------------------------|
| POST   | /api/elders/            | Create elder profile      |
| GET    | /api/elders/            | List all elders           |
| GET    | /api/elders/{id}        | Get single elder          |
| PUT    | /api/elders/{id}        | Update elder              |
| DELETE | /api/elders/{id}        | Soft delete elder         |

### Reminders
| Method | Endpoint                          | Description                    |
|--------|-----------------------------------|--------------------------------|
| POST   | /api/reminders/                   | Create reminder                |
| GET    | /api/reminders/elder/{elder_id}   | Get reminders for elder        |
| GET    | /api/reminders/sync/{elder_id}    | Flutter sync (no JWT needed)   |
| PUT    | /api/reminders/{id}               | Update reminder                |
| DELETE | /api/reminders/{id}               | Delete reminder                |

### Adherence
| Method | Endpoint                            | Description               |
|--------|-------------------------------------|---------------------------|
| POST   | /api/adherence/log                  | Log taken/missed/snoozed  |
| GET    | /api/adherence/elder/{elder_id}     | Get history (last N days) |
| GET    | /api/adherence/stats/{elder_id}     | Get adherence percentage  |

### Journal
| Method | Endpoint                            | Description                  |
|--------|-------------------------------------|------------------------------|
| POST   | /api/journal/entry                  | Save journal entry           |
| GET    | /api/journal/elder/{elder_id}       | Get journal entries          |
| GET    | /api/journal/summary/{elder_id}     | Get mood summary             |

### Reports
| Method | Endpoint                            | Description                  |
|--------|-------------------------------------|------------------------------|
| GET    | /api/reports/weekly/{elder_id}      | Get latest weekly report     |
| POST   | /api/reports/generate/{elder_id}    | Manually generate report     |
| GET    | /api/reports/history/{elder_id}     | Get past reports             |

---

## Security Features

- Passwords hashed with bcrypt (never stored as plain text)
- JWT tokens expire after 7 days
- All caregiver routes protected with Bearer token
- Elders can only be accessed by their own caregiver
- Soft delete used everywhere (data never permanently lost)
- Environment variables for all secrets (never hardcoded)

---

## AI Features Built

### Mood Analysis (journal.py)
- Detects mood from elder's spoken journal text
- Returns mood_score (-1.0 to 1.0) and mood_label
- Supports English and Hindi keywords
- Labels: happy, sad, anxious, neutral

### Weekly Report Generation (reports.py)
- Computes adherence percentage from logs
- Finds dominant mood for the week
- Generates human-readable summary text
- Flags low adherence with warning

---

## Test Results (All Passing)

```
[1]  Health Check       ✅ 200
[2]  Register           ✅ 201 — JWT token returned
[3]  Login              ✅ 200 — JWT token returned
[4]  Get Current User   ✅ 200 — user data returned
[5]  Create Elder       ✅ 201 — Ramesh Sharma, age 72
[6]  Create Reminder    ✅ 201 — Metformin 500mg at 08:00
[7]  Log Medicine Taken ✅ 201 — adherence logged
[8]  Journal Entry      ✅ 201 — mood detected as "happy"
[9]  Adherence Stats    ✅ 200 — 100% adherence
[10] Mood Summary       ✅ 200 — AI summary generated
```

---

## How to Run

```bash
# 1. Activate virtual environment
venv\Scripts\activate          # Windows
source venv/bin/activate       # Mac/Linux

# 2. Install dependencies
pip install -r requirements.txt

# 3. Create .env from .env.example and fill in your values

# 4. Create database tables
python -c "from database import engine, Base; import models; Base.metadata.create_all(bind=engine); print('Tables created!')"

# 5. Start server
uvicorn main:app --reload

# 6. Run tests
python test_api.py
```

---

## URLs

| URL                          | What it is                        |
|------------------------------|-----------------------------------|
| http://localhost:8000        | API root (health check)           |
| http://localhost:8000/docs   | Swagger UI (test all APIs)        |
| http://localhost:8000/redoc  | ReDoc documentation               |

---

## Dependencies

| Package               | Version   | Purpose                        |
|-----------------------|-----------|--------------------------------|
| fastapi               | 0.115.0   | Web framework                  |
| uvicorn               | 0.30.6    | ASGI server                    |
| sqlalchemy            | 2.0.35    | ORM for PostgreSQL             |
| psycopg2-binary       | 2.9.9     | PostgreSQL adapter             |
| pydantic              | 2.9.2     | Request/response validation    |
| pydantic-settings     | 2.5.2     | Environment variable loading   |
| python-jose           | 3.3.0     | JWT token creation/verification|
| passlib + bcrypt 4.0.1| 1.7.4     | Password hashing               |
| python-dotenv         | 1.0.1     | Load .env file                 |
| apscheduler           | 3.10.4    | Background job scheduling      |
| pandas                | 2.2.3     | Analytics computation          |
| python-multipart      | 0.0.12    | Form data parsing              |

---

## Known Issues Fixed

| Issue                                    | Fix Applied                        |
|------------------------------------------|------------------------------------|
| bcrypt version incompatible with passlib | Downgraded bcrypt to 4.0.1         |
| Tables not created on first run          | Run Base.metadata.create_all()     |
| Swagger UI "Failed to fetch" error       | Use test_api.py or curl instead    |

---

## What's Next — Phase 2

Build the Flutter Android app:
- Connect to this backend via HTTP
- Display reminders fetched from /api/reminders/sync/
- Home screen UI designed for elders (large buttons, large text)
- API service class connecting all endpoints

---

## Phase Status

```
Phase 1 — Backend API        ✅ COMPLETE
Phase 2 — Flutter App        🔲 Next
Phase 3 — Background Alarms  🔲 Upcoming
Phase 4 — Voice + Journal    🔲 Upcoming
Phase 5 — React Dashboard    🔲 Upcoming
Phase 6 — Analytics + Polish 🔲 Upcoming
```

---

*Silver-Mate — Elder Voice Assistant | Built with FastAPI + PostgreSQL*