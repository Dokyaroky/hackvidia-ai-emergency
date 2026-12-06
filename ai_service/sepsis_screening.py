"""Clinical Sepsis Early Screening Module — qSOFA + Vital Signs & Infection Triage.

Implements the internationally recognized Sepsis-3 Quick Sequential Organ Failure Assessment
(qSOFA, 0-3 points) combined with SIRS physiological flags (temperature, live smartwatch
HR & SpO2 when paired) and suspected infection context.

CLINICAL SAFETY DISCLAIMER:
Early sepsis screening indicator ONLY — NOT a medical diagnosis. Sepsis is a life-threatening
medical emergency requiring immediate IGD/hospital evaluation.
"""

from __future__ import annotations

from typing import Any, Dict, List, Optional

SEPSIS_DISCLAIMER = (
    "DISCLAIMER: Metode SEPSIS (qSOFA) Medifirst adalah alat bantu skrining dini kegawatan infeksi, "
    "BUKAN diagnosis medis sepsis. Skor qSOFA ≥2 atau penurunan kesadaran/sesak berat merupakan "
    "keadaan darurat medis — segera aktifkan SOS atau menuju IGD terdekat."
)

QSOFA_CRITERIA: List[Dict[str, Any]] = [
    {
        "key": "altered_mental_status",
        "code": "M",
        "title": "Perubahan Kesadaran / Bingung Mendadak (GCS < 15)",
        "question": "Apakah pasien tampak linglung, bicara melantur, sangat mengantuk/sulit dibangunkan, atau gelisah tidak biasa?",
    },
    {
        "key": "high_respiratory_rate",
        "code": "R",
        "title": "Napas Cepat ≥ 22 kali/menit atau Sesak Berat",
        "question": "Apakah pasien bernapas sangat cepat (≥22 kali per menit) atau tampak terengah-engah saat istirahat?",
    },
    {
        "key": "low_systolic_bp_or_shock",
        "code": "BP",
        "title": "Tekanan Darah Rendah (Sistolik ≤ 100 mmHg) / Tanda Syok",
        "question": "Apakah tekanan darah sistolik ≤100 mmHg, atau tangan/kaki teraba dingin pucat, nadi lemah, dan pusing hebat?",
    },
]

INFECTION_SOURCES: List[Dict[str, str]] = [
    {"id": "respiratory", "label": "Infeksi Paru / Batuk Demam (Pneumonia)"},
    {"id": "urinary", "label": "Infeksi Saluran Kemih (Nyeri BAK / Pinggang)"},
    {"id": "wound_skin", "label": "Luka Terinfeksi / Bernanah / Selulitis"},
    {"id": "abdomen", "label": "Infeksi Perut / Diare Berat"},
    {"id": "post_op", "label": "Pasca-Operasi / Kateter / Infus"},
    {"id": "unknown_fever", "label": "Demam / Menggigil Hebat Tanpa Sumber Jelas"},
]


def get_sepsis_catalog() -> Dict[str, Any]:
    """Return structured qSOFA & infection-source questions for Metode SEPSIS UI."""
    return {
        "title": "Metode SEPSIS — Skrining Cepat qSOFA (Sepsis-3)",
        "qsofa_criteria": QSOFA_CRITERIA,
        "infection_sources": INFECTION_SOURCES,
        "disclaimer": SEPSIS_DISCLAIMER,
    }


