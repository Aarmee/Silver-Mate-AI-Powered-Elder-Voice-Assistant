# Silver-Mate — Setup Guide
## Email + Sarvam AI Configuration

---

## 1. Get Sarvam AI API Key (5 minutes)

1. Go to **https://dashboard.sarvam.ai**
2. Sign up / Log in
3. Click **API Keys** → **Create New Key**
4. Copy the key

Add to your backend `.env`:
```
SARVAM_API_KEY=your_key_here
```

**What Sarvam replaces in Silver-Mate:**
| Old                  | New (Sarvam)                    | Why better                                    |
|----------------------|---------------------------------|-----------------------------------------------|
| OpenAI Whisper (STT) | Sarvam Saarika v2.5             | Native Indian languages, code-mixing support  |
| flutter_tts (TTS)    | Sarvam Bulbul v3                | Natural voices for hi/mr/gu/ta/te/bn          |
| Groq llama (chat)    | Sarvam-M                        | Natively trained on 10 Indian languages       |

**Supported languages:**
`hi` Hindi · `mr` Marathi · `gu` Gujarati · `ta` Tamil · `te` Telugu
`bn` Bengali · `kn` Kannada · `ml` Malayalam · `pa` Punjabi · `en` English (Indian)

---

## 2. Set Up Gmail Email (5 minutes)

Silver-Mate sends 3 types of emails:
- Welcome email to caregiver on registration
- Elder credentials email when elder is added
- Weekly PDF health report every Sunday 8 AM

### Steps:

**a) Enable 2-Step Verification on your Gmail**
- Go to: **https://myaccount.google.com/security**
- Enable "2-Step Verification" if not already on

**b) Create an App Password**
- Go to: **https://myaccount.google.com/apppasswords**
- Click "Select app" → **Mail**
- Click "Select device" → **Other (Custom name)**
- Type: `SilverMate`
- Click **Generate**
- Copy the **16-character password shown** (e.g. `abcd efgh ijkl mnop`)

**c) Add to .env**
```env
SMTP_USER=yourgmail@gmail.com
SMTP_PASSWORD=abcdefghijklmnop    # 16 chars, remove spaces
EMAIL_FROM=SilverMate <yourgmail@gmail.com>
EMAIL_ENABLED=true
```

### Test email is working:
```bash
# After starting backend, register a caregiver on dashboard
# You should receive a welcome email within 30 seconds
```

---

## 3. Complete .env Example

```env
# Database
DATABASE_URL=postgresql://postgres:password@localhost:5432/silvermate

# JWT
SECRET_KEY=your-64-char-random-string-here

# Sarvam AI (PRIMARY — get from dashboard.sarvam.ai)
SARVAM_API_KEY=your_sarvam_key

# Gemini (for journal summaries + PDF reports)
GEMINI_API_KEY=your_gemini_key

# Groq (intent detection fallback)
GROQ_API_KEY=your_groq_key

# Email
SMTP_USER=yourgmail@gmail.com
SMTP_PASSWORD=abcdefghijklmnop
EMAIL_FROM=SilverMate <yourgmail@gmail.com>
EMAIL_ENABLED=true

# App
DEBUG=true
REPORTS_DIR=reports_pdf
```

---

## 4. Install + Run

```bash
# Install dependencies
pip install -r requirements.txt

# Start backend
uvicorn main:app --host 0.0.0.0 --port 8000 --reload

# Dashboard
cd silvermate-dashboard
npm install && npm run dev

# Flutter — update IP in config/app_config.dart
# static const String baseUrl = 'http://YOUR_LAPTOP_IP:8000';
flutter run
```

---

## 5. Priority Chain (what gets used)

```
STT:  Sarvam Saarika v2.5  →  Groq Whisper  →  OpenAI Whisper
TTS:  Sarvam Bulbul v3     →  flutter_tts (on-device)
Chat: Sarvam-M             →  Groq llama-3.1  →  rule-based fallback
Mood: Transformers HF      →  keyword rules
Summary/Report: Gemini     →  template fallback
Email: Gmail SMTP          →  (no fallback, logs warning if unconfigured)
PDF:   reportlab            →  (skipped if import fails)
```

Everything works even if only some keys are set. The more keys you add, the better the quality.
