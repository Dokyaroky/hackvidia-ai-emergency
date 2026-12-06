"""Clinical Hydration & Dehydration Early Screening Module (Cek Dehidrasi).

Combines validated hydration markers (Armstrong 1-8 Urine Color Scale, mucosal/thirst
indicators, orthostatic dizziness, oliguria duration, active fluid-loss triggers) with
optional LIVE smartwatch heart-rate delta from resting baseline.

CLINICAL SAFETY DISCLAIMER:
Early hydration screening indicator ONLY — NOT a medical diagnosis.
"""

from __future__ import annotations

from typing import Any, Dict, List, Optional

DEHYDRATION_DISCLAIMER = (
    "DISCLAIMER: Cek Dehidrasi Medifirst adalah alat bantu skrining dini status hidrasi "
    "berdasarkan pedoman Kemenkes RI/WHO, BUKAN diagnosis medis. Jika terjadi kebingungan, "
    "pingsan, muntah terus-menerus, atau tidak BAK >12 jam, segera ke IGD atau tekan SOS."
)

URINE_COLOR_SCALE: List[Dict[str, Any]] = [
    {"level": 1, "label": "Sangat Jernih / Bening", "hex": "#FEFCE8", "status": "Terhidrasi Optimal"},
    {"level": 2, "label": "Kuning Pucat", "hex": "#FEF9C3", "status": "Terhidrasi Baik"},
    {"level": 3, "label": "Kuning Muda", "hex": "#FEF08A", "status": "Cukup Terhidrasi"},
    {"level": 4, "label": "Kuning Sedang", "hex": "#FDE047", "status": "Mulai Kurang Cairan"},
    {"level": 5, "label": "Kuning Tua", "hex": "#EAB308", "status": "Dehidrasi Ringan"},
    {"level": 6, "label": "Kuning Kecokelatan", "hex": "#CA8A04", "status": "Dehidrasi Sedang"},
    {"level": 7, "label": "Cokelat Muda / Pekat", "hex": "#A16207", "status": "Dehidrasi Signifikan"},
    {"level": 8, "label": "Cokelat Gelap / Sangat Pekat", "hex": "#713F12", "status": "Dehidrasi Berat / Cek Medis"},
]

DEHYDRATION_SYMPTOMS: List[Dict[str, Any]] = [
    {
        "key": "extreme_thirst",
        "title": "Rasa Haus Berlebihan",
        "question": "Apakah Anda merasa sangat haus atau mulut/bibir terasa kering pecah-pecah?",
        "weight": 12,
    },
    {
        "key": "dry_mouth_skin",
        "title": "Mulut Kering / Elastisitas Kulit Menurun",
        "question": "Apakah air liur sangat sedikit, mata terasa cekung, atau cubitan kulit punggung tangan lambat kembali?",
        "weight": 14,
    },
    {
        "key": "orthostatic_dizzy",
        "title": "Pusing / Kliyengan Saat Berdiri",
        "question": "Apakah Anda merasa pusing, pandangan berkunang-kunang, atau lemas saat bangkit berdiri?",
        "weight": 16,
    },
    {
        "key": "low_urine_output",
        "title": "Jarang Buang Air Kecil (>6–8 Jam)",
        "question": "Apakah Anda belum buang air kecil lebih dari 6–8 jam terakhir atau volumenya sangat sedikit?",
        "weight": 18,
    },
    {
        "key": "fluid_loss_event",
        "title": "Diare / Muntah / Demam Tinggi / Panas Ekstrem",
        "question": "Apakah Anda sedang mengalami diare, muntah berulang, demam >38°C, atau berkeringat berat?",
        "weight": 18,
    },
    {
        "key": "confusion_or_fainting",
        "title": "Tanda Bahaya: Linglung / Lemas Berat / Hampir Pingsan",
        "question": "Apakah korban tampak linglung, sangat mengantuk sulit dibangunkan, tidak mampu minum, atau hampir pingsan?",
        "weight": 35,
        "red_flag": True,
    },
]


def get_dehydration_catalog() -> Dict[str, Any]:
    """Return structured Cek Dehidrasi questions and Armstrong 1-8 urine color scale."""
    return {
        "title": "Cek Dehidrasi (Kemenkes RI / WHO)",
        "urine_color_scale": URINE_COLOR_SCALE,
        "symptoms": DEHYDRATION_SYMPTOMS,
        "disclaimer": DEHYDRATION_DISCLAIMER,
    }


