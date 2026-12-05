"""AI #2 — Overall Patient Condition & Medical-History Fusion Engine.

Fuses:
1. Live outputs from AI #1 (B.E.F.A.S.T. acute screening, Disease baseline risks, BP screening)
2. Live physiological vitals & acute symptoms (HR, SpO2, wearable anomaly score, chest pain, dyspnea)
3. Patient longitudinal Medical History (chronic conditions, active medications, allergies, baselines)

Produces:
- Calibrated 4-level Holistic Triage Verdict (LOW_ROUTINE -> CRITICAL_IMMEDIATE_SOS)
- Explainable Risk Attribution (why the patient received this risk score)
- Medication- & Allergy-Aware Clinical Guardrails (Anticoagulant thrombolysis warning,
  Insulin hypoglycemia-mimic check, Beta-blocker HR adjustment, Asthma/COPD note)
- Personalized First-Aid Guidance & Paramedic / PSC 119 Handoff Summary.
"""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any, Dict, List, Optional

import pandas as pd

from ai_service.befast_session import get_session_manager
from ai_service.decision_engine import CLINICAL_DISCLAIMER
from ai_service.disease_analytics import run_disease_analytics
from ai_service.model_registry import get_model_registry
from ml_training.dataset_schemas import HOLISTIC_CLASSES, HOLISTIC_FEATURES


def _extract_befast_features_from_session(session_id: str) -> tuple[int, List[str], Dict[str, float]]:
    """Pull numeric B.E.F.A.S.T. feature vector & flag count from an existing sequential session."""
    session = get_session_manager().get_session(session_id)
    steps = session.step_results

    b = steps.get("B", {})
    e = steps.get("E", {})
    f = steps.get("F", {})
    a = steps.get("A", {})
    s = steps.get("S", {})

    flagged = [k for k, v in [("B", b), ("E", e), ("F", f), ("A", a), ("S", s)] if v.get("flag")]

    bm = b.get("metrics", {})
    em = e.get("metrics", {})
    fm = f.get("metrics", {})
    am = a.get("metrics", {})
    st = s.get("transcript_analysis", {})
    sa = s.get("acoustic_analysis", {})

    feats = {
        "trunk_tilt_deg": abs(float(bm.get("mean_trunk_tilt_deg", 0.0))),
        "lateral_sway_std": float(bm.get("lateral_sway_std", 0.015)),
        "dizziness_reported": 1.0 if b.get("dizziness_reported") else 0.0,
        "ptosis_asymmetry": float(em.get("ptosis_asymmetry", 0.01)),
        "gaze_conjugacy_error": float(em.get("gaze_conjugacy_error", 0.04)),
        "vision_symptom_reported": 1.0 if e.get("vision_symptom_reported") else 0.0,
        "mouth_droop_adj": float(fm.get("baseline_adjusted_droop", 0.015)),
        "smile_blendshape_diff": float(fm.get("blendshape_smile_asymmetry", 0.04)),
        "arm_median_diff": float(am.get("median_height_diff", 0.05)),
        "arm_max_drift_drop": max(float(am.get("left_drift_drop", 0.0)), float(am.get("right_drift_drop", 0.0))),
        "speech_similarity": float(st.get("similarity", 0.90)) if st.get("provided") else 0.90,
        "speech_syllable_rate": float(sa.get("syllable_rate_sps", 3.2)) if sa.get("audio_available") else 3.2,
        "speech_pause_ratio": float(sa.get("pause_ratio", 0.08)) if sa.get("audio_available") else 0.08,
        "speech_slurred_reported": 1.0 if s.get("companion_slurred") else 0.0,
    }
    return len(flagged), flagged, feats


