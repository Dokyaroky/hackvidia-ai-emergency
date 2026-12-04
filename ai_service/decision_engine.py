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


def evaluate_full_befast_report(
    session_id: str,
    step_results: Dict[str, Dict[str, Any]],
    snapshots: Optional[Dict[str, Optional[str]]] = None,
    onset_minutes_ago: Optional[int] = None,
) -> Dict[str, Any]:
    """Aggregate completed B, E, F, A, S sequential tests into a comprehensive Step T Final Report."""
    now = datetime.now(timezone.utc)
    snaps = snapshots or {}

    step_meta = [
        ("B", "Balance (Keseimbangan & Postur)"),
        ("E", "Eyes (Lirikan Mata & Kelopak)"),
        ("F", "Face (Simetri Senyum Wajah)"),
        ("A", "Arms (Ketahanan & Drift Lengan)"),
        ("S", "Speech (Kejelasan & Kelancaran Bicara)"),
    ]

    scorecard: List[Dict[str, Any]] = []
    flagged_letters: List[str] = []
    flagged_descriptions: List[str] = []
    incomplete_letters: List[str] = []

    for code, label in step_meta:
        res = step_results.get(code)
        if not res or not res.get("completed"):
            incomplete_letters.append(code)
            scorecard.append(
                {
                    "code": code,
                    "label": label,
                    "completed": False,
                    "flag": False,
                    "status": "BELUM_DILAKUKAN",
                    "summary": "Tes belum diselesaikan.",
                    "metrics": {},
                    "snapshot": None,
                }
            )
            continue

        is_flag = bool(res.get("flag", False))
        if is_flag:
            flagged_letters.append(code)
            flagged_descriptions.append(f"{code} ({label}): {res.get('summary', '')}")

        scorecard.append(
            {
                "code": code,
                "label": label,
                "completed": True,
                "flag": is_flag,
                "status": res.get("status", "SELESAI"),
                "summary": res.get("summary", ""),
                "reasons": res.get("reasons", []),
                "metrics": res.get("metrics", {}),
                "timeseries": res.get("timeseries"),
                "transcript_analysis": res.get("transcript_analysis"),
                "acoustic_analysis": res.get("acoustic_analysis"),
                "snapshot": snaps.get(code),
            }
        )

    # Golden window calculation (270 minutes = 4.5 hours standard IV thrombolysis window)
    if onset_minutes_ago is None or onset_minutes_ago < 0:
        golden_window = {
            "onset_minutes_ago": None,
            "remaining_minutes": None,
            "status": "UNKNOWN_ONSET",
            "message": "Waktu awal gejala belum diketahui. Catat waktu terakhir pasien terlihat normal untuk dokter IGD.",
        }
    elif onset_minutes_ago <= 270:
        remaining = 270 - onset_minutes_ago
        golden_window = {
            "onset_minutes_ago": onset_minutes_ago,
            "remaining_minutes": remaining,
            "status": "WITHIN_GOLDEN_WINDOW",
            "message": (
                f"Masih dalam Golden Window 4,5 jam (tersisa ±{remaining} menit dari batas 270 menit trombolisis IV). "
                "Penanganan IGD segera sangat krusial."
            ),
        }
    else:
        golden_window = {
            "onset_minutes_ago": onset_minutes_ago,
            "remaining_minutes": 0,
            "status": "BEYOND_4_5_HOURS",
            "message": (
                f"Gejala sudah berlangsung ±{onset_minutes_ago} menit (>4,5 jam). "
                "Tetap segera bawa ke IGD rumah sakit dengan layanan stroke untuk evaluasi lanjutan (mis. trombektomi)."
            ),
        }

    # Overall verdict
    if len(flagged_letters) >= 1:
        overall_risk = "HIGH_RISK_IMMEDIATE_EVALUATION"
        verdict_title = f"PERINGATAN: {len(flagged_letters)} Indikator B.E.F.A.S.T. Terdeteksi ({', '.join(flagged_letters)})"
        recommended_action = (
            "Sistem mendeteksi indikasi yang mengarah pada tanda B.E.F.A.S.T. "
            "Jangan menunda — segera aktifkan SOS Darurat atau hubungi PSC 119 untuk evaluasi medis IGD."
        )
        suggest_sos = True
        first_aid_steps = [
            "Segera hubungi PSC 119 / aktifkan SOS dan informasikan waktu awal gejala kepada petugas medis.",
            "Posisikan korban duduk bersandar atau berbaring miring dengan kepala terangkat ~30°.",
            "Jangan memberikan makanan, minuman, atau obat apa pun melalui mulut (risiko tersedak).",
            "Longgarkan pakaian ketat di sekitar leher dan pantau napas serta kesadaran korban.",
        ]
    elif incomplete_letters:
        overall_risk = "INCOMPLETE_SCREENING"
        verdict_title = "Pemeriksaan Belum Lengkap — Tidak Ada Tanda Terdeteksi pada Langkah yang Selesai"
        recommended_action = (
            f"Langkah {', '.join(incomplete_letters)} belum diselesaikan. Lengkapi seluruh rangkaian B.E.F.A.S.T. "
            "atau segera tekan SOS jika korban mengalami gejala darurat."
        )
        suggest_sos = False
        first_aid_steps = [
            "Lengkapi tes yang belum selesai jika kondisi aman.",
            "Jika muncul pusing hebat, wajah turun, lengan lemah, atau bicara pelo, langsung tekan SOS.",
        ]
    else:
        overall_risk = "NO_SIGNS_DETECTED"
        verdict_title = "Tidak Ada Indikasi B.E.F.A.S.T. Terdeteksi (Bukan Jaminan Bebas Stroke)"
        recommended_action = (
            "Kelima pemeriksaan AI (Balance, Eyes, Face, Arms, Speech) tidak menunjukkan penyimpangan menonjol saat ini. "
            "Namun, AI tidak dapat menyingkirkan kemungkinan stroke. Jika korban tetap merasa tidak normal, segera cari bantuan medis."
        )
        suggest_sos = False
        first_aid_steps = [
            "Tetap pantau kondisi pengguna selama beberapa jam ke depan.",
            "Ulangi pemeriksaan atau segera hubungi PSC 119 jika gejala baru muncul.",
        ]

    # Build concise handoff text for PSC 119 / IGD paramedics
    handoff_lines = [
        f"=== RINGKASAN SKRINING AI B.E.F.A.S.T. ({session_id}) ===",
        f"Waktu Selesai (UTC): {now.strftime('%Y-%m-%d %H:%M:%S')}",
        f"Status Risiko: {overall_risk}",
        f"Indikator Terpicu: {', '.join(flagged_letters) if flagged_letters else 'Tidak ada'}",
        f"Golden Window: {golden_window['message']}",
        "--- Rincian Per Tes ---",
    ]
    for item in scorecard:
        mark = "[FLAG]" if item["flag"] else ("[OK]" if item["completed"] else "[SKIP]")
        handoff_lines.append(f"{mark} {item['code']} - {item['label']}: {item['summary']}")
    handoff_lines.append("Catatan: Hasil skrining AI awal, bukan diagnosis medis.")

    return {
        "session_id": session_id,
        "completed_at_utc": now.isoformat(),
        "overall_risk": overall_risk,
        "verdict_title": verdict_title,
        "recommended_action": recommended_action,
        "suggest_sos": suggest_sos,
        "flagged_letters": flagged_letters,
        "flagged_count": len(flagged_letters),
        "completed_count": 5 - len(incomplete_letters),
        "golden_window": golden_window,
        "scorecard": scorecard,
        "first_aid_steps": first_aid_steps,
        "handoff_summary_text": "\n".join(handoff_lines),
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
