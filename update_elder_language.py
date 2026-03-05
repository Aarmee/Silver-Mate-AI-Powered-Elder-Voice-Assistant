"""
Update elder's language in database
Usage: python update_elder_language.py <elder_id> <language_code>
Example: python update_elder_language.py 4 hi
"""

import sys
from database import SessionLocal
from models import Elder

if len(sys.argv) != 3:
    print("Usage: python update_elder_language.py <elder_id> <language_code>")
    print("Example: python update_elder_language.py 4 hi")
    print("\nLanguage codes:")
    print("  en = English")
    print("  hi = Hindi")
    print("  mr = Marathi")
    print("  gu = Gujarati")
    print("  ta = Tamil")
    print("  te = Telugu")
    print("  bn = Bengali")
    sys.exit(1)

elder_id = int(sys.argv[1])
language = sys.argv[2]

valid_languages = ['en', 'hi', 'mr', 'gu', 'ta', 'te', 'bn']
if language not in valid_languages:
    print(f"❌ Invalid language code: {language}")
    print(f"Valid codes: {', '.join(valid_languages)}")
    sys.exit(1)

db = SessionLocal()

elder = db.query(Elder).filter(Elder.id == elder_id).first()

if not elder:
    print(f"❌ Elder with ID {elder_id} not found!")
    db.close()
    sys.exit(1)

print(f"\nUpdating elder: {elder.name}")
print(f"  Old language: {elder.language}")
print(f"  New language: {language}")

elder.language = language
db.commit()

print(f"\n✅ Successfully updated {elder.name}'s language to {language}!")
print("\nNow restart your Flutter app to see the changes.")

db.close()