def run_holistic_assessment(
    medical_profile: Dict[str, Any],
    live_vitals: Optional[Dict[str, Any]] = None,
    befast_session_id: Optional[str] = None,
    befast_features: Optional[Dict[str, float]] = None,
    befast_flag_count_override: Optional[int] = None,
) -> Dict[str, Any]:
    """Run AI #2 Holistic Patient Condition Assessment combining AI #1 + Medical History."""
    vitals = live_vitals or {}
    now = datetime.now(timezone.utc)

    # 1. Gather B.E.F.A.S.T. features (either from live session_id or passed directly)
    flagged_letters: List[str] = []
    if befast_session_id:
        flag_count, flagged_letters, extracted_feats = _extract_befast_features_from_session(befast_session_id)
        bf_features = befast_features or extracted_feats
    else:
        bf_features = befast_features
        flag_count = int(befast_flag_count_override or 0)

    # 2. Run AI #1 (Disease & Acute Symptom Analytics)
    ai1_report = run_disease_analytics(
        profile=medical_profile,
        live_vitals=vitals,
        befast_features=bf_features,
    )
    stroke_base = float(ai1_report["diseases"]["stroke_risk"]["probability"])
    cardiac_base = float(ai1_report["diseases"]["cardiac_risk"]["probability"])
    befast_ml_risk = (
        float(ai1_report["befast_ml_analytics"]["acute_neuro_risk_score"])
        if ai1_report.get("befast_ml_analytics")
        else (0.82 if flag_count > 0 else 0.06)
    )

    # 3. Stage 1 — Medical-History Context Normalization
    beta_blockers = bool(medical_profile.get("beta_blockers", False))
    anticoagulants = bool(medical_profile.get("anticoagulants", False))
    insulin_user = bool(medical_profile.get("insulin_or_sulfonylurea", False))
    asthma_copd = bool(medical_profile.get("asthma_copd", False))
    hypertension = bool(medical_profile.get("hypertension", False))
    diabetes = bool(medical_profile.get("diabetes", False))
    afib = bool(medical_profile.get("atrial_fibrillation", False))
    chd = bool(medical_profile.get("coronary_heart_disease", False))
    prior_stroke = bool(medical_profile.get("prior_stroke_or_tia", False))
    age = float(medical_profile.get("age", 35))
    allergies = list(medical_profile.get("drug_allergies") or [])

    default_rest_hr = 60.0 if beta_blockers else 72.0
    baseline_hr = float(medical_profile.get("baseline_resting_hr", default_rest_hr))
    live_hr = float(vitals.get("heart_rate_bpm", baseline_hr))
    hr_delta = live_hr - baseline_hr

    spo2 = float(vitals.get("spo2_pct", 98.0))
    wearable_anom = float(vitals.get("wearable_anomaly_score", 0.05))
    chest_pain = 1.0 if vitals.get("acute_chest_pain") else 0.0
    shortness_breath = 1.0 if vitals.get("acute_shortness_breath") else 0.0
    systolic_bp = float(vitals.get("systolic_bp", medical_profile.get("baseline_systolic_bp", 120.0)))
    diastolic_bp = float(vitals.get("diastolic_bp", medical_profile.get("baseline_diastolic_bp", 80.0)))

    fused_row = {
        "befast_flag_count": float(flag_count),
        "befast_ml_risk": befast_ml_risk,
        "stroke_baseline_risk": stroke_base,
        "cardiac_baseline_risk": cardiac_base,
        "wearable_anomaly_score": wearable_anom,
        "spo2_pct": spo2,
        "hr_delta_from_baseline": hr_delta,
        "acute_chest_pain": chest_pain,
        "acute_shortness_breath": shortness_breath,
        "age": age,
        "hypertension": 1.0 if hypertension else 0.0,
        "diabetes": 1.0 if diabetes else 0.0,
        "atrial_fibrillation": 1.0 if afib else 0.0,
        "coronary_heart_disease": 1.0 if chd else 0.0,
        "prior_stroke_or_tia": 1.0 if prior_stroke else 0.0,
        "asthma_copd": 1.0 if asthma_copd else 0.0,
        "anticoagulants": 1.0 if anticoagulants else 0.0,
        "beta_blockers": 1.0 if beta_blockers else 0.0,
        "insulin_or_sulfonylurea": 1.0 if insulin_user else 0.0,
    }

    # 4. Stage 2 — Trainable Holistic Triage Model Prediction
    artifact = get_model_registry().get_model("holistic_condition")
    if artifact is not None:
        X = pd.DataFrame([[fused_row[c] for c in HOLISTIC_FEATURES]], columns=HOLISTIC_FEATURES)
        probs = artifact["model"].predict_proba(X)[0]
        pred_idx = int(probs.argmax())
        class_probs = {HOLISTIC_CLASSES[i]: round(float(probs[i]), 4) for i in range(len(probs))}
        model_source = f"trained_joblib:{artifact.get('data_source', 'custom')}"
    else:
        # Fallback severity scoring
        history_pts = (
            (0.35 if prior_stroke else 0.0)
            + (0.30 if chd else 0.0)
            + (0.25 if afib else 0.0)
            + (0.18 if hypertension else 0.0)
            + (0.15 if diabetes else 0.0)
            + 0.006 * max(0.0, age - 50.0)
        )
        sev = (
            2.4 * (1.0 if flag_count > 0 else 0.0)
            + 1.6 * befast_ml_risk
            + 1.3 * wearable_anom
            + 2.2 * (1.0 if spo2 < 90.0 else 0.0)
            + 1.1 * chest_pain
            + 0.6 * shortness_breath
            + 0.016 * max(0.0, hr_delta - 12.0)
            + 0.95 * history_pts
        )
        pred_idx = 3 if sev >= 3.3 else (2 if sev >= 2.25 else (1 if sev >= 1.15 else 0))
        class_probs = {HOLISTIC_CLASSES[i]: (0.85 if i == pred_idx else 0.05) for i in range(4)}
        model_source = "heuristic_fallback"

    # 5. Stage 3 — Deterministic Clinical Safety & Medication Guardrails
    guardrail_overrides: List[str] = []
    if flag_count >= 1 or befast_ml_risk >= 0.72:
        pred_idx = 3
        guardrail_overrides.append(
            f"Hard Safety Override: Indikasi akut B.E.F.A.S.T. terdeteksi ({', '.join(flagged_letters) if flagged_letters else 'ML high risk'})."
        )
    if spo2 < 90.0:
        pred_idx = 3
        guardrail_overrides.append(f"Hard Safety Override: Hipoksemia berat (SpO2 {spo2:.1f}% < 90%).")
    if (systolic_bp >= 180.0 or diastolic_bp >= 120.0) and (chest_pain or shortness_breath or flag_count > 0):
        pred_idx = 3
        guardrail_overrides.append(f"Hard Safety Override: Krisis hipertensi ({systolic_bp:.0f}/{diastolic_bp:.0f} mmHg) disertai gejala akut.")
    if chest_pain and (chd or age >= 50.0 or wearable_anom >= 0.55):
        pred_idx = 3
        guardrail_overrides.append("Hard Safety Override: Nyeri dada akut pada profil risiko kardiovaskular tinggi.")

    triage_level = HOLISTIC_CLASSES[pred_idx]
    suggest_sos = pred_idx == 3

    # 6. Medication, Comorbidity & Allergy Clinical Alerts
    medical_alerts: List[Dict[str, str]] = []
    if anticoagulants and (flag_count >= 1 or befast_ml_risk >= 0.50):
        medical_alerts.append(
            {
                "severity": "CRITICAL_IGD",
                "title": "Konsumsi Antikoagulan (Pengencer Darah)",
                "detail": (
                    "Pasien mengonsumsi antikoagulan (Warfarin/DOAC). Informasikan segera ke dokter IGD — "
                    "penting untuk evaluasi kontraindikasi trombolisis IV dan risiko perdarahan."
                ),
            }
        )
    if insulin_user and (flag_count >= 1 or befast_ml_risk >= 0.45 or hr_delta >= 25.0):
        medical_alerts.append(
            {
                "severity": "HIGH_CLINICAL",
                "title": "Waspada Hipoglikemia (Pengguna Insulin/Sulfonilurea)",
                "detail": (
                    "Hipoglikemia berat dapat menyerupai gejala stroke akut. "
                    "Minta petugas medis segera memeriksa kadar gula darah kapiler (GDS)."
                ),
            }
        )
    if beta_blockers:
        medical_alerts.append(
            {
                "severity": "CONTEXT_INFO",
                "title": "Penyesuaian Baseline Beta-Blocker",
                "detail": (
                    f"Baseline HR disesuaikan untuk konsumsi beta-blocker (baseline {baseline_hr:.0f} bpm; "
                    f"HR saat ini {live_hr:.0f} bpm, delta {hr_delta:+.0f} bpm). Beta-blocker dapat menyamarkan lonjakan HR."
                ),
            }
        )
    if asthma_copd and (spo2 < 94.0 or shortness_breath):
        medical_alerts.append(
            {
                "severity": "HIGH_CLINICAL",
                "title": "Riwayat Asma / PPOK dengan Keluhan Napas",
                "detail": "Posisikan pasien duduk tegak; bantu siapkan inhaler pereda sesuai resep dokter bila pasien sadar.",
            }
        )
    if allergies:
        medical_alerts.append(
            {
                "severity": "ALLERGY_HANDOFF",
                "title": "Alergi Obat Terdaftar",
                "detail": f"Alergi obat: {', '.join(allergies)}. Wajib disampaikan kepada tim PSC 119 / IGD.",
            }
        )

    # 7. Explainable Risk Attribution (Top contributing factors in plain language)
    raw_factors = [
        ("Indikasi B.E.F.A.S.T. Akut (AI #1)", 45.0 if flag_count > 0 else round(befast_ml_risk * 35.0, 1)),
        (f"Anomali Vital Smartwatch (SpO2 {spo2:.0f}%, ΔHR {hr_delta:+.0f} bpm)", round(wearable_anom * 28.0 + (25.0 if spo2 < 90 else (10.0 if spo2 < 94 else 0.0)) + max(0.0, hr_delta - 15.0) * 0.35, 1)),
        ("Riwayat Stroke / TIA Sebelumnya", 22.0 if prior_stroke else 0.0),
        ("Riwayat Penyakit Jantung / Fibrilasi Atrium", 18.0 if (chd or afib) else 0.0),
        ("Riwayat Hipertensi / Tekanan Darah Tinggi", 14.0 if (hypertension or systolic_bp >= 140) else 0.0),
        ("Keluhan Nyeri Dada / Sesak Napas Akut", (24.0 if chest_pain else 0.0) + (12.0 if shortness_breath else 0.0)),
        ("Riwayat Diabetes / Faktor Usia", (9.0 if diabetes else 0.0) + round(max(0.0, age - 50.0) * 0.25, 1)),
    ]
    active_factors = [(name, score) for name, score in raw_factors if score >= 2.0]
    total_pts = sum(s for _, s in active_factors) or 1.0
    explainable_factors = [
        {"factor": name, "contribution_pct": round((score / total_pts) * 100.0, 1)}
        for name, score in sorted(active_factors, key=lambda kv: kv[1], reverse=True)[:5]
    ]

    # 8. Personalized Action Guidance
    guidance_map = {
        "CRITICAL_IMMEDIATE_SOS": {
            "headline": "DARURAT MEDIS — Aktifkan SOS / Hubungi PSC 119 Sekarang",
            "steps": [
                "Segera aktifkan SOS Darurat agar responder terverifikasi terdekat (<1 km) dan kontak keluarga diberitahu.",
                "Hubungi PSC 119 dan sampaikan ringkasan riwayat medis serta daftar obat pasien.",
                "Jangan beri makan/minum lewat mulut; jaga jalan napas dan pantau kesadaran pasien.",
            ],
        },
        "HIGH_URGENT_EVAL": {
            "headline": "RISIKO TINGGI — Evaluasi Medis Segera di IGD / Klinik",
            "steps": [
                "Segera periksakan pasien ke IGD atau dokter dalam waktu dekat mengingat kombinasi gejala dan riwayat medis.",
                "Istirahatkan pasien, pantau HR dan SpO2 setiap 5 menit.",
                "Jika muncul gejala B.E.F.A.S.T. atau sesak berat, langsung tekan SOS.",
            ],
        },
        "MODERATE_TELEMEDICINE": {
            "headline": "PERLU PERHATIAN — Disarankan Konsultasi Dokter / Pemantauan Ketat",
            "steps": [
                "Lakukan pemeriksaan ulang vital sign setelah beristirahat 10–15 menit.",
                "Jadwalkan telekonsultasi dokter untuk meninjau riwayat kesehatan dan obat rutin Anda.",
            ],
        },
        "LOW_ROUTINE": {
            "headline": "KONDISI TERPANTAU STABIL (Bukan Jaminan Bebas Risiko Medis)",
            "steps": [
                "Lanjutkan pemantauan kesehatan berkala dan kepatuhan obat sesuai anjuran dokter.",
                "Tetap gunakan tombol SOS kapan saja bila muncul gejala mendadak.",
            ],
        },
    }

    history_tags = [
        lbl
        for cond, lbl in [
            (prior_stroke, "Riwayat Stroke/TIA"),
            (hypertension, "Hipertensi"),
            (diabetes, "Diabetes"),
            (afib, "Fibrilasi Atrium"),
            (chd, "Penyakit Jantung Koroner"),
            (asthma_copd, "Asma/PPOK"),
            (anticoagulants, "Obat: Antikoagulan"),
            (beta_blockers, "Obat: Beta-Blocker"),
            (insulin_user, "Obat: Insulin/Sulfonilurea"),
        ]
        if cond
    ]

    handoff_lines = [
        f"=== RINGKASAN KONDISI PASIEN (AI #2 HOLISTIC TRIAGE) ===",
        f"Waktu (UTC): {now.strftime('%Y-%m-%d %H:%M:%S')}",
        f"Level Triage: {triage_level}",
        f"Profil: Usia {int(age)} thn · Riwayat: {', '.join(history_tags) if history_tags else 'Tidak ada catatan kronis'}",
        f"Alergi Obat: {', '.join(allergies) if allergies else 'Tidak ada'}",
        f"Vital Saat Ini: HR {live_hr:.0f} bpm (Δ{hr_delta:+.0f}), SpO2 {spo2:.1f}%, TD {systolic_bp:.0f}/{diastolic_bp:.0f} mmHg",
        f"B.E.F.A.S.T. Flag: {flag_count} ({', '.join(flagged_letters) if flagged_letters else 'Tidak ada'})",
    ]
    if medical_alerts:
        handoff_lines.append("--- Peringatan Klinis & Obat ---")
        for al in medical_alerts:
            handoff_lines.append(f"[{al['severity']}] {al['title']}: {al['detail']}")
    handoff_lines.append("Catatan: Dukungan triase awal berbasis AI, bukan diagnosis klinis.")

    return {
        "ai_engine": "AI #2 — Overall Patient Condition & Medical-History Fusion",
        "timestamp_utc": now.isoformat(),
        "triage_level": triage_level,
        "triage_class_index": pred_idx,
        "suggest_sos": suggest_sos,
        "class_probabilities": class_probs,
        "model_source": model_source,
        "guardrail_overrides": guardrail_overrides,
        "explainable_factors": explainable_factors,
        "medication_and_history_alerts": medical_alerts,
        "personalized_guidance": guidance_map[triage_level],
        "context_summary": {
            "age": int(age),
            "baseline_hr_used_bpm": round(baseline_hr, 1),
            "live_hr_bpm": round(live_hr, 1),
            "hr_delta_bpm": round(hr_delta, 1),
            "spo2_pct": round(spo2, 1),
            "history_tags": history_tags,
            "drug_allergies": allergies,
        },
        "ai1_disease_analytics": ai1_report,
        "paramedic_handoff_text": "\n".join(handoff_lines),
        "disclaimer": CLINICAL_DISCLAIMER,
    }