def evaluate_dehydration(
    urine_color_level: int = 2,
    symptoms: Optional[Dict[str, bool]] = None,
    hours_since_last_drink: float = 2.0,
    live_heart_rate_bpm: Optional[float] = None,
    baseline_resting_hr: float = 72.0,
    age: Optional[float] = None,
) -> Dict[str, Any]:
    """Evaluate hydration risk from symptoms, urine color scale, and optional live BLE HR."""
    sym = symptoms or {}
    clamped_urine = max(1, min(8, int(urine_color_level)))

    score = 0
    drivers: List[str] = []

    # 1. Urine color contribution (Armstrong scale)
    if clamped_urine >= 7:
        score += 30
        drivers.append(f"Warna urin sangat pekat (Skala {clamped_urine}/8)")
    elif clamped_urine >= 5:
        score += 18
        drivers.append(f"Warna urin kuning tua (Skala {clamped_urine}/8)")
    elif clamped_urine == 4:
        score += 8
        drivers.append("Warna urin mulai menguning (Skala 4/8)")

    # 2. Fluid intake gap
    if hours_since_last_drink >= 8.0:
        score += 14
        drivers.append(f"Belum minum selama {hours_since_last_drink:.0f} jam")
    elif hours_since_last_drink >= 4.0:
        score += 6
        drivers.append(f"Jeda minum cukup lama ({hours_since_last_drink:.0f} jam)")

    # 3. Symptom checks
    red_flag_hit = False
    flagged_symptoms: List[str] = []
    for item in DEHYDRATION_SYMPTOMS:
        if sym.get(item["key"]):
            score += int(item["weight"])
            flagged_symptoms.append(item["title"])
            drivers.append(item["title"])
            if item.get("red_flag"):
                red_flag_hit = True

    # 4. Optional LIVE smartwatch heart-rate tachycardia compensation check
    smartwatch_used = live_heart_rate_bpm is not None and live_heart_rate_bpm > 0
    hr_delta = 0.0
    if smartwatch_used:
        hr_delta = float(live_heart_rate_bpm) - float(baseline_resting_hr)
        if live_heart_rate_bpm >= 110.0 or hr_delta >= 25.0:
            score += 16
            drivers.append(
                f"Takikardia smartwatch terdeteksi ({live_heart_rate_bpm:.0f} bpm, +{hr_delta:.0f} dari baseline)"
            )
        elif live_heart_rate_bpm >= 95.0 or hr_delta >= 15.0:
            score += 8
            drivers.append(f"Detak jantung meningkat ({live_heart_rate_bpm:.0f} bpm)")

    # 5. Vulnerability modifier (children <10 or elderly >=65 dehydrate faster)
    if age is not None and (age >= 65 or age <= 10):
        if score >= 20:
            score += 8
            drivers.append(f"Kelompok usia rentan dehidrasi ({int(age)} tahun)")

    score = min(100, max(0, score))

    # Determine severity tier & Oralit/ORS rehydration protocol
    if red_flag_hit or score >= 70:
        severity = "DEHIDRASI_BERAT_DARURAT"
        headline = "DARURAT: Indikasi Dehidrasi Berat — Segera ke IGD / Aktifkan SOS"
        recommended_action = (
            "Kondisi mengarah pada dehidrasi berat yang membutuhkan cairan infus (IV) di IGD. "
            "Jangan memaksa minum jika korban linglung atau muntah terus-menerus."
        )
        suggest_sos = True
        rehydration_plan = [
            "Segera aktifkan SOS Medifirst atau hubungi PSC 119 / bawa ke IGD terdekat.",
            "Posisikan korban berbaring aman di tempat teduh dengan pakaian longgar.",
            "Jika masih sadar penuh & tidak muntah, berikan tegukan kecil Oralit/ORS perlahan.",
            "Pantau kesadaran dan napas korban hingga tenaga medis tiba.",
        ]
    elif score >= 42:
        severity = "DEHIDRASI_SEDANG"
        headline = "PERHATIAN: Indikasi Dehidrasi Sedang — Rehidrasi Oralit Segera"
        recommended_action = (
            "Segera mulai rehidrasi oral dengan larutan Oralit (ORS) sesuai panduan Kemenkes RI/WHO "
            "dan konsultasikan ke dokter jika gejala tidak membaik dalam 2–4 jam."
        )
        suggest_sos = False
        rehydration_plan = [
            "Minum 1 gelas (200–250 mL) larutan Oralit (ORS) setiap 15–20 menit secara perlahan.",
            "Target awal: 500–1.000 mL cairan elektrolit dalam 2–3 jam pertama.",
            "Hindari minuman berkafein tinggi, soda manis pekat, atau alkohol.",
            "Segera ke Puskesmas/IGD jika muntah berulang, pusing memberat, atau tidak BAK >8 jam.",
        ]
    elif score >= 20:
        severity = "DEHIDRASI_RINGAN"
        headline = "WASPADA: Indikasi Dehidrasi Ringan — Tambah Asupan Cairan"
        recommended_action = (
            "Tingkatkan asupan air putih atau minuman elektrolit secara bertahap dan istirahat di tempat sejuk."
        )
        suggest_sos = False
        rehydration_plan = [
            "Minum 1–2 gelas (300–500 mL) air putih sekarang secara bertahap.",
            "Lanjutkan 1 gelas tiap jam hingga warna urin kembali kuning pucat (Skala 1–3).",
            "Tambahkan buah tinggi air atau larutan elektrolit bila habis beraktivitas panas.",
        ]
    else:
        severity = "TERHIDRASI_BAIK"
        headline = "STATUS HIDRASI BAIK — Pertahankan Pola Minum Harian"
        recommended_action = (
            "Tidak terdeteksi tanda dehidrasi menonjol saat ini. Pertahankan asupan cairan 2–2,5 liter/hari."
        )
        suggest_sos = False
        rehydration_plan = [
            "Pertahankan minum ±8 gelas (2 liter) air putih per hari.",
            "Tambahkan cairan ekstra saat berolahraga atau cuaca panas.",
        ]

    return {
        "test_type": "dehydration_screening",
        "hydration_risk_score": score,
        "severity_tier": severity,
        "headline": headline,
        "recommended_action": recommended_action,
        "suggest_sos": suggest_sos,
        "urine_color_level": clamped_urine,
        "smartwatch_hr_used": smartwatch_used,
        "live_heart_rate_bpm": round(live_heart_rate_bpm, 1) if smartwatch_used else None,
        "flagged_symptoms": flagged_symptoms,
        "key_drivers": drivers or ["Asupan cairan dan warna urin dalam rentang baik"],
        "rehydration_plan": rehydration_plan,
        "protocol_sources": ["Kemenkes RI (Panduan Oralit/Rehidrasi)", "WHO Oral Rehydration Guidelines", "Armstrong Urine Color Chart"],
        "disclaimer": DEHYDRATION_DISCLAIMER,
    }