def evaluate_sepsis_qsofa(
    altered_mental_status: bool = False,
    respiratory_rate_high: bool = False,
    low_systolic_bp_or_shock: bool = False,
    systolic_bp_mmhg: Optional[float] = None,
    respiratory_rate_bpm: Optional[float] = None,
    temperature_c: Optional[float] = None,
    live_heart_rate_bpm: Optional[float] = None,
    live_spo2_pct: Optional[float] = None,
    infection_sources: Optional[List[str]] = None,
    chills_or_mottled_skin: bool = False,
    no_urine_12h: bool = False,
    age: Optional[float] = None,
    immunocompromised_or_diabetes: bool = False,
) -> Dict[str, Any]:
    """Compute qSOFA score (0-3), physiological severity flags, and IGD escalation guidance."""
    sources = [s for s in (infection_sources or []) if s]

    # qSOFA 3-point clinical rules
    crit_mental = bool(altered_mental_status)
    crit_resp = bool(respiratory_rate_high) or (respiratory_rate_bpm is not None and respiratory_rate_bpm >= 22.0)
    crit_bp = bool(low_systolic_bp_or_shock) or (systolic_bp_mmhg is not None and systolic_bp_mmhg <= 100.0)

    qsofa_score = int(crit_mental) + int(crit_resp) + int(crit_bp)
    qsofa_breakdown = [
        {
            "code": "M",
            "title": "Perubahan Kesadaran (GCS < 15)",
            "flag": crit_mental,
            "detail": "Terdeteksi linglung/penurunan kesadaran." if crit_mental else "Sadar penuh.",
        },
        {
            "code": "R",
            "title": "Laju Napas ≥ 22/menit",
            "flag": crit_resp,
            "detail": (
                f"Napas cepat ({respiratory_rate_bpm:.0f}/mnt)."
                if respiratory_rate_bpm is not None and crit_resp
                else ("Napas cepat/sesak dilaporkan." if crit_resp else "Pola napas normal.")
            ),
        },
        {
            "code": "BP",
            "title": "Sistolik ≤ 100 mmHg / Tanda Syok",
            "flag": crit_bp,
            "detail": (
                f"Hipotensi ({systolic_bp_mmhg:.0f} mmHg)."
                if systolic_bp_mmhg is not None and crit_bp
                else ("Tanda hipotensi/akral dingin dilaporkan." if crit_bp else "Perfusi stabil.")
            ),
        },
    ]

    risk_score = qsofa_score * 28
    drivers: List[str] = []
    if crit_mental:
        drivers.append("qSOFA (+1): Perubahan kesadaran / bingung mendadak")
    if crit_resp:
        drivers.append("qSOFA (+1): Napas cepat ≥ 22x/menit atau sesak")
    if crit_bp:
        drivers.append("qSOFA (+1): Tekanan darah sistolik ≤ 100 mmHg / tanda syok")

    # Temperature (SIRS criteria: >38.0°C or <36.0°C)
    if temperature_c is not None:
        if temperature_c >= 38.3:
            risk_score += 12
            drivers.append(f"Demam tinggi ({temperature_c:.1f}°C)")
        elif temperature_c < 36.0:
            risk_score += 16
            drivers.append(f"Hipotermia ({temperature_c:.1f}°C < 36°C — tanda bahaya sepsis)")

    # Optional LIVE smartwatch vitals (only scored when actually connected/provided!)
    smartwatch_used = (live_heart_rate_bpm is not None and live_heart_rate_bpm > 0) or (
        live_spo2_pct is not None and live_spo2_pct > 0
    )
    severe_hypoxemia = False
    if live_heart_rate_bpm is not None and live_heart_rate_bpm > 0:
        if live_heart_rate_bpm >= 110.0:
            risk_score += 14
            drivers.append(f"Takikardia signifikan via Smartwatch ({live_heart_rate_bpm:.0f} bpm)")
        elif live_heart_rate_bpm >= 90.0:
            risk_score += 8
            drivers.append(f"Detak jantung meningkat ({live_heart_rate_bpm:.0f} bpm ≥ 90)")
    if live_spo2_pct is not None and live_spo2_pct > 0:
        if live_spo2_pct < 90.0:
            risk_score += 25
            severe_hypoxemia = True
            drivers.append(f"Hipoksemia berat via Smartwatch (SpO₂ {live_spo2_pct:.0f}% < 90%)")
        elif live_spo2_pct < 94.0:
            risk_score += 12
            drivers.append(f"Penurunan saturasi oksigen (SpO₂ {live_spo2_pct:.0f}%)")

    if sources:
        risk_score += 10
        drivers.append(f"Dugaan sumber infeksi ({len(sources)} area dilaporkan)")
    if chills_or_mottled_skin:
        risk_score += 14
        drivers.append("Menggigil hebat / kulit belang kebiruan (mottled skin)")
    if no_urine_12h:
        risk_score += 16
        drivers.append("Tidak buang air kecil >12 jam (indikasi gangguan perfusi ginjal)")
    if immunocompromised_or_diabetes or (age is not None and age >= 65):
        if risk_score >= 20:
            risk_score += 8
            drivers.append("Faktor risiko tinggi (lansia ≥65 thn / diabetes / imunitas rendah)")

    risk_score = min(100, max(0, risk_score))

    if qsofa_score >= 2 or severe_hypoxemia or (qsofa_score >= 1 and (no_urine_12h or chills_or_mottled_skin)):
        triage = "HIGH_SEPSIS_ALERT_SOS"
        headline = f"DARURAT SEPSIS (qSOFA {qsofa_score}/3) — Segera ke IGD / Aktifkan SOS!"
        recommended_action = (
            "Skor qSOFA dan tanda vital menunjukkan risiko tinggi sepsis akut. "
            "Sepsis membutuhkan penanganan antibiotik & cairan IGD dalam 1 jam pertama (Hour-1 Bundle)."
        )
        suggest_sos = True
        first_aid_steps = [
            "Segera aktifkan SOS Medifirst atau hubungi PSC 119 / bawa pasien ke IGD rumah sakit.",
            "Sampaikan kepada dokter IGD: 'Dugaan sepsis dengan skor qSOFA " + str(qsofa_score) + "/3'.",
            "Baringkan pasien nyaman, longgarkan pakaian, pantau kesadaran & napas terus-menerus.",
            "Jangan menunda ke IGD hanya dengan obat penurun panas rumahan.",
        ]
    elif qsofa_score == 1 or risk_score >= 35:
        triage = "MODERATE_URGENT_EVALUATION"
        headline = f"WASPADA INFEKSI SERIUS (qSOFA {qsofa_score}/3) — Evaluasi Dokter Hari Ini"
        recommended_action = (
            "Terdapat tanda peringatan infeksi yang memerlukan pemeriksaan dokter/Puskesmas segera hari ini. "
            "Jika muncul linglung, napas cepat, atau tekanan darah turun, segera tekan SOS."
        )
        suggest_sos = False
        first_aid_steps = [
            "Segera periksakan ke dokter/Puskesmas atau konsultasi dokter Medifirst hari ini.",
            "Catat suhu tubuh, laju napas, tekanan darah, dan waktu BAK terakhir tiap 2 jam.",
            "Penuhi kebutuhan cairan bila sadar penuh & tidak muntah.",
        ]
    else:
        triage = "LOW_MONITOR"
        headline = "RISIKO SEPSIS RENDAH (qSOFA 0/3) — Tetap Pantau Gejala Infeksi"
        recommended_action = (
            "Skor qSOFA saat ini 0/3. Jika ada keluhan demam/infeksi, tetap pantau 24–48 jam ke depan "
            "dan konsultasikan ke dokter jika gejala memburuk."
        )
        suggest_sos = False
        first_aid_steps = [
            "Istirahat cukup, jaga hidrasi, dan pantau suhu tubuh berkala.",
            "Ulangi skrining Metode SEPSIS segera bila timbul sesak, linglung, atau menggigil berat.",
        ]

    handoff_summary = (
        f"RINGKASAN SEPSIS qSOFA ({qsofa_score}/3) | Risiko: {risk_score}/100 ({triage}) | "
        f"Suhu: {f'{temperature_c:.1f}C' if temperature_c else 'N/A'} | "
        f"HR: {f'{live_heart_rate_bpm:.0f} bpm' if live_heart_rate_bpm else 'Smartwatch tidak terhubung'} | "
        f"SpO2: {f'{live_spo2_pct:.0f}%' if live_spo2_pct else 'N/A'} | "
        f"Faktor: {'; '.join(drivers) if drivers else 'Tidak ada tanda bahaya menonjol'}."
    )

    return {
        "test_type": "sepsis_qsofa",
        "qsofa_score": qsofa_score,
        "sepsis_risk_score": risk_score,
        "triage_level": triage,
        "headline": headline,
        "recommended_action": recommended_action,
        "suggest_sos": suggest_sos,
        "smartwatch_used": smartwatch_used,
        "qsofa_breakdown": qsofa_breakdown,
        "key_drivers": drivers or ["Tidak ada kriteria qSOFA atau tanda syok yang terdeteksi"],
        "first_aid_steps": first_aid_steps,
        "igd_handoff_summary": handoff_summary,
        "protocol_sources": ["Sepsis-3 qSOFA Consensus (JAMA)", "Surviving Sepsis Campaign Hour-1 Bundle", "Kemenkes RI"],
        "disclaimer": SEPSIS_DISCLAIMER,
    }
