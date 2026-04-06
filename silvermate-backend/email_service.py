"""
email_service.py — Silver-Mate Email Service
Sends:
  1. Welcome email to caregiver on registration
  2. Elder credentials email when caregiver adds an elder
  3. Weekly PDF report email (with attachment) to caregiver
"""

import smtplib
import logging
import os
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from email.mime.base import MIMEBase
from email import encoders
from typing import Optional

from config import settings

logger = logging.getLogger(__name__)


def _send(to: str, subject: str, html_body: str, attachment_path: Optional[str] = None) -> bool:
    """Low-level mailer. Returns True on success, False on failure."""
    if not settings.EMAIL_ENABLED:
        logger.info(f"📧 [EMAIL DISABLED] Would send '{subject}' to {to}")
        return True

    if not settings.SMTP_USER or not settings.SMTP_PASSWORD:
        logger.warning("⚠️ SMTP credentials not configured — skipping email")
        return False

    try:
        msg = MIMEMultipart("alternative")
        msg["From"]    = settings.EMAIL_FROM
        msg["To"]      = to
        msg["Subject"] = subject
        msg.attach(MIMEText(html_body, "html"))

        # Attach PDF if provided
        if attachment_path and os.path.exists(attachment_path):
            with open(attachment_path, "rb") as f:
                part = MIMEBase("application", "octet-stream")
                part.set_payload(f.read())
            encoders.encode_base64(part)
            filename = os.path.basename(attachment_path)
            part.add_header("Content-Disposition", f'attachment; filename="{filename}"')
            msg.attach(part)

        with smtplib.SMTP(settings.SMTP_HOST, settings.SMTP_PORT) as server:
            server.ehlo()
            server.starttls()
            server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
            server.sendmail(settings.SMTP_USER, to, msg.as_string())

        logger.info(f"✅ Email sent: '{subject}' → {to}")
        return True

    except Exception as e:
        logger.error(f"❌ Email failed to {to}: {e}")
        return False


# ── 1. Caregiver Welcome Email ─────────────────────────────────────────────────
def send_welcome_email(caregiver_name: str, caregiver_email: str) -> bool:
    subject = "Welcome to Silver-Mate! 🟣"
    html = f"""
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"></head>
<body style="font-family:'Segoe UI',Arial,sans-serif;background:#f4f4f8;margin:0;padding:0;">
  <div style="max-width:560px;margin:32px auto;background:#ffffff;border-radius:16px;overflow:hidden;box-shadow:0 4px 20px rgba(0,0,0,0.08);">
    <!-- Header -->
    <div style="background:linear-gradient(135deg,#6d48e5,#4830c4);padding:32px 36px;text-align:center;">
      <h1 style="color:#fff;font-size:28px;margin:0;letter-spacing:-0.5px;">🟣 Silver-Mate</h1>
      <p style="color:rgba(255,255,255,0.8);margin:8px 0 0;font-size:14px;">Caring for your elders, together</p>
    </div>
    <!-- Body -->
    <div style="padding:32px 36px;">
      <h2 style="color:#1a1a2e;font-size:20px;margin:0 0 12px;">Welcome, {caregiver_name}! 👋</h2>
      <p style="color:#444;line-height:1.7;font-size:15px;">
        Your Silver-Mate caregiver account is ready. You can now:
      </p>
      <ul style="color:#444;line-height:2;font-size:14px;padding-left:20px;">
        <li>Add elders under your care from the dashboard</li>
        <li>Set medicine reminders and schedules</li>
        <li>View daily mood and journal insights</li>
        <li>Receive weekly AI-generated health reports</li>
      </ul>
      <div style="background:#f0ecff;border-radius:10px;padding:16px 20px;margin:20px 0;">
        <p style="color:#6d48e5;font-size:13px;font-weight:700;margin:0 0 4px;text-transform:uppercase;letter-spacing:0.5px;">Your Dashboard</p>
        <p style="color:#1a1a2e;font-size:14px;margin:0;">Log in at <a href="http://localhost:3000" style="color:#6d48e5;">Silver-Mate Dashboard</a> and start by adding your elders.</p>
      </div>
      <p style="color:#888;font-size:13px;margin-top:28px;">
        Need help? Reply to this email and we'll assist you.
      </p>
    </div>
    <!-- Footer -->
    <div style="background:#f8f8fc;padding:16px 36px;text-align:center;border-top:1px solid #eee;">
      <p style="color:#aaa;font-size:12px;margin:0;">Silver-Mate · Elder Care Platform · Built with ❤️</p>
    </div>
  </div>
</body>
</html>
"""
    return _send(caregiver_email, subject, html)


