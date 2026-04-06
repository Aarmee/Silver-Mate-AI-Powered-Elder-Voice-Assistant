"""
pdf_service.py — Silver-Mate PDF Report Generator
Generates a styled weekly PDF report for the caregiver.
Uses reportlab (pure Python, no browser/wkhtmltopdf needed).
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
    """
    Generate a PDF weekly report.
    Returns the file path on success, None on failure.
    """
    try:
        from reportlab.lib.pagesizes import A4
        from reportlab.lib import colors
        from reportlab.lib.units import cm
        from reportlab.platypus import (
            SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, HRFlowable
        )
        from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
        from reportlab.lib.enums import TA_CENTER, TA_LEFT

        # Ensure output directory exists
        os.makedirs(output_dir, exist_ok=True)

        # Filename: safe elder name + timestamp
        safe_name = "".join(c for c in elder_name if c.isalnum() or c in (' ', '_')).replace(' ', '_')
        timestamp  = datetime.now().strftime("%Y%m%d_%H%M%S")
        filename   = f"SilverMate_Report_{safe_name}_{timestamp}.pdf"
        filepath   = os.path.join(output_dir, filename)

        doc    = SimpleDocTemplate(filepath, pagesize=A4,
                                   leftMargin=2*cm, rightMargin=2*cm,
                                   topMargin=2*cm, bottomMargin=2*cm)
        styles = getSampleStyleSheet()

        # ── Custom styles ─────────────────────────────────────────────────────
        VIOLET  = colors.HexColor("#6d48e5")
        TEAL    = colors.HexColor("#0ba899")
        DARK    = colors.HexColor("#1a1a2e")
        GRAY    = colors.HexColor("#666677")
        GREEN   = colors.HexColor("#22d48e")
        RED     = colors.HexColor("#ff5589")
        AMBER   = colors.HexColor("#f5ab2a")
        BG_LIGHT= colors.HexColor("#f0ecff")

        h1 = ParagraphStyle("H1", parent=styles["Heading1"],
                             fontSize=22, textColor=colors.white, spaceAfter=2,
                             fontName="Helvetica-Bold", alignment=TA_CENTER)
        h2 = ParagraphStyle("H2", parent=styles["Heading2"],
                             fontSize=13, textColor=VIOLET, spaceAfter=6,
                             fontName="Helvetica-Bold")
        body = ParagraphStyle("Body", parent=styles["Normal"],
                              fontSize=11, textColor=DARK, leading=16, spaceAfter=4)
        sub  = ParagraphStyle("Sub", parent=styles["Normal"],
                              fontSize=9, textColor=GRAY, leading=13)
        italic_p = ParagraphStyle("Italic", parent=styles["Normal"],
                                  fontSize=11, textColor=DARK, leading=17,
                                  fontName="Helvetica-Oblique")

        story = []

        # ── Title banner ──────────────────────────────────────────────────────
        banner_data = [[Paragraph("🟣  Silver-Mate  ·  Weekly Health Report", h1)]]
        banner = Table(banner_data, colWidths=[17*cm])
        banner.setStyle(TableStyle([
            ("BACKGROUND", (0,0), (-1,-1), VIOLET),
            ("ROWPADDING", (0,0), (-1,-1), 14),
            ("ROUNDEDCORNERS", [10]),
        ]))
        story.append(banner)
        story.append(Spacer(1, 0.4*cm))

        # ── Elder / Period info ───────────────────────────────────────────────
        info_data = [
            [Paragraph(f"<b>Elder:</b> {elder_name}", body),
             Paragraph(f"<b>Caregiver:</b> {caregiver_name}", body)],
            [Paragraph(f"<b>Period:</b> {week_start} → {week_end}", body),
             Paragraph(f"<b>Generated:</b> {datetime.now().strftime('%d %b %Y, %H:%M')}", body)],
        ]
        info_table = Table(info_data, colWidths=[8.5*cm, 8.5*cm])
        info_table.setStyle(TableStyle([
            ("BACKGROUND", (0,0), (-1,-1), BG_LIGHT),
            ("ROWPADDING", (0,0), (-1,-1), 8),
            ("ROUNDEDCORNERS", [8]),
            ("GRID", (0,0), (-1,-1), 0, colors.transparent),
        ]))
        story.append(info_table)
        story.append(Spacer(1, 0.5*cm))

        # ── Adherence heading ─────────────────────────────────────────────────
        story.append(Paragraph("Medicine Adherence", h2))
        story.append(HRFlowable(width="100%", thickness=1, color=colors.HexColor("#e0d8ff")))
        story.append(Spacer(1, 0.25*cm))

        # Adherence colour
        adher_color = GREEN if adherence_percent >= 80 else AMBER if adherence_percent >= 60 else RED

        adher_style = ParagraphStyle("Adher", parent=styles["Normal"],
                                     fontSize=32, textColor=adher_color,
                                     fontName="Helvetica-Bold", alignment=TA_CENTER)
        adher_label_s = ParagraphStyle("AdherL", parent=styles["Normal"],
                                       fontSize=10, textColor=GRAY, alignment=TA_CENTER)

        adher_data = [
            [Paragraph(f"{adherence_percent}%", adher_style),
             Paragraph(str(taken),  ParagraphStyle("V", parent=styles["Normal"], fontSize=28, fontName="Helvetica-Bold", textColor=GREEN, alignment=TA_CENTER)),
             Paragraph(str(missed), ParagraphStyle("V", parent=styles["Normal"], fontSize=28, fontName="Helvetica-Bold", textColor=RED,   alignment=TA_CENTER)),
             Paragraph(str(total),  ParagraphStyle("V", parent=styles["Normal"], fontSize=28, fontName="Helvetica-Bold", textColor=VIOLET, alignment=TA_CENTER)),
            ],
            [Paragraph("Adherence",    adher_label_s),
             Paragraph("Taken",        adher_label_s),
             Paragraph("Missed",       adher_label_s),
             Paragraph("Total",        adher_label_s),
            ],
        ]
        adher_table = Table(adher_data, colWidths=[4.25*cm]*4)
        adher_table.setStyle(TableStyle([
            ("BACKGROUND", (0,0), (-1,-1), colors.HexColor("#f8f8fc")),
            ("ROWPADDING", (0,0), (-1,-1), 10),
            ("GRID", (0,0), (-1,-1), 0, colors.transparent),
            ("LINEBELOW", (0,0), (-1,0), 0, colors.transparent),
            ("ROUNDEDCORNERS", [8]),
        ]))
        story.append(adher_table)
        story.append(Spacer(1, 0.5*cm))

        # ── Wellbeing ─────────────────────────────────────────────────────────
        story.append(Paragraph("Emotional Wellbeing", h2))
        story.append(HRFlowable(width="100%", thickness=1, color=colors.HexColor("#e0d8ff")))
        story.append(Spacer(1, 0.25*cm))

        mood_val_style = ParagraphStyle("MV", parent=styles["Normal"],
                                        fontSize=22, fontName="Helvetica-Bold",
                                        textColor=colors.HexColor("#9d84ff"), alignment=TA_CENTER)
        mood_l_style   = ParagraphStyle("ML", parent=styles["Normal"],
                                        fontSize=10, textColor=GRAY, alignment=TA_CENTER)

        mood_data = [
            [Paragraph(dominant_mood.capitalize(),      mood_val_style),
             Paragraph(f"{avg_mood_score:.2f}" if avg_mood_score else "—", mood_val_style),
             Paragraph(str(journal_count),               mood_val_style)],
            [Paragraph("Dominant Mood", mood_l_style),
             Paragraph("Avg Score",     mood_l_style),
             Paragraph("Voice Sessions",mood_l_style)],
        ]
        mood_table = Table(mood_data, colWidths=[5.67*cm]*3)
        mood_table.setStyle(TableStyle([
            ("BACKGROUND", (0,0), (-1,-1), colors.HexColor("#f8f8fc")),
            ("ROWPADDING", (0,0), (-1,-1), 10),
            ("GRID", (0,0), (-1,-1), 0, colors.transparent),
            ("ROUNDEDCORNERS", [8]),
        ]))
        story.append(mood_table)
        story.append(Spacer(1, 0.5*cm))

        # ── AI Narrative ──────────────────────────────────────────────────────
        story.append(Paragraph("✨ AI Observations", h2))
        story.append(HRFlowable(width="100%", thickness=1, color=colors.HexColor("#e0d8ff")))
        story.append(Spacer(1, 0.2*cm))

        narr_data = [[Paragraph(summary_text, italic_p)]]
        narr_table = Table(narr_data, colWidths=[17*cm])
        narr_table.setStyle(TableStyle([
            ("BACKGROUND", (0,0), (-1,-1), BG_LIGHT),
            ("ROWPADDING", (0,0), (-1,-1), 14),
            ("LINEBEFOREALL", (0,0), (-1,-1), 4, VIOLET),
            ("ROUNDEDCORNERS", [0, 8, 8, 0]),
        ]))
        story.append(narr_table)
        story.append(Spacer(1, 0.5*cm))

        # ── Recent journal summaries ───────────────────────────────────────────
        if recent_summaries:
            story.append(Paragraph("Recent Journal Insights", h2))
            story.append(HRFlowable(width="100%", thickness=1, color=colors.HexColor("#e0d8ff")))
            story.append(Spacer(1, 0.2*cm))
            for i, s in enumerate(recent_summaries[:5], 1):
                story.append(Paragraph(f"<b>{i}.</b> {s}", body))
                story.append(Spacer(1, 0.15*cm))
            story.append(Spacer(1, 0.3*cm))

        # ── Footer ────────────────────────────────────────────────────────────
        story.append(HRFlowable(width="100%", thickness=0.5, color=GRAY))
        story.append(Spacer(1, 0.2*cm))
        story.append(Paragraph(
            "Silver-Mate · AI-Powered Elder Care · Confidential Report",
            ParagraphStyle("Footer", parent=styles["Normal"], fontSize=9, textColor=GRAY, alignment=TA_CENTER)
        ))

        doc.build(story)
        logger.info(f"✅ PDF report generated: {filepath}")
        return filepath

    except ImportError:
        logger.error("❌ reportlab not installed. Run: pip install reportlab --break-system-packages")
        return None
    except Exception as e:
        logger.error(f"❌ PDF generation failed: {e}")
        return None
