from fastapi import APIRouter, Depends, HTTPException, status, BackgroundTasks
from sqlalchemy.orm import Session
from sqlalchemy import text
import logging

from database import get_db
from security import hash_password, verify_password, create_access_token, get_current_user
import models
import schemas

logger = logging.getLogger(__name__)
router  = APIRouter()


# ── helpers ───────────────────────────────────────────────────────────────────
def _col_exists(db: Session, table: str, col: str) -> bool:
    try:
        r = db.execute(text(
            "SELECT column_name FROM information_schema.columns "
            "WHERE table_name=:t AND column_name=:c"
        ), {"t": table, "c": col}).fetchone()
        return r is not None
    except Exception:
        return False


# ── Caregiver Register ────────────────────────────────────────────────────────
@router.post("/register", response_model=schemas.TokenResponse, status_code=201)
def register(
    data: schemas.RegisterRequest,
    background_tasks: BackgroundTasks,
    db: Session = Depends(get_db),
):
    # Use raw SQL — avoids selecting phone if column missing
    existing = db.execute(
        text("SELECT id FROM users WHERE email=:e LIMIT 1"),
        {"e": data.email}
    ).fetchone()
    if existing:
        raise HTTPException(status_code=400, detail="Email already registered")

    pw_hash   = hash_password(data.password)
    has_phone = _col_exists(db, "users", "phone")

    if has_phone and data.phone:
        row = db.execute(
            text("INSERT INTO users(email,password_hash,name,phone,is_active) "
                 "VALUES(:e,:p,:n,:ph,true) RETURNING id,name"),
            {"e": data.email, "p": pw_hash, "n": data.name, "ph": data.phone}
        ).fetchone()
    else:
        row = db.execute(
            text("INSERT INTO users(email,password_hash,name,is_active) "
                 "VALUES(:e,:p,:n,true) RETURNING id,name"),
            {"e": data.email, "p": pw_hash, "n": data.name}
        ).fetchone()

    db.commit()
    uid, uname = row[0], row[1]
    logger.info(f"✅ Caregiver registered: {data.email} (id={uid})")

    try:
        from email_service import send_welcome_email
        background_tasks.add_task(send_welcome_email,
                                  caregiver_name=uname,
                                  caregiver_email=data.email)
    except Exception as e:
        logger.warning(f"Welcome email skipped: {e}")

    token = create_access_token({"sub": str(uid)})
    return schemas.TokenResponse(access_token=token, user_id=uid, user_name=uname)


# ── Caregiver Login ───────────────────────────────────────────────────────────
@router.post("/login", response_model=schemas.TokenResponse)
def login(data: schemas.LoginRequest, db: Session = Depends(get_db)):
    row = db.execute(
        text("SELECT id,name,password_hash FROM users "
             "WHERE email=:e AND is_active=true LIMIT 1"),
        {"e": data.email}
    ).fetchone()

    if not row or not verify_password(data.password, row[2]):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED,
                            detail="Incorrect email or password")

    token = create_access_token({"sub": str(row[0])})
    return schemas.TokenResponse(access_token=token,
                                 user_id=row[0], user_name=row[1])


# ── Get current caregiver ─────────────────────────────────────────────────────
@router.get("/me")
def get_me(current_user: models.User = Depends(get_current_user)):
    return {"id": current_user.id, "email": current_user.email,
            "name": current_user.name, "created_at": current_user.created_at}


# ── Elder App Login (Flutter) ─────────────────────────────────────────────────
@router.post("/elder-login", response_model=schemas.ElderTokenResponse)
def elder_login(data: schemas.ElderLoginRequest, db: Session = Depends(get_db)):
    """
    Flutter app calls this with username + password (auto-generated credentials).
    Returns a JWT scoped to the elder.
    """
    # Check if elder credential columns exist (they do after migration)
    if not _col_exists(db, "elders", "username"):
        raise HTTPException(
            status_code=503,
            detail="Elder credentials not set up yet. "
                   "Run migrate_add_phone.py then re-add the elder from the dashboard."
        )

    row = db.execute(
        text("SELECT id, name, language, caregiver_id, app_password_hash "
             "FROM elders WHERE username=:u AND is_active=true LIMIT 1"),
        {"u": data.username}
    ).fetchone()

    if not row:
        raise HTTPException(status_code=401, detail="Invalid username or password")

    elder_id, elder_name, language, caregiver_id, pw_hash = row

    if not pw_hash or not verify_password(data.password, pw_hash):
        raise HTTPException(status_code=401, detail="Invalid username or password")

    token = create_access_token({
        "sub":  f"elder:{elder_id}",
        "role": "elder",
        "eid":  elder_id,
    })
    logger.info(f"✅ Elder logged in: {elder_name} (id={elder_id})")
    return schemas.ElderTokenResponse(
        access_token=token,
        elder_id=elder_id,
        elder_name=elder_name,
        language=language or "hi",
        caregiver_id=caregiver_id,
    )


# ── List elders (Flutter elder-select) ───────────────────────────────────────
@router.get("/my-elders")
def my_elders(current_user: models.User = Depends(get_current_user),
              db: Session = Depends(get_db)):
    rows = db.execute(
        text("SELECT id,name,language FROM elders "
             "WHERE caregiver_id=:c AND is_active=true"),
        {"c": current_user.id}
    ).fetchall()
    return [{"id": r[0], "name": r[1], "language": r[2]} for r in rows]