# ── 2. Elder Credentials Email ──────────────────────────────────────────────────
def send_elder_credentials_email(
    caregiver_name: str,
    caregiver_email: str,
    elder_name: str,
    username: str,
    password: str
) -> bool:
    subject = f"Elder Registered Successfully — {elder_name}"
    html = f"""
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"></head>
<body style="font-family:'Segoe UI',Arial,sans-serif;background:#f4f4f8;margin:0;padding:0;">
  <div style="max-width:560px;margin:32px auto;background:#ffffff;border-radius:16px;overflow:hidden;box-shadow:0 4px 20px rgba(0,0,0,0.08);">
    <!-- Header -->
    <div style="background:linear-gradient(135deg,#0ba899,#0874b4);padding:32px 36px;text-align:center;">
      <h1 style="color:#fff;font-size:28px;margin:0;letter-spacing:-0.5px;">🟣 Silver-Mate</h1>
      <p style="color:rgba(255,255,255,0.85);margin:8px 0 0;font-size:14px;">Elder Registration Confirmation</p>
    </div>
    <!-- Body -->
    <div style="padding:32px 36px;">
      <p style="color:#444;line-height:1.7;font-size:15px;margin:0 0 8px;">Dear <strong>{caregiver_name}</strong>,</p>
      <p style="color:#444;line-height:1.7;font-size:15px;">
        The elder you registered — <strong>{elder_name}</strong> — now has access to the <strong>Silver-Mate App</strong>.
      </p>

      <!-- Credentials box -->
      <div style="background:#0d0d1a;border-radius:12px;padding:22px 28px;margin:24px 0;border:1px solid #2a2a4a;">
        <p style="color:#9d84ff;font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:1px;margin:0 0 14px;">App Login Credentials</p>
        <table style="width:100%;border-collapse:collapse;">
          <tr>
            <td style="color:#666;font-size:13px;padding:6px 0;width:90px;">Elder Name</td>
            <td style="color:#eeeeff;font-size:14px;font-weight:600;">{elder_name}</td>
          </tr>
          <tr>
            <td style="color:#666;font-size:13px;padding:6px 0;">Username</td>
            <td style="color:#22d48e;font-size:16px;font-weight:800;font-family:monospace;">{username}</td>
          </tr>
          <tr>
            <td style="color:#666;font-size:13px;padding:6px 0;">Password</td>
            <td style="color:#9d84ff;font-size:16px;font-weight:800;font-family:monospace;">{password}</td>
          </tr>
        </table>
      </div>

      <p style="color:#444;line-height:1.7;font-size:14px;">
        Please help <strong>{elder_name}</strong> log in to the Silver-Mate app using these credentials.
        The app is available on their Android phone.
      </p>

      <div style="background:#fff8e6;border-left:4px solid #f5ab2a;padding:12px 16px;border-radius:0 8px 8px 0;margin:18px 0;">
        <p style="color:#8a6200;font-size:13px;margin:0;font-weight:600;">⚠️ Keep these credentials safe</p>
        <p style="color:#8a6200;font-size:12px;margin:4px 0 0;">Do not share this email with others. These credentials give access to {elder_name}'s app.</p>
      </div>

      <p style="color:#888;font-size:13px;margin-top:20px;">
        You can view and manage {elder_name}'s profile, reminders, and reports from your caregiver dashboard.
      </p>
    </div>
    <!-- Footer -->
    <div style="background:#f8f8fc;padding:16px 36px;text-align:center;border-top:1px solid #eee;">
      <p style="color:#aaa;font-size:12px;margin:0;">Silver-Mate · Elder Care Platform · Built with ❤️</p>
    </div>
  </div>
</body>
</html>
"""
    return _send(caregiver_email, subject, html)


