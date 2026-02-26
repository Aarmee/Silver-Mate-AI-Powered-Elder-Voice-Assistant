from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List

from database import get_db
from security import get_current_user
import models
import schemas

router = APIRouter()


def verify_elder_ownership(elder_id: int, user: models.User, db: Session) -> models.Elder:
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == user.id,
        models.Elder.is_active == True
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")
    return elder


@router.post("/", response_model=schemas.ReminderResponse, status_code=201)
def create_reminder(
    data: schemas.ReminderCreate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    verify_elder_ownership(data.elder_id, current_user, db)

    reminder = models.Reminder(
        elder_id=data.elder_id,
        medicine_name=data.medicine_name,
        reminder_time=data.reminder_time,
        days_of_week=data.days_of_week,
        is_recurring=data.is_recurring,
        tts_message=data.tts_message
    )
    db.add(reminder)
    db.commit()
    db.refresh(reminder)
    return reminder


@router.get("/elder/{elder_id}", response_model=List[schemas.ReminderResponse])
def get_reminders_for_elder(
    elder_id: int,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    verify_elder_ownership(elder_id, current_user, db)
    return db.query(models.Reminder).filter(
        models.Reminder.elder_id == elder_id,
        models.Reminder.is_active == True
    ).order_by(models.Reminder.reminder_time).all()


@router.get("/sync/{elder_id}", response_model=List[schemas.ReminderResponse])
def sync_reminders(
    elder_id: int,
    db: Session = Depends(get_db)
    # NOTE: No auth here — Flutter app uses elder_id to sync
    # In production: add device token verification
):
    """Flutter app calls this to sync reminders. No caregiver JWT needed."""
    return db.query(models.Reminder).filter(
        models.Reminder.elder_id == elder_id,
        models.Reminder.is_active == True
    ).order_by(models.Reminder.reminder_time).all()


@router.put("/{reminder_id}", response_model=schemas.ReminderResponse)
def update_reminder(
    reminder_id: int,
    data: schemas.ReminderUpdate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    reminder = db.query(models.Reminder).join(models.Elder).filter(
        models.Reminder.id == reminder_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not reminder:
        raise HTTPException(status_code=404, detail="Reminder not found")

    update_data = data.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(reminder, field, value)
    db.commit()
    db.refresh(reminder)
    return reminder


@router.delete("/{reminder_id}", status_code=204)
def delete_reminder(
    reminder_id: int,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    reminder = db.query(models.Reminder).join(models.Elder).filter(
        models.Reminder.id == reminder_id,
        models.Elder.caregiver_id == current_user.id
    ).first()
    if not reminder:
        raise HTTPException(status_code=404, detail="Reminder not found")
    reminder.is_active = False
    db.commit()