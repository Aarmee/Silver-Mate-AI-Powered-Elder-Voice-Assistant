"""
pdf_service.py — Silver-Mate PDF Report Generator
Clean, non-overlapping layout using ReportLab.
"""

import os
import logging
from datetime import datetime
from typing import Optional, List

logger = logging.getLogger(__name__)


def generate_weekly_pdf(
    elder_name: str,
    caregiver_name: str,
    week_start: str,
    week_end: str,
    adherence_percent: float,
    taken: int,
    missed: int,
    snoozed: int,
    total: int,
    dominant_mood: str,
    avg_mood_score: Optional[float],
    journal_count: int,
    summary_text: str,
    recent_summaries: Optional[List[str]] = None,
    output_dir: str = "reports_pdf"
) -> Optional[str]:
    try:
        from reportlab.lib.pagesizes import A4
        from reportlab.lib import colors
        from reportlab.lib.units import cm
        from reportlab.platypus import (
            SimpleDocTemplate, Paragraph, Spacer, Table,
            TableStyle, HRFlowable, KeepTogether
        )
        from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
        from reportlab.lib.enums import TA_CENTER, TA_LEFT, TA_RIGHT

        os.makedirs(output_dir, exist_ok=True)

        safe_name = "".join(c for c in elder_name if c.isalnum() or c == '_').replace(' ', '_')
        timestamp  = datetime.now().strftime("%Y%m%d_%H%M%S")
        filename   = f"SilverMate_Report_{safe_name}_{timestamp}.pdf"
        filepath   = os.path.join(output_dir, filename)

        W, H = A4
        doc = SimpleDocTemplate(
            filepath, pagesize=A4,
            leftMargin=1.8*cm, rightMargin=1.8*cm,
            topMargin=1.5*cm, bottomMargin=1.5*cm
        )

        # ── Colors ────────────────────────────────────────────────────────────
        TEAL    = colors.HexColor("#14B8A6")
        TEAL_DK = colors.HexColor("#0D9488")
        WHITE   = colors.white
        DARK    = colors.HexColor("#0F172A")
        GRAY    = colors.HexColor("#64748B")
        LGRAY   = colors.HexColor("#F1F5F9")
        GREEN   = colors.HexColor("#10B981")
        RED     = colors.HexColor("#EF4444")
        AMBER   = colors.HexColor("#F59E0B")
        TEAL_BG = colors.HexColor("#F0FDFB")
        BORDER  = colors.HexColor("#E2E8F0")

        styles = getSampleStyleSheet()
        PW = 17.4 * cm  # usable page width

        def sty(name, **kw):
            return ParagraphStyle(name, parent=styles["Normal"], **kw)

        # ── Styles ────────────────────────────────────────────────────────────
        s_title   = sty("title",   fontSize=20, textColor=WHITE,  fontName="Helvetica-Bold", alignment=TA_CENTER, leading=26)
        s_sub     = sty("sub",     fontSize=10, textColor=colors.HexColor("#CCFBF1"), alignment=TA_CENTER, leading=14)
        s_h2      = sty("h2",      fontSize=12, textColor=TEAL_DK, fontName="Helvetica-Bold", spaceBefore=4, spaceAfter=4)
        s_body    = sty("body",    fontSize=10, textColor=DARK,   leading=15, spaceAfter=3)
        s_small   = sty("small",   fontSize=9,  textColor=GRAY,   leading=13)
        s_italic  = sty("italic",  fontSize=10, textColor=DARK,   leading=16, fontName="Helvetica-Oblique")
        s_num_big = sty("num_big", fontSize=26, textColor=TEAL_DK, fontName="Helvetica-Bold", alignment=TA_CENTER, leading=30)
        s_num_lbl = sty("num_lbl", fontSize=9,  textColor=GRAY,   alignment=TA_CENTER, leading=12)
        s_footer  = sty("footer",  fontSize=8,  textColor=GRAY,   alignment=TA_CENTER)

        story = []

        # ── Header banner ─────────────────────────────────────────────────────
        hdr = Table(
            [[Paragraph("Silver-Mate", s_title)],
             [Paragraph("Daily Health Report", s_sub)]],
            colWidths=[PW]
        )
        hdr.setStyle(TableStyle([
            ("BACKGROUND",  (0,0), (-1,-1), TEAL_DK),
            ("TOPPADDING",  (0,0), (-1,-1), 14),
            ("BOTTOMPADDING",(0,0),(-1,-1), 14),
            ("LEFTPADDING", (0,0), (-1,-1), 16),
            ("RIGHTPADDING",(0,0), (-1,-1), 16),
        ]))
        story.append(hdr)
        story.append(Spacer(1, 0.4*cm))

        # ── Info row ──────────────────────────────────────────────────────────
        info = Table([
            [Paragraph(f"<b>Elder:</b> {elder_name}", s_body),
             Paragraph(f"<b>Caregiver:</b> {caregiver_name}", s_body),
             Paragraph(f"<b>Period:</b> {week_start} – {week_end}", s_body)],
        ], colWidths=[PW/3]*3)
        info.setStyle(TableStyle([
            ("BACKGROUND",   (0,0), (-1,-1), TEAL_BG),
            ("TOPPADDING",   (0,0), (-1,-1), 8),
            ("BOTTOMPADDING",(0,0), (-1,-1), 8),
            ("LEFTPADDING",  (0,0), (-1,-1), 10),
            ("RIGHTPADDING", (0,0), (-1,-1), 10),
            ("LINEBELOW",    (0,0), (-1,-1), 1, BORDER),
        ]))
        story.append(info)
        story.append(Spacer(1, 0.5*cm))

        # ── Section: Medicine Adherence ───────────────────────────────────────
        story.append(Paragraph("💊  Medicine Adherence", s_h2))
        story.append(HRFlowable(width="100%", thickness=1, color=BORDER, spaceAfter=8))

        adher_color = GREEN if adherence_percent >= 80 else AMBER if adherence_percent >= 60 else RED
        s_pct = sty("pct", fontSize=30, textColor=adher_color, fontName="Helvetica-Bold", alignment=TA_CENTER, leading=34)

        stats = Table([
            [Paragraph(f"{adherence_percent:.0f}%", s_pct),
             Paragraph(str(taken),  sty("t", fontSize=26, textColor=GREEN, fontName="Helvetica-Bold", alignment=TA_CENTER, leading=30)),
             Paragraph(str(missed), sty("m", fontSize=26, textColor=RED,   fontName="Helvetica-Bold", alignment=TA_CENTER, leading=30)),
             Paragraph(str(total),  sty("to",fontSize=26, textColor=TEAL_DK,fontName="Helvetica-Bold",alignment=TA_CENTER, leading=30))],
            [Paragraph("Adherence", s_num_lbl),
             Paragraph("Taken",     s_num_lbl),
             Paragraph("Missed",    s_num_lbl),
             Paragraph("Total",     s_num_lbl)],
        ], colWidths=[PW/4]*4, rowHeights=[40, 20])
        stats.setStyle(TableStyle([
            ("BACKGROUND",   (0,0), (-1,-1), LGRAY),
            ("TOPPADDING",   (0,0), (-1,-1), 8),
            ("BOTTOMPADDING",(0,0), (-1,-1), 8),
            ("ALIGN",        (0,0), (-1,-1), "CENTER"),
            ("VALIGN",       (0,0), (-1,-1), "MIDDLE"),
            ("LINEBELOW",    (0,0), (-1,0),  0.5, BORDER),
        ]))
        story.append(stats)
        story.append(Spacer(1, 0.5*cm))

        # ── Section: Emotional Wellbeing ──────────────────────────────────────
        story.append(Paragraph("😊  Emotional Wellbeing", s_h2))
        story.append(HRFlowable(width="100%", thickness=1, color=BORDER, spaceAfter=8))

        mood_color = colors.HexColor("#10B981") if dominant_mood == "happy" else \
                     colors.HexColor("#EF4444") if dominant_mood == "sad" else \
                     colors.HexColor("#F59E0B") if dominant_mood == "anxious" else TEAL_DK

        mood_stats = Table([
            [Paragraph(dominant_mood.capitalize(),
                       sty("md", fontSize=22, textColor=mood_color, fontName="Helvetica-Bold", alignment=TA_CENTER, leading=26)),
             Paragraph(f"{avg_mood_score:.2f}" if avg_mood_score is not None else "—",
                       sty("ms", fontSize=22, textColor=TEAL_DK, fontName="Helvetica-Bold", alignment=TA_CENTER, leading=26)),
             Paragraph(str(journal_count),
                       sty("jc", fontSize=22, textColor=TEAL_DK, fontName="Helvetica-Bold", alignment=TA_CENTER, leading=26))],
            [Paragraph("Dominant Mood",  s_num_lbl),
             Paragraph("Avg Score",      s_num_lbl),
             Paragraph("Voice Sessions", s_num_lbl)],
        ], colWidths=[PW/3]*3, rowHeights=[36, 20])
        mood_stats.setStyle(TableStyle([
            ("BACKGROUND",   (0,0), (-1,-1), LGRAY),
            ("TOPPADDING",   (0,0), (-1,-1), 8),
            ("BOTTOMPADDING",(0,0), (-1,-1), 8),
            ("ALIGN",        (0,0), (-1,-1), "CENTER"),
            ("VALIGN",       (0,0), (-1,-1), "MIDDLE"),
            ("LINEBELOW",    (0,0), (-1,0),  0.5, BORDER),
        ]))
        story.append(mood_stats)
        story.append(Spacer(1, 0.5*cm))

        # ── Section: AI Observations ──────────────────────────────────────────
        story.append(Paragraph("✨  AI Observations", s_h2))
        story.append(HRFlowable(width="100%", thickness=1, color=BORDER, spaceAfter=8))

        narr = Table(
            [[Paragraph(summary_text, s_italic)]],
            colWidths=[PW]
        )
        narr.setStyle(TableStyle([
            ("BACKGROUND",   (0,0), (-1,-1), TEAL_BG),
            ("TOPPADDING",   (0,0), (-1,-1), 12),
            ("BOTTOMPADDING",(0,0), (-1,-1), 12),
            ("LEFTPADDING",  (0,0), (-1,-1), 14),
            ("RIGHTPADDING", (0,0), (-1,-1), 14),
            ("LINEBEFORE",   (0,0), (-1,-1), 4, TEAL),
        ]))
        story.append(narr)
        story.append(Spacer(1, 0.5*cm))

        # ── Section: Journal Summaries ────────────────────────────────────────
        if recent_summaries:
            story.append(Paragraph("📖  Recent Journal Insights", s_h2))
            story.append(HRFlowable(width="100%", thickness=1, color=BORDER, spaceAfter=8))
            for i, s in enumerate(recent_summaries[:4], 1):
                entry = Table(
                    [[Paragraph(f"<b>{i}.</b>  {s}", s_body)]],
                    colWidths=[PW]
                )
                entry.setStyle(TableStyle([
                    ("BACKGROUND",   (0,0), (-1,-1), LGRAY),
                    ("TOPPADDING",   (0,0), (-1,-1), 8),
                    ("BOTTOMPADDING",(0,0), (-1,-1), 8),
                    ("LEFTPADDING",  (0,0), (-1,-1), 12),
                    ("RIGHTPADDING", (0,0), (-1,-1), 12),
                    ("LINEBELOW",    (0,0), (-1,-1), 0.5, BORDER),
                ]))
                story.append(entry)
                story.append(Spacer(1, 0.15*cm))
            story.append(Spacer(1, 0.3*cm))

        # ── Footer ────────────────────────────────────────────────────────────
        story.append(HRFlowable(width="100%", thickness=0.5, color=BORDER))
        story.append(Spacer(1, 0.2*cm))
        story.append(Paragraph(
            f"Silver-Mate · AI-Powered Elder Care · Generated {datetime.now().strftime('%d %b %Y %H:%M')} · Confidential",
            s_footer
        ))

        doc.build(story)
        logger.info(f"✅ PDF generated: {filepath}")
        return filepath

    except ImportError:
        logger.error("❌ reportlab not installed. Run: pip install reportlab")
        return None
    except Exception as e:
        logger.error(f"❌ PDF generation failed: {e}")
        import traceback; traceback.print_exc()
        return None