# ── 3. Weekly Report Email ──────────────────────────────────────────────────────
def send_weekly_report_email(
    caregiver_name: str,
    caregiver_email: str,
    elder_name: str,
    adherence_percent: float,
    taken: int,
    total: int,
    missed: int,
    dominant_mood: str,
    journal_count: int,
    summary_text: str,
    week_start: str,
    week_end: str,
    pdf_path: Optional[str] = None
) -> bool:
    subject = f"Weekly Health Report — {elder_name} ({week_start} to {week_end})"

    # Adherence colour
    if adherence_percent >= 80:
        adher_color = "#22d48e"
        adher_label = "Excellent"
    elif adherence_percent >= 60:
        adher_color = "#f5ab2a"
        adher_label = "Moderate"
    else:
        adher_color = "#ff5589"
        adher_label = "Needs Attention"

    html = f"""
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"></head>
<body style="font-family:'Segoe UI',Arial,sans-serif;background:#f4f4f8;margin:0;padding:0;">
  <div style="max-width:600px;margin:32px auto;background:#ffffff;border-radius:16px;overflow:hidden;box-shadow:0 4px 20px rgba(0,0,0,0.08);">
    <!-- Header -->
    <div style="background:linear-gradient(135deg,#6d48e5,#4830c4);padding:28px 36px;">
      <h1 style="color:#fff;font-size:22px;margin:0;">🟣 Silver-Mate Weekly Report</h1>
      <p style="color:rgba(255,255,255,0.8);margin:6px 0 0;font-size:13px;">{week_start} — {week_end}</p>
    </div>

    <!-- Elder name banner -->
    <div style="background:#f0ecff;padding:14px 36px;border-bottom:1px solid #e0d8ff;">
      <p style="margin:0;font-size:16px;color:#6d48e5;font-weight:700;">👴 {elder_name}</p>
      <p style="margin:2px 0 0;font-size:12px;color:#888;">Report for caregiver: {caregiver_name}</p>
    </div>

    <div style="padding:28px 36px;">
      <!-- Stats grid -->
      <h3 style="color:#1a1a2e;font-size:13px;font-weight:700;text-transform:uppercase;letter-spacing:0.8px;margin:0 0 14px;">Medicine Adherence</h3>
      <table style="width:100%;border-collapse:collapse;margin-bottom:24px;">
        <tr>
          <td style="padding:10px;background:#f8f8fc;border-radius:10px;text-align:center;width:25%;">
            <div style="font-size:26px;font-weight:800;color:{adher_color};">{adherence_percent}%</div>
            <div style="font-size:11px;color:#888;margin-top:2px;">{adher_label}</div>
          </td>
          <td style="width:8px;"></td>
          <td style="padding:10px;background:#f8f8fc;border-radius:10px;text-align:center;width:25%;">
            <div style="font-size:26px;font-weight:800;color:#22d48e;">{taken}</div>
            <div style="font-size:11px;color:#888;margin-top:2px;">Taken</div>
          </td>
          <td style="width:8px;"></td>
          <td style="padding:10px;background:#f8f8fc;border-radius:10px;text-align:center;width:25%;">
            <div style="font-size:26px;font-weight:800;color:#ff5589;">{missed}</div>
            <div style="font-size:11px;color:#888;margin-top:2px;">Missed</div>
          </td>
          <td style="width:8px;"></td>
          <td style="padding:10px;background:#f8f8fc;border-radius:10px;text-align:center;width:25%;">
            <div style="font-size:26px;font-weight:800;color:#9d84ff;">{total}</div>
            <div style="font-size:11px;color:#888;margin-top:2px;">Total</div>
          </td>
        </tr>
      </table>

      <!-- Mood & Journal -->
      <h3 style="color:#1a1a2e;font-size:13px;font-weight:700;text-transform:uppercase;letter-spacing:0.8px;margin:0 0 14px;">Wellbeing Summary</h3>
      <table style="width:100%;border-collapse:collapse;margin-bottom:24px;">
        <tr>
          <td style="padding:10px;background:#f8f8fc;border-radius:10px;text-align:center;width:48%;">
            <div style="font-size:22px;font-weight:800;color:#9d84ff;text-transform:capitalize;">{dominant_mood}</div>
            <div style="font-size:11px;color:#888;margin-top:2px;">Dominant Mood</div>
          </td>
          <td style="width:8px;"></td>
          <td style="padding:10px;background:#f8f8fc;border-radius:10px;text-align:center;width:48%;">
            <div style="font-size:22px;font-weight:800;color:#0ba899;">{journal_count}</div>
            <div style="font-size:11px;color:#888;margin-top:2px;">Voice Sessions</div>
          </td>
        </tr>
      </table>

      <!-- AI Narrative -->
      <h3 style="color:#1a1a2e;font-size:13px;font-weight:700;text-transform:uppercase;letter-spacing:0.8px;margin:0 0 10px;">✨ AI Observations</h3>
      <div style="background:#f0ecff;border-left:4px solid #6d48e5;padding:16px 18px;border-radius:0 10px 10px 0;margin-bottom:24px;">
        <p style="color:#2a1a6e;font-size:14px;line-height:1.75;margin:0;font-style:italic;">{summary_text}</p>
      </div>

      {"<p style='color:#888;font-size:13px;margin:0;'>📎 A detailed PDF report is attached to this email.</p>" if pdf_path else ""}
    </div>

    <!-- Footer -->
    <div style="background:#f8f8fc;padding:16px 36px;text-align:center;border-top:1px solid #eee;">
      <p style="color:#aaa;font-size:12px;margin:0;">Silver-Mate · Elder Care Platform · Built with ❤️</p>
    </div>
  </div>
</body>
</html>
"""
    return _send(caregiver_email, subject, html, attachment_path=pdf_path)
