"""Clinical Safety & Rule-Based Emergency Decision Engine.

Implements Safety-by-Design rules:
- AI provides screening indicators and risk alerts, NEVER clinical diagnoses.
- Never states that a user is "stroke-free" or "medically safe".
- Manual SOS is always immediately available and never blocked by AI checks.
"""

from __future__ import annotations

from dataclasses import dataclass, asdict
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional
import uuid


CLINICAL_DISCLAIMER = (
    "DISCLAIMER: Sistem AI ini adalah alat bantu skrining awal dan pemantauan risiko, "
    "BUKAN alat diagnosis medis. Hasil normal tidak menyingkirkan kemungkinan stroke atau "
    "kondisi gawat darurat. Jika ada gejala mencurigakan, segera hubungi PSC 119 atau IGD terdekat."
)


@dataclass
class Responder:
    id: str
    name: str
    tier: str  # "Verified First Aider" | "Medical Partner" | "Community Helper"
    distance_m: int
    eta_min: float
    status: str  # "notified" | "accepted" | "en_route"
    certification: str


def evaluate_befast_decision(
    face_flag: bool,
    arm_flag: bool,
    manual_symptoms: Optional[Dict[str, bool]] = None,
) -> Dict[str, Any]:
    """Combine CV indicators (Face, Arms) with user/companion checklist (Balance, Eyes, Speech)."""
    symptoms = manual_symptoms or {}
    balance_flag = bool(symptoms.get("balance", False))
    eyes_flag = bool(symptoms.get("eyes", False))
    speech_flag = bool(symptoms.get("speech", False))

    triggered: List[str] = []
    if balance_flag:
        triggered.append("B - Gangguan Keseimbangan (dilaporkan)")
    if eyes_flag:
        triggered.append("E - Gangguan Penglihatan (dilaporkan)")
    if face_flag:
        triggered.append("F - Indikasi Asimetri Wajah (Computer Vision)")
    if arm_flag:
        triggered.append("A - Indikasi Perbedaan/Penurunan Lengan (Computer Vision)")
    if speech_flag:
        triggered.append("S - Gangguan Bicara (dilaporkan)")

    if triggered:
        return {
            "risk_level": "NEEDS_IMMEDIATE_EVALUATION",
            "title": "Indikasi Perlu Evaluasi Medis Segera",
            "triggered_indicators": triggered,
            "recommended_action": (
                "Terdapat tanda B.E.F.A.S.T. yang perlu perhatian medis segera. "
                "Jangan menunda pertolongan. Aktifkan SOS sekarang atau hubungi PSC 119."
            ),
            "suggest_sos": True,
            "first_aid_steps": [
                "Catat waktu pertama kali gejala muncul (sangat penting bagi dokter IGD).",
                "Bantu korban duduk atau berbaring miring dengan kepala sedikit terangkat.",
                "Jangan memberi makanan, minuman, atau obat apa pun melalui mulut.",
                "Segera hubungi PSC 119 / IGD terdekat dan tunggu responder tiba.",
            ],
            "disclaimer": CLINICAL_DISCLAIMER,
        }

    return {
        "risk_level": "NO_SIGN_DETECTED",
        "title": "Tidak Ada Indikasi Visual Terdeteksi (Bukan Jaminan Bebas Stroke)",
        "triggered_indicators": [],
        "recommended_action": (
            "Pemeriksaan visual tidak mendeteksi asimetri yang menonjol saat ini. "
            "Namun, AI tidak dapat menyingkirkan kemungkinan stroke. Jika korban tetap merasa "
            "tidak normal, segera cari bantuan medis atau tekan SOS."
        ),
        "suggest_sos": False,
        "first_aid_steps": [
            "Pantau kondisi korban secara berkala.",
            "Jika muncul pusing mendadak, bicara pelo, atau kelemahan tubuh, segera tekan SOS.",
        ],
        "disclaimer": CLINICAL_DISCLAIMER,
    }


def create_simulated_sos_event(
    trigger_source: str,
    lat: float = -6.8915,
    lng: float = 107.6107,
    location_label: str = "Kawasan Kampus Pilot (Bandung)",
    notes: str = "",
) -> Dict[str, Any]:
    """Create a simulated Hybrid Emergency Alert event for Hackvidia demo walkthrough."""
    now = datetime.now(timezone.utc)
    event_id = f"SOS-{uuid.uuid4().hex[:8].upper()}"

    responders = [
        Responder(
            id="RSP-01",
            name="dr. Nadia Putri (Relawan Medis Kampus)",
            tier="Medical Partner",
            distance_m=180,
            eta_min=2.0,
            status="accepted",
            certification="STR Aktif · ACLS/BCLS",
        ),
        Responder(
            id="RSP-02",
            name="Bima Pratama (KSR PMI Unit Kampus)",
            tier="Verified First Aider",
            distance_m=340,
            eta_min=3.5,
            status="en_route",
            certification="Pelatihan Pertolongan Pertama PMI",
        ),
        Responder(
            id="RSP-03",
            name="Pos Keamanan Gerbang Utama",
            tier="Community Helper",
            distance_m=520,
            eta_min=4.5,
            status="notified",
            certification="Petugas K3 / Security Terdaftar",
        ),
    ]

    timeline = [
        {
            "time": now.strftime("%H:%M:%S UTC"),
            "event": f"Emergency SOS diaktifkan ({trigger_source})",
        },
        {
            "time": now.strftime("%H:%M:%S UTC"),
            "event": "Primary Channel (GPS + Server + FCM Push): 3 responder terverifikasi dalam radius 1 km menerima alert",
        },
        {
            "time": now.strftime("%H:%M:%S UTC"),
            "event": "Fallback Channel (SMS): 2 kontak darurat keluarga menerima lokasi & ringkasan medis",
        },
        {
            "time": now.strftime("%H:%M:%S UTC"),
            "event": "Responder #1 (dr. Nadia Putri, 180m) menerima permintaan bantuan",
        },
    ]

    return {
        "event_id": event_id,
        "status": "ACTIVE_DISPATCH",
        "trigger_source": trigger_source,
        "timestamp_utc": now.isoformat(),
        "location": {
            "lat": lat,
            "lng": lng,
            "label": location_label,
            "radius_m": 1000,
        },
        "channels": {
            "primary": {"name": "Internet + GPS + FCM Push", "status": "DELIVERED"},
            "fallback_sms": {"name": "SMS Kontak Darurat", "status": "DELIVERED"},
            "fallback_ble": {"name": "BLE Local Beacon (Eksperimental)", "status": "STANDBY"},
            "official_ems": {"name": "PSC 119 (Kemenkes)", "status": "READY_TO_CALL", "phone": "119"},
        },
        "emergency_contacts_notified": [
            {"name": "Ibu Sari (Keluarga)", "channel": "Push + SMS", "status": "Terkirim"},
            {"name": "Raka (Saudara)", "channel": "Push + SMS", "status": "Terkirim"},
        ],
        "nearby_responders": [asdict(r) for r in responders],
        "first_aid_guidance": [
            "Pastikan lokasi aman bagi korban dan penolong.",
            "Cek kesadaran dan pernapasan korban secara perlahan.",
            "Jangan tinggalkan korban sendirian; catat waktu awal gejala.",
            "Hubungi PSC 119 untuk evakuasi ambulans ke IGD terdekat.",
        ],
        "notes": notes,
        "timeline": timeline,
        "disclaimer": CLINICAL_DISCLAIMER,
    }
