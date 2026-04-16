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
    """Low-level mailer. Uses Resend API if key set, otherwise Gmail SMTP."""
    if not settings.EMAIL_ENABLED:
        logger.info(f"📧 [EMAIL DISABLED] Would send '{subject}' to {to}")
        return True

    # ── Resend API (works on all cloud platforms, no SMTP port issues) ────────
    if settings.RESEND_API_KEY:
        try:
            import resend
            resend.api_key = settings.RESEND_API_KEY

            params: dict = {
                "from": settings.EMAIL_FROM or "SilverMate <onboarding@resend.dev>",
                "to": [to],
                "subject": subject,
                "html": html_body,
            }

            # Attach PDF if provided
            if attachment_path and os.path.exists(attachment_path):
                import base64
                with open(attachment_path, "rb") as f:
                    content = base64.b64encode(f.read()).decode()
                params["attachments"] = [{
                    "filename": os.path.basename(attachment_path),
                    "content": content,
                }]

            resend.Emails.send(params)
            logger.info(f"✅ Resend email sent: '{subject}' → {to}")
            return True
        except Exception as e:
            logger.error(f"❌ Resend failed: {e} — falling back to SMTP")

    # ── Gmail SMTP fallback ───────────────────────────────────────────────────
    if not settings.SMTP_USER or not settings.SMTP_PASSWORD:
        logger.warning("⚠️ No email credentials configured — skipping email")
        return False

    try:
        msg = MIMEMultipart("alternative")
        msg["From"]    = settings.EMAIL_FROM
        msg["To"]      = to
        msg["Subject"] = subject
        msg.attach(MIMEText(html_body, "html"))

        if attachment_path and os.path.exists(attachment_path):
            with open(attachment_path, "rb") as f:
                part = MIMEBase("application", "octet-stream")
                part.set_payload(f.read())
            encoders.encode_base64(part)
            filename = os.path.basename(attachment_path)
            part.add_header("Content-Disposition", f'attachment; filename="{filename}"')
            msg.attach(part)

        # Port 465 = SSL, Port 587 = STARTTLS
        if settings.SMTP_PORT == 465:
            with smtplib.SMTP_SSL(settings.SMTP_HOST, settings.SMTP_PORT) as server:
                server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
                server.sendmail(settings.SMTP_USER, to, msg.as_string())
        else:
            with smtplib.SMTP(settings.SMTP_HOST, settings.SMTP_PORT) as server:
                server.ehlo()
                server.starttls()
                server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
                server.sendmail(settings.SMTP_USER, to, msg.as_string())

        logger.info(f"✅ SMTP email sent: '{subject}' → {to}")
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


