from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List

from database import get_db
from security import get_current_user
import models
import schemas

router = APIRouter()


def get_elder_or_404(elder_id: int, user: models.User, db: Session) -> models.Elder:
    """Helper: get elder that belongs to current caregiver, or raise 404."""
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == user.id,
        models.Elder.is_active == True
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")
    return elder


@router.post("/", response_model=schemas.ElderResponse, status_code=201)
def create_elder(
    data: schemas.ElderCreate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    import time
    import logging
    logger = logging.getLogger(__name__)
    
    start = time.time()
    logger.info(f"Creating elder: {data.name}")
    
    elder = models.Elder(
        caregiver_id=current_user.id,
        name=data.name,
        age=data.age,
        phone_number=data.phone_number,
        language=data.language or "en"
    )
    
    db_start = time.time()
    db.add(elder)
    db.commit()
    # db.refresh(elder) removed - not needed, elder already has all data
    db_time = time.time() - db_start
    
    total_time = time.time() - start
    logger.info(f"Elder created in {total_time:.2f}s (DB: {db_time:.2f}s)")
    
    return elder


@router.get("/", response_model=List[schemas.ElderResponse])
def list_elders(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    return db.query(models.Elder).filter(
        models.Elder.caregiver_id == current_user.id,
        models.Elder.is_active == True
    ).all()


@router.get("/{elder_id}", response_model=schemas.ElderResponse)
def get_elder(
    elder_id: int,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    return get_elder_or_404(elder_id, current_user, db)


@router.put("/{elder_id}", response_model=schemas.ElderResponse)
def update_elder(
    elder_id: int,
    data: schemas.ElderUpdate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    elder = get_elder_or_404(elder_id, current_user, db)
    update_data = data.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(elder, field, value)
    db.commit()
    db.refresh(elder)
    return elder


@router.delete("/{elder_id}", status_code=204)
def delete_elder(
    elder_id: int,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    elder = get_elder_or_404(elder_id, current_user, db)
    elder.is_active = False   # soft delete
    db.commit()