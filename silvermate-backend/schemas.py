from pydantic import BaseModel, EmailStr, field_validator
from typing import Optional, List
from datetime import datetime, time


# ── Auth ──────────────────────────────────────────────────────────────────────
class RegisterRequest(BaseModel):
    email:    EmailStr
    password: str
    name:     str
    phone:    Optional[str] = None      # optional — won't break old clients

    @field_validator("password")
    @classmethod
    def pw_strength(cls, v):
        if len(v) < 8:
            raise ValueError("Password must be at least 8 characters")
        return v

    @field_validator("name")
    @classmethod
    def name_ok(cls, v):
        if not v.strip():
            raise ValueError("Name cannot be empty")
        return v.strip()


class LoginRequest(BaseModel):
    email:    EmailStr
    password: str


class TokenResponse(BaseModel):
    access_token: str
    token_type:   str = "bearer"
    user_id:      int
    user_name:    str


# ── Elder App Login ───────────────────────────────────────────────────────────
class ElderLoginRequest(BaseModel):
    username: str
    password: str


class ElderTokenResponse(BaseModel):
    access_token: str
    token_type:   str = "bearer"
    elder_id:     int
    elder_name:   str
    language:     str
    caregiver_id: int


# ── Elder ─────────────────────────────────────────────────────────────────────
class ElderCreate(BaseModel):
    name:         str
    age:          Optional[int]  = None
    phone_number: Optional[str]  = None
    language:     Optional[str]  = "hi"

    @field_validator("name")
    @classmethod
    def name_ok(cls, v):
        v = v.strip()
        if len(v) < 2:
            raise ValueError("Elder name must be at least 2 characters")
        return v

    @field_validator("age")
    @classmethod
    def age_ok(cls, v):
        if v is not None and not (0 <= v <= 150):
            raise ValueError("Age must be 0–150")
        return v


class ElderUpdate(BaseModel):
    name:         Optional[str]  = None
    age:          Optional[int]  = None
    phone_number: Optional[str]  = None
    fcm_token:    Optional[str]  = None
    language:     Optional[str]  = None


class ElderResponse(BaseModel):
    id:           int
    name:         str
    age:          Optional[int]
    phone_number: Optional[str]
    language:     str
    is_active:    bool
    created_at:   datetime

    class Config:
        from_attributes = True


# ── Reminders ─────────────────────────────────────────────────────────────────
class ReminderCreate(BaseModel):
    elder_id:      int
    medicine_name: str
    reminder_time: time
    days_of_week:  Optional[str]  = "1,2,3,4,5,6,7"
    is_recurring:  Optional[bool] = True
    tts_message:   Optional[str]  = None

    @field_validator("medicine_name")
    @classmethod
    def med_ok(cls, v):
        if not v.strip():
            raise ValueError("Medicine name cannot be empty")
        return v.strip()


class ReminderUpdate(BaseModel):
    medicine_name: Optional[str]  = None
    reminder_time: Optional[time] = None
    days_of_week:  Optional[str]  = None
    is_recurring:  Optional[bool] = None
    tts_message:   Optional[str]  = None
    is_active:     Optional[bool] = None


class ReminderResponse(BaseModel):
    id:            int
    elder_id:      int
    medicine_name: str
    reminder_time: time
    days_of_week:  str
    is_recurring:  bool
    tts_message:   Optional[str]
    is_active:     bool
    created_at:    datetime

    class Config:
        from_attributes = True


# ── Adherence ─────────────────────────────────────────────────────────────────
class AdherenceLogCreate(BaseModel):
    elder_id:        int
    reminder_id:     Optional[int] = None
    status:          str
    response_method: Optional[str] = "button"

    @field_validator("status")
    @classmethod
    def status_ok(cls, v):
        if v not in ("taken", "missed", "snoozed"):
            raise ValueError("Status must be taken, missed, or snoozed")
        return v


class AdherenceLogResponse(BaseModel):
    id:              int
    elder_id:        int
    reminder_id:     Optional[int]
    status:          str
    response_method: Optional[str]
    logged_at:       datetime

    class Config:
        from_attributes = True


class AdherenceStats(BaseModel):
    elder_id:          int
    total:             int
    taken:             int
    missed:            int
    snoozed:           int
    adherence_percent: float


# ── Journal ───────────────────────────────────────────────────────────────────
class JournalCreate(BaseModel):
    elder_id:  int
    raw_text:  str
    language:  str = "hi"

    @field_validator("raw_text")
    @classmethod
    def text_ok(cls, v):
        if not v.strip():
            raise ValueError("Journal text cannot be empty")
        return v.strip()


class JournalResponse(BaseModel):
    id:          int
    elder_id:    int
    raw_text:    str
    mood_score:  Optional[float]
    mood_label:  Optional[str]
    ai_summary:  Optional[str]
    recorded_at: datetime

    class Config:
        from_attributes = True


class ConversationTurnRequest(BaseModel):
    elder_id:  int
    text:      str
    language:  str              = "hi"
    context:   Optional[List[dict]] = []


class ConversationTurnResponse(BaseModel):
    reply:      str
    intent:     str
    tts_text:   str
    save_entry: bool


# ── Reports ───────────────────────────────────────────────────────────────────
class WeeklyReportResponse(BaseModel):
    id:                int
    elder_id:          int
    week_start:        datetime
    week_end:          datetime
    total_reminders:   int
    taken_count:       int
    missed_count:      int
    adherence_percent: float
    avg_mood_score:    Optional[float]
    dominant_mood:     Optional[str]
    summary_text:      Optional[str]
    generated_at:      datetime

    class Config:
        from_attributes = True
