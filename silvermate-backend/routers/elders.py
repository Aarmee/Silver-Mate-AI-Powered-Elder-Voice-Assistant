import random
import string
import logging

from fastapi import APIRouter, Depends, HTTPException, BackgroundTasks
from sqlalchemy.orm import Session
from sqlalchemy import text
from typing import List

from database import get_db
from security import get_current_user, hash_password
import models
import schemas

logger = logging.getLogger(__name__)
router  = APIRouter()


# ── helpers ───────────────────────────────────────────────────────────────────
def _get_elder_or_404(elder_id: int, user: models.User, db: Session):
    elder = db.query(models.Elder).filter(
        models.Elder.id == elder_id,
        models.Elder.caregiver_id == user.id,
        models.Elder.is_active == True
    ).first()
    if not elder:
        raise HTTPException(status_code=404, detail="Elder not found")
    return elder


def _gen_username(name: str, db: Session) -> str:
    base = "".join(c for c in name.lower().split()[0] if c.isalpha())[:8]
    for _ in range(20):
        candidate = base + "".join(random.choices(string.digits, k=4))
        exists = db.execute(
            text("SELECT id FROM elders WHERE username=:u LIMIT 1"),
            {"u": candidate}
        ).fetchone()
        if not exists:
            return candidate
    return "elder" + "".join(random.choices(string.digits, k=6))


def _gen_password(length: int = 8) -> str:
    chars = "abcdefghjkmnpqrstuvwxyz23456789"
    return "".join(random.choices(chars, k=length))


def _creds_cols_exist(db: Session) -> bool:
    """Check if the credential columns were added via migration."""
    try:
        result = db.execute(text(
            "SELECT column_name FROM information_schema.columns "
            "WHERE table_name='elders' AND column_name='username' LIMIT 1"
        )).fetchone()
        return result is not None
    except Exception:
        return False


# ── Create Elder ──────────────────────────────────────────────────────────────
@router.post("/", status_code=201)
def create_elder(
    data: schemas.ElderCreate,
    background_tasks: BackgroundTasks,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    has_creds = _creds_cols_exist(db)

    if has_creds:
        # Generate credentials
        username   = _gen_username(data.name, db)
        plain_pass = _gen_password()
        hashed     = hash_password(plain_pass)

        elder = models.Elder(
            caregiver_id=current_user.id,
            name=data.name,
            age=data.age,
            phone_number=data.phone_number,
            language=data.language or "hi",
            username=username,
            app_password=plain_pass,
            app_password_hash=hashed,
        )
    else:
        # Credential columns not yet added — create elder without them
        # Tell user to run migration
        logger.warning("⚠️  Elder credential columns missing — run migrate_add_phone.py")
        elder = models.Elder(
            caregiver_id=current_user.id,
            name=data.name,
            age=data.age,
            phone_number=data.phone_number,
            language=data.language or "hi",
        )
        username   = None
        plain_pass = None

    db.add(elder)
    db.commit()
    db.refresh(elder)
    logger.info(f"✅ Elder created: {elder.name} (id={elder.id}, user={username})")

    # Email credentials to caregiver (non-blocking)
    if username and plain_pass:
        try:
            from email_service import send_elder_credentials_email
            background_tasks.add_task(
                send_elder_credentials_email,
                caregiver_name=current_user.name,
                caregiver_email=current_user.email,
                elder_name=elder.name,
                username=username,
                password=plain_pass,
            )
        except Exception as e:
            logger.warning(f"Credential email skipped: {e}")

    # Return credentials in response so dashboard can show them
    resp = {
        "id":           elder.id,
        "name":         elder.name,
        "age":          elder.age,
        "phone_number": elder.phone_number,
        "language":     elder.language,
        "is_active":    elder.is_active,
        "created_at":   elder.created_at.isoformat(),
    }
    if username:
        resp["username"]     = username
        resp["app_password"] = plain_pass
    return resp


# ── List Elders ───────────────────────────────────────────────────────────────
@router.get("/", response_model=List[schemas.ElderResponse])
def list_elders(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    return db.query(models.Elder).filter(
        models.Elder.caregiver_id == current_user.id,
        models.Elder.is_active == True,
    ).all()


# ── Get Elder ─────────────────────────────────────────────────────────────────
@router.get("/{elder_id}", response_model=schemas.ElderResponse)
def get_elder(
    elder_id: int,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    return _get_elder_or_404(elder_id, current_user, db)


# ── Update Elder ──────────────────────────────────────────────────────────────
@router.put("/{elder_id}", response_model=schemas.ElderResponse)
def update_elder(
    elder_id: int,
    data: schemas.ElderUpdate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    elder = _get_elder_or_404(elder_id, current_user, db)
    for field, value in data.model_dump(exclude_unset=True).items():
        setattr(elder, field, value)
    db.commit()
    db.refresh(elder)
    return elder


# ── Delete Elder (soft) ───────────────────────────────────────────────────────
@router.delete("/{elder_id}", status_code=204)
def delete_elder(
    elder_id: int,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    elder = _get_elder_or_404(elder_id, current_user, db)
    elder.is_active = False
    db.commit()


# ── Regenerate Credentials ────────────────────────────────────────────────────
@router.post("/{elder_id}/regenerate-credentials")
def regen_credentials(
    elder_id: int,
    background_tasks: BackgroundTasks,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    elder = _get_elder_or_404(elder_id, current_user, db)

    if not _creds_cols_exist(db):
        raise HTTPException(
            status_code=503,
            detail="Run migrate_add_phone.py first to enable elder credentials."
        )

    plain_pass            = _gen_password()
    elder.app_password    = plain_pass
    elder.app_password_hash = hash_password(plain_pass)
    db.commit()

    try:
        from email_service import send_elder_credentials_email
        background_tasks.add_task(
            send_elder_credentials_email,
            caregiver_name=current_user.name,
            caregiver_email=current_user.email,
            elder_name=elder.name,
            username=elder.username,
            password=plain_pass,
        )
    except Exception as e:
        logger.warning(f"Regen email skipped: {e}")

    return {"message": f"New credentials generated for {elder.name}. "
                       f"Email sent to {current_user.email}.",
            "username":     elder.username,
            "app_password": plain_pass}
