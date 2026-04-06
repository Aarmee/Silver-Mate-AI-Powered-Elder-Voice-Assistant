"""
models.py — Silver-Mate Database Models
Compatible with:
  - Old DB (no phone, no elder credentials) — before migration
  - Post-migration DB — after running migrate_add_phone.py
"""

from sqlalchemy import (
    Column, Integer, String, Boolean, Text,
    DateTime, Time, ForeignKey, Float, event
)
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from database import Base


# ── USERS (Caregivers) ────────────────────────────────────────────────────────
class User(Base):
    __tablename__ = "users"

    id            = Column(Integer, primary_key=True, index=True)
    email         = Column(String(255), unique=True, nullable=False, index=True)
    password_hash = Column(Text, nullable=False)
    name          = Column(String(100), nullable=False)
    # phone is nullable — added via migration. Column exists after migrate_add_phone.py
    phone         = Column(String(20), nullable=True)
    is_active     = Column(Boolean, default=True)
    created_at    = Column(DateTime(timezone=True), server_default=func.now())
    updated_at    = Column(DateTime(timezone=True), onupdate=func.now())

    elders = relationship("Elder", back_populates="caregiver",
                          cascade="all, delete-orphan")


# ── ELDERS ────────────────────────────────────────────────────────────────────
class Elder(Base):
    __tablename__ = "elders"

    id            = Column(Integer, primary_key=True, index=True)
    caregiver_id  = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"),
                           nullable=False, index=True)
    name          = Column(String(100), nullable=False)
    age           = Column(Integer)
    phone_number  = Column(String(20))
    fcm_token     = Column(Text)
    language      = Column(String(10), default="hi")

    # App login credentials — added via migration (nullable for old rows)
    username          = Column(String(50), unique=True, nullable=True, index=True)
    app_password      = Column(String(100), nullable=True)
    app_password_hash = Column(Text, nullable=True)

    is_active  = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())

    caregiver       = relationship("User",         back_populates="elders")
    reminders       = relationship("Reminder",     back_populates="elder",
                                   cascade="all, delete-orphan")
    journal_entries = relationship("JournalEntry", back_populates="elder",
                                   cascade="all, delete-orphan")
    adherence_logs  = relationship("AdherenceLog", back_populates="elder",
                                   cascade="all, delete-orphan")
    weekly_reports  = relationship("WeeklyReport", back_populates="elder",
                                   cascade="all, delete-orphan")


# ── REMINDERS ─────────────────────────────────────────────────────────────────
class Reminder(Base):
    __tablename__ = "reminders"

    id            = Column(Integer, primary_key=True, index=True)
    elder_id      = Column(Integer, ForeignKey("elders.id", ondelete="CASCADE"),
                           nullable=False, index=True)
    medicine_name = Column(String(200), nullable=False)
    reminder_time = Column(Time, nullable=False)
    days_of_week  = Column(String(20), default="1,2,3,4,5,6,7")
    is_recurring  = Column(Boolean, default=True)
    tts_message   = Column(Text)
    is_active     = Column(Boolean, default=True)
    created_at    = Column(DateTime(timezone=True), server_default=func.now())
    updated_at    = Column(DateTime(timezone=True), onupdate=func.now())

    elder          = relationship("Elder",        back_populates="reminders")
    adherence_logs = relationship("AdherenceLog", back_populates="reminder")


# ── ADHERENCE LOGS ────────────────────────────────────────────────────────────
class AdherenceLog(Base):
    __tablename__ = "adherence_logs"

    id              = Column(Integer, primary_key=True, index=True)
    elder_id        = Column(Integer, ForeignKey("elders.id",    ondelete="CASCADE"),
                             nullable=False, index=True)
    reminder_id     = Column(Integer, ForeignKey("reminders.id", ondelete="SET NULL"),
                             nullable=True)
    status          = Column(String(10), nullable=False)
    response_method = Column(String(10))
    logged_at       = Column(DateTime(timezone=True),
                             server_default=func.now(), index=True)

    elder    = relationship("Elder",    back_populates="adherence_logs")
    reminder = relationship("Reminder", back_populates="adherence_logs")


# ── JOURNAL ENTRIES ───────────────────────────────────────────────────────────
class JournalEntry(Base):
    __tablename__ = "journal_entries"

    id          = Column(Integer, primary_key=True, index=True)
    elder_id    = Column(Integer, ForeignKey("elders.id", ondelete="CASCADE"),
                         nullable=False, index=True)
    raw_text    = Column(Text, nullable=False)
    mood_score  = Column(Float)
    mood_label  = Column(String(20))
    ai_summary  = Column(Text)
    recorded_at = Column(DateTime(timezone=True),
                         server_default=func.now(), index=True)

    elder = relationship("Elder", back_populates="journal_entries")


# ── WEEKLY REPORTS ────────────────────────────────────────────────────────────
class WeeklyReport(Base):
    __tablename__ = "weekly_reports"

    id                = Column(Integer, primary_key=True, index=True)
    elder_id          = Column(Integer, ForeignKey("elders.id", ondelete="CASCADE"),
                               nullable=False, index=True)
    week_start        = Column(DateTime(timezone=True), nullable=False)
    week_end          = Column(DateTime(timezone=True), nullable=False)
    total_reminders   = Column(Integer, default=0)
    taken_count       = Column(Integer, default=0)
    missed_count      = Column(Integer, default=0)
    adherence_percent = Column(Float, default=0.0)
    avg_mood_score    = Column(Float)
    dominant_mood     = Column(String(20))
    summary_text      = Column(Text)
    pdf_path          = Column(Text, nullable=True)
    generated_at      = Column(DateTime(timezone=True), server_default=func.now())

    elder = relationship("Elder", back_populates="weekly_reports")


# ── AUDIT LOGS ────────────────────────────────────────────────────────────────
class AuditLog(Base):
    __tablename__ = "audit_logs"

    id         = Column(Integer, primary_key=True, index=True)
    user_id    = Column(Integer, ForeignKey("users.id", ondelete="SET NULL"),
                        nullable=True)
    action     = Column(String(100), nullable=False)
    entity     = Column(String(50))
    entity_id  = Column(Integer)
    details    = Column(Text)
    created_at = Column(DateTime(timezone=True),
                        server_default=func.now(), index=True)