# ── 4. SOS Alert Email ──────────────────────────────────────────────────────────
def send_sos_alert_email(
    caregiver_name: str,
    caregiver_email: str,
    elder_name: str,
    timestamp: str,
    latitude: float = None,
    longitude: float = None,
) -> bool:
    subject = f"Silver-Mate: {elder_name} needs your attention"

    # Build location section
    if latitude is not None and longitude is not None:
        maps_url = f"https://www.google.com/maps?q={latitude},{longitude}"
        location_html = f"""
      <div style="background:#f0fdf4;border:1px solid #bbf7d0;border-radius:12px;padding:16px 20px;margin:16px 0;">
        <p style="color:#166534;font-size:14px;font-weight:600;margin:0 0 8px;">📍 Current Location</p>
        <p style="color:#15803d;font-size:13px;margin:0 0 10px;">
          {latitude:.5f}, {longitude:.5f}
        </p>
        <a href="{maps_url}" style="display:inline-block;background:#16a34a;color:#fff;padding:10px 20px;border-radius:8px;text-decoration:none;font-weight:600;font-size:13px;">
          Open in Google Maps →
        </a>
      </div>"""
    else:
        location_html = """
      <div style="background:#fafafa;border:1px solid #e5e7eb;border-radius:10px;padding:12px 16px;margin:16px 0;">
        <p style="color:#6b7280;font-size:13px;margin:0;">📍 Location unavailable — GPS may be off on the device.</p>
      </div>"""

    html = f"""
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"></head>
<body style="font-family:'Segoe UI',Arial,sans-serif;background:#f4f4f8;margin:0;padding:0;">
  <div style="max-width:540px;margin:32px auto;background:#ffffff;border-radius:16px;overflow:hidden;box-shadow:0 4px 20px rgba(0,0,0,0.07);">

    <!-- Header -->
    <div style="background:linear-gradient(135deg,#0D9488,#14B8A6);padding:28px 36px;">
      <h1 style="color:#fff;font-size:22px;margin:0;font-weight:700;">🟣 Silver-Mate</h1>
      <p style="color:rgba(255,255,255,0.85);margin:6px 0 0;font-size:14px;">Elder Care Companion</p>
    </div>

    <!-- Body -->
    <div style="padding:28px 36px;">
      <p style="color:#374151;font-size:15px;line-height:1.7;margin:0 0 16px;">
        Dear <strong>{caregiver_name}</strong>,
      </p>
      <p style="color:#374151;font-size:15px;line-height:1.7;margin:0 0 20px;">
        <strong>{elder_name}</strong> has tapped the help button on their Silver-Mate app.
        They may need your attention — please check in with them when you can.
      </p>

      <!-- Info box -->
      <div style="background:#f8fafc;border:1px solid #e2e8f0;border-radius:12px;padding:16px 20px;margin-bottom:8px;">
        <table style="width:100%;border-collapse:collapse;">
          <tr>
            <td style="color:#6b7280;font-size:13px;padding:6px 0;width:100px;">Elder</td>
            <td style="color:#111827;font-size:14px;font-weight:600;">{elder_name}</td>
          </tr>
          <tr>
            <td style="color:#6b7280;font-size:13px;padding:6px 0;">Time</td>
            <td style="color:#111827;font-size:14px;font-weight:600;">{timestamp}</td>
          </tr>
        </table>
      </div>

      {location_html}

      <p style="color:#6b7280;font-size:13px;line-height:1.6;margin-top:20px;">
        A quick call or visit will help reassure {elder_name}. If everything is fine,
        no further action is needed.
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


# ── 5. Missed Medicine Alert Email ─────────────────────────────────────────────
def send_missed_medicine_alert_email(
    caregiver_name: str,
    caregiver_email: str,
    elder_name: str,
    missed_count: int,
    date_str: str,
) -> bool:
    subject = f"⚠️ Medicine Alert — {elder_name} missed {missed_count} dose(s) today"
    html = f"""
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"></head>
<body style="font-family:'Segoe UI',Arial,sans-serif;background:#f4f4f8;margin:0;padding:0;">
  <div style="max-width:560px;margin:32px auto;background:#ffffff;border-radius:16px;overflow:hidden;box-shadow:0 4px 20px rgba(0,0,0,0.08);">
    <div style="background:linear-gradient(135deg,#d97706,#92400e);padding:28px 36px;text-align:center;">
      <h1 style="color:#fff;font-size:26px;margin:0;">⚠️ Medicine Alert</h1>
      <p style="color:rgba(255,255,255,0.85);margin:8px 0 0;font-size:14px;">Silver-Mate Health Monitoring</p>
    </div>
    <div style="padding:32px 36px;">
      <p style="color:#444;font-size:15px;line-height:1.7;">Dear <strong>{caregiver_name}</strong>,</p>
      <div style="background:#fffbeb;border:2px solid #fcd34d;border-radius:12px;padding:20px 24px;margin:20px 0;">
        <p style="color:#92400e;font-size:17px;font-weight:700;margin:0 0 6px;">
          {elder_name} missed <span style="color:#dc2626;">{missed_count} medicine dose(s)</span> today
        </p>
        <p style="color:#78350f;font-size:13px;margin:0;">Date: {date_str}</p>
      </div>
      <p style="color:#444;font-size:14px;line-height:1.7;">
        Please check in with {elder_name} and ensure they take their remaining medicines on time.
        Consistent medicine adherence is important for their health.
      </p>
    </div>
    <div style="background:#f8f8fc;padding:16px 36px;text-align:center;border-top:1px solid #eee;">
      <p style="color:#aaa;font-size:12px;margin:0;">Silver-Mate · Elder Care Platform · Built with ❤️</p>
    </div>
  </div>
</body>
</html>
"""
    return _send(caregiver_email, subject, html)
