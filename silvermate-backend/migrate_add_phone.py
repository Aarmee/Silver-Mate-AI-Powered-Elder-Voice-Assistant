"""
migrate_add_phone.py
────────────────────
Run this ONCE to add the missing 'phone' column to your existing users table.

Usage:
    cd silvermate-backend
    python migrate_add_phone.py

Safe to run multiple times — checks if column exists first.
"""

import psycopg2
import sys
import os

# ── Read DATABASE_URL from .env if present ────────────────────────────────────
db_url = os.environ.get("DATABASE_URL", "")

if not db_url:
    # Try reading .env file manually
    env_path = os.path.join(os.path.dirname(__file__), ".env")
    if os.path.exists(env_path):
        with open(env_path) as f:
            for line in f:
                line = line.strip()
                if line.startswith("DATABASE_URL="):
                    db_url = line.split("=", 1)[1].strip().strip('"').strip("'")
                    break

if not db_url:
    db_url = "postgresql://postgres:password@localhost:5432/silvermate"
    print(f"⚠️  No DATABASE_URL found, using default: {db_url}")

print(f"📦 Connecting to: {db_url}")

try:
    conn   = psycopg2.connect(db_url)
    cursor = conn.cursor()

    # ── Check if phone column already exists ──────────────────────────────────
    cursor.execute("""
        SELECT column_name
        FROM information_schema.columns
        WHERE table_name = 'users' AND column_name = 'phone'
    """)
    exists = cursor.fetchone()

    if exists:
        print("✅ Column 'users.phone' already exists — nothing to do.")
    else:
        print("🔧 Adding 'phone' column to users table...")
        cursor.execute("""
            ALTER TABLE users
            ADD COLUMN phone VARCHAR(20) DEFAULT NULL
        """)
        conn.commit()
        print("✅ Column 'users.phone' added successfully!")

    # ── Also add elder credential columns if missing ──────────────────────────
    for col, coltype in [
        ("username",          "VARCHAR(50) UNIQUE"),
        ("app_password",      "VARCHAR(100)"),
        ("app_password_hash", "TEXT"),
    ]:
        cursor.execute(f"""
            SELECT column_name
            FROM information_schema.columns
            WHERE table_name = 'elders' AND column_name = '{col}'
        """)
        if cursor.fetchone():
            print(f"✅ Column 'elders.{col}' already exists.")
        else:
            print(f"🔧 Adding 'elders.{col}'...")
            cursor.execute(f"ALTER TABLE elders ADD COLUMN {col} {coltype}")
            conn.commit()
            print(f"✅ Column 'elders.{col}' added!")

    # ── Add pdf_path to weekly_reports if missing ─────────────────────────────
    cursor.execute("""
        SELECT column_name FROM information_schema.columns
        WHERE table_name = 'weekly_reports' AND column_name = 'pdf_path'
    """)
    if cursor.fetchone():
        print("✅ Column 'weekly_reports.pdf_path' already exists.")
    else:
        print("🔧 Adding 'weekly_reports.pdf_path'...")
        cursor.execute("ALTER TABLE weekly_reports ADD COLUMN pdf_path TEXT")
        conn.commit()
        print("✅ Column 'weekly_reports.pdf_path' added!")

    cursor.close()
    conn.close()
    print("\n🎉 Migration complete! You can now restart the backend.")

except Exception as e:
    print(f"\n❌ Migration failed: {e}")
    print("\nMake sure:")
    print("  1. PostgreSQL is running")
    print("  2. DATABASE_URL in .env is correct")
    print("  3. The 'silvermate' database exists")
    sys.exit(1)
