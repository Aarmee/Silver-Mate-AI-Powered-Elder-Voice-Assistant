"""
insert_demo_data.py
────────────────────
Inserts 2 days of realistic dummy data for elder "Raj":
  - Adherence logs (taken / missed)
  - Journal entries with AI summaries

Usage:
  cd silvermate-backend
  .\\venv\\Scripts\\python.exe insert_demo_data.py
"""

import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from datetime import datetime, timedelta, timezone
from database import SessionLocal, engine, Base
import models

Base.metadata.create_all(bind=engine)
db = SessionLocal()

try:
    # ── Find elder named "Raj" ────────────────────────────────────────────────
    elder = db.query(models.Elder).filter(
        models.Elder.name.ilike("%raj%"),
        models.Elder.is_active == True
    ).first()

    if not elder:
        print("❌ No active elder named 'Raj' found in the database.")
        print("   Please create the elder from the dashboard first, then re-run this script.")
        sys.exit(1)

    print(f"✅ Found elder: {elder.name} (id={elder.id})")

    now = datetime.now(timezone.utc)

    # ── Find or create a dummy reminder for Raj ───────────────────────────────
    reminder = db.query(models.Reminder).filter(
        models.Reminder.elder_id == elder.id,
        models.Reminder.is_active == True
    ).first()

    if not reminder:
        from datetime import time as dtime
        reminder = models.Reminder(
            elder_id=elder.id,
            medicine_name="Metformin 500mg",
            reminder_time=dtime(8, 0),
            days_of_week="1,2,3,4,5,6,7",
            is_recurring=True,
            tts_message="Time to take your Metformin tablet",
            is_active=True
        )
        db.add(reminder)
        db.flush()
        print(f"   Created reminder: {reminder.medicine_name}")
    else:
        print(f"   Using existing reminder: {reminder.medicine_name}")

    # ── Adherence logs — Day 1 (yesterday) ───────────────────────────────────
    day1 = now - timedelta(days=1)
    adherence_day1 = [
        ("taken",  day1.replace(hour=8,  minute=5)),   # Morning — taken
        ("taken",  day1.replace(hour=13, minute=10)),  # Afternoon — taken
        ("missed", day1.replace(hour=20, minute=0)),   # Night — missed
    ]

    # ── Adherence logs — Day 2 (today) ───────────────────────────────────────
    day2 = now
    adherence_day2 = [
        ("taken",  day2.replace(hour=8,  minute=3)),   # Morning — taken
        ("taken",  day2.replace(hour=13, minute=15)),  # Afternoon — taken
        ("taken",  day2.replace(hour=20, minute=0)),   # Night — taken
    ]

    all_logs = adherence_day1 + adherence_day2
    inserted_logs = 0
    for status, logged_at in all_logs:
        log = models.AdherenceLog(
            elder_id=elder.id,
            reminder_id=reminder.id,
            status=status,
            response_method="app",
            logged_at=logged_at
        )
        db.add(log)
        inserted_logs += 1

    print(f"   Inserted {inserted_logs} adherence logs")

    # ── Journal entries ───────────────────────────────────────────────────────
    journals = [
        {
            "raw_text": (
                "Aaj mujhe bahut accha lag raha hai. Subah walk pe gaya tha, "
                "thodi thand thi lekin maza aaya. Dawa bhi samay pe li. "
                "Beta ka phone aaya tha, usse baat karke dil khush ho gaya."
            ),
            "mood_score": 0.82,
            "mood_label": "happy",
            "ai_summary": (
                "Raj had a positive day — went for a morning walk despite the cold, "
                "took his medicine on time, and felt emotionally uplifted after speaking "
                "with his son. Overall mood was cheerful and energetic."
            ),
            "recorded_at": day1.replace(hour=19, minute=30),
        },
        {
            "raw_text": (
                "Aaj thoda thaka hua feel ho raha tha. Lunch ke baad neend aa gayi. "
                "Shaam ko TV dekha, news mein kuch acha nahi tha. "
                "Raat ki dawa yaad se li. Kal doctor ke paas jaana hai."
            ),
            "mood_score": 0.55,
            "mood_label": "neutral",
            "ai_summary": (
                "Raj felt slightly fatigued today and took an afternoon nap. "
                "He watched TV in the evening but found the news unsettling. "
                "He remembered to take his night medicine and has a doctor's appointment tomorrow."
            ),
            "recorded_at": day2.replace(hour=21, minute=0),
        },
    ]

    inserted_journals = 0
    for j in journals:
        entry = models.JournalEntry(
            elder_id=elder.id,
            raw_text=j["raw_text"],
            mood_score=j["mood_score"],
            mood_label=j["mood_label"],
            ai_summary=j["ai_summary"],
            recorded_at=j["recorded_at"],
        )
        db.add(entry)
        inserted_journals += 1

    print(f"   Inserted {inserted_journals} journal entries")

    db.commit()

    print("\n✅ Demo data inserted successfully for Raj!")
    print("   Now run: .\\venv\\Scripts\\python.exe demo_send_report_now.py")

except Exception as e:
    db.rollback()
    print(f"\n❌ Error: {e}")
    import traceback; traceback.print_exc()
finally:
    db.close()
