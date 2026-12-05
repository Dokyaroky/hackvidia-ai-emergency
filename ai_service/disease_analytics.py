"""AI #1 — Disease & Acute Symptom Analytics Engine.

Evaluates condition-specific screening risks using self-trained `.joblib` models
loaded via `ModelRegistry` (trained locally or in Google Colab), with calibrated
clinical heuristic fallbacks if models have not been trained yet:
1. Chronic Stroke Risk Screening (Kaggle Stroke schema)
2. Cardiovascular / Heart Disease Risk Screening (UCI/Kaggle Heart schema)
3. Hypertensive Crisis Screening (AHA blood-pressure thresholds)
4. Acute B.E.F.A.S.T. Multi-Modal Neurological Classifier (MediaPipe + Audio DSP features)

CLINICAL SAFETY NOTE:
Screening risk estimates only — NOT a clinical diagnosis.
"""

from __future__ import annotations

import math
from typing import Any, Dict, List, Optional

import pandas as pd

from ai_service.decision_engine import CLINICAL_DISCLAIMER
from ai_service.model_registry import get_model_registry
from ml_training.dataset_schemas import (
    BEFAST_ML_FEATURES,
    CARDIAC_FEATURES,
    STROKE_FEATURES,
)


def _risk_tier(prob: float) -> str:
    if prob >= 0.65:
        return "HIGH"
    if prob >= 0.35:
        return "MODERATE"
    return "LOW"


def _predict_binary(model_key: str, feature_dict: Dict[str, float], feature_cols: List[str]) -> tuple[Optional[float], str, Dict[str, float]]:
    artifact = get_model_registry().get_model(model_key)
    if artifact is None:
        return None, "heuristic_fallback", {}
    X = pd.DataFrame([[float(feature_dict.get(c, 0.0)) for c in feature_cols]], columns=feature_cols)
    prob = float(artifact["model"].predict_proba(X)[0, 1])
    return prob, f"trained_joblib:{artifact.get('data_source', 'custom')}", artifact.get("feature_importances", {})


def _sigmoid(x: float) -> float:
    return 1.0 / (1.0 + math.exp(-max(-20.0, min(20.0, x))))


def run_disease_analytics(
    profile: Dict[str, Any],
    live_vitals: Optional[Dict[str, Any]] = None,
    befast_features: Optional[Dict[str, float]] = None,
) -> Dict[str, Any]:
    """Run AI #1 Disease & Acute Symptom Analytics across stroke, cardiac, BP, and B.E.F.A.S.T."""
    vitals = live_vitals or {}

    age = float(profile.get("age", 35))
    sex_male = 1.0 if str(profile.get("sex", "male")).lower().startswith("m") else 0.0
    hypertension = 1.0 if profile.get("hypertension") else 0.0
    diabetes = 1.0 if profile.get("diabetes") else 0.0
    heart_disease = 1.0 if (profile.get("coronary_heart_disease") or profile.get("atrial_fibrillation") or profile.get("heart_disease")) else 0.0
    bmi = float(profile.get("bmi", 23.5))
    avg_glucose = float(profile.get("avg_glucose_mg_dl", 145.0 if diabetes else 96.0))
    smoking_status = str(profile.get("smoking_status", "never")).lower()
    smoking_current = 1.0 if "current" in smoking_status or smoking_status == "smokes" else 0.0
    smoking_former = 1.0 if "former" in smoking_status else 0.0

    systolic_bp = float(vitals.get("systolic_bp", profile.get("baseline_systolic_bp", 120.0)))
    diastolic_bp = float(vitals.get("diastolic_bp", profile.get("baseline_diastolic_bp", 80.0)))
    cholesterol = float(profile.get("cholesterol_mg_dl", 190.0))
    resting_hr = float(vitals.get("heart_rate_bpm", profile.get("baseline_resting_hr", 74.0)))
    chest_pain = 1.0 if vitals.get("acute_chest_pain") else 0.0

    # --- 1. Chronic Stroke Risk ---
    stroke_in = {
        "age": age,
        "sex_male": sex_male,
        "hypertension": hypertension,
        "heart_disease": heart_disease,
        "avg_glucose_mg_dl": avg_glucose,
        "bmi": bmi,
        "smoking_current": smoking_current,
        "smoking_former": smoking_former,
    }
    stroke_prob, stroke_src, _ = _predict_binary("stroke_risk", stroke_in, STROKE_FEATURES)
    if stroke_prob is None:
        stroke_prob = _sigmoid(
            -5.6 + 0.062 * age + 0.9 * hypertension + 1.1 * heart_disease + 0.01 * max(0.0, avg_glucose - 110.0) + 0.4 * smoking_current
        )

    stroke_drivers: List[str] = []
    if age >= 60:
        stroke_drivers.append(f"Usia {int(age)} tahun")
    if hypertension:
        stroke_drivers.append("Riwayat hipertensi")
    if heart_disease:
        stroke_drivers.append("Riwayat penyakit jantung / AFib")
    if profile.get("prior_stroke_or_tia"):
        stroke_drivers.append("Riwayat stroke / TIA sebelumnya")
        stroke_prob = min(0.98, stroke_prob + 0.22)
    if avg_glucose >= 140:
        stroke_drivers.append(f"Glukosa rata-rata tinggi ({avg_glucose:.0f} mg/dL)")

    # --- 2. Cardiovascular / Heart Disease Risk ---
    cardiac_in = {
        "age": age,
        "sex_male": sex_male,
        "systolic_bp": systolic_bp,
        "cholesterol_mg_dl": cholesterol,
        "fasting_glucose_high": 1.0 if (diabetes or avg_glucose >= 126.0) else 0.0,
        "resting_hr": resting_hr,
        "hypertension": hypertension,
        "diabetes": diabetes,
        "smoking_current": smoking_current,
        "chest_pain_reported": chest_pain,
    }
    cardiac_prob, cardiac_src, _ = _predict_binary("cardiac_risk", cardiac_in, CARDIAC_FEATURES)
    if cardiac_prob is None:
        cardiac_prob = _sigmoid(
            -5.3 + 0.05 * age + 0.4 * sex_male + 0.025 * max(0.0, systolic_bp - 120.0) + 0.7 * diabetes + 1.2 * chest_pain + 0.6 * smoking_current
        )

    cardiac_drivers: List[str] = []
    if chest_pain:
        cardiac_drivers.append("Keluhan nyeri dada akut")
    if systolic_bp >= 140:
        cardiac_drivers.append(f"Tekanan darah sistolik tinggi ({systolic_bp:.0f} mmHg)")
    if diabetes:
        cardiac_drivers.append("Riwayat diabetes")
    if cholesterol >= 240:
        cardiac_drivers.append(f"Kolesterol tinggi ({cholesterol:.0f} mg/dL)")
    if smoking_current:
        cardiac_drivers.append("Perokok aktif")

    # --- 3. Hypertensive Crisis Screening (AHA Guidelines) ---
    if systolic_bp >= 180.0 or diastolic_bp >= 120.0:
        bp_status = "HYPERTENSIVE_CRISIS"
        bp_risk = 0.95
        bp_note = f"Tekanan darah sangat tinggi ({systolic_bp:.0f}/{diastolic_bp:.0f} mmHg) — evaluasi medis segera!"
    elif systolic_bp >= 140.0 or diastolic_bp >= 90.0:
        bp_status = "STAGE_2_HYPERTENSION"
        bp_risk = 0.55
        bp_note = f"Tekanan darah tergolong tinggi ({systolic_bp:.0f}/{diastolic_bp:.0f} mmHg)."
    elif systolic_bp >= 130.0 or diastolic_bp >= 80.0:
        bp_status = "ELEVATED_STAGE_1"
        bp_risk = 0.25
        bp_note = f"Tekanan darah sedikit meningkat ({systolic_bp:.0f}/{diastolic_bp:.0f} mmHg)."
    else:
        bp_status = "NORMAL_RANGE"
        bp_risk = 0.08
        bp_note = f"Tekanan darah dalam kisaran normal ({systolic_bp:.0f}/{diastolic_bp:.0f} mmHg)."

    # --- 4. Acute B.E.F.A.S.T. Neurological ML Classifier (Optional if features provided) ---
    befast_result: Optional[Dict[str, Any]] = None
    if befast_features:
        bf_prob, bf_src, _ = _predict_binary("befast_classifier", befast_features, BEFAST_ML_FEATURES)
        if bf_prob is None:
            # Calibrated heuristic fallback mirroring clinical thresholds
            hits = 0
            if float(befast_features.get("trunk_tilt_deg", 0.0)) >= 12.0 or float(befast_features.get("lateral_sway_std", 0.0)) >= 0.08:
                hits += 1
            if float(befast_features.get("ptosis_asymmetry", 0.0)) >= 0.055 or float(befast_features.get("gaze_conjugacy_error", 0.0)) >= 0.18:
                hits += 1
            if float(befast_features.get("mouth_droop_adj", 0.0)) >= 0.06 or float(befast_features.get("smile_blendshape_diff", 0.0)) >= 0.22:
                hits += 1
            if float(befast_features.get("arm_median_diff", 0.0)) >= 0.20 or float(befast_features.get("arm_max_drift_drop", 0.0)) >= 0.16:
                hits += 1
            if float(befast_features.get("speech_similarity", 1.0)) < 0.55 or float(befast_features.get("speech_slurred_reported", 0.0)) >= 1.0:
                hits += 1
            bf_prob = min(0.98, 0.05 + 0.35 * hits)
        befast_result = {
            "acute_neuro_risk_score": round(bf_prob, 4),
            "tier": _risk_tier(bf_prob),
            "model_source": bf_src,
        }

    return {
        "ai_engine": "AI #1 — Disease & Symptom Analytics",
        "diseases": {
            "stroke_risk": {
                "probability": round(stroke_prob, 4),
                "tier": _risk_tier(stroke_prob),
                "model_source": stroke_src,
                "key_drivers": stroke_drivers or ["Tidak ada faktor risiko utama yang menonjol"],
            },
            "cardiac_risk": {
                "probability": round(cardiac_prob, 4),
                "tier": _risk_tier(cardiac_prob),
                "model_source": cardiac_src,
                "key_drivers": cardiac_drivers or ["Tidak ada faktor risiko kardiovaskular menonjol"],
            },
            "hypertensive_screening": {
                "probability": round(bp_risk, 4),
                "status": bp_status,
                "systolic_bp": systolic_bp,
                "diastolic_bp": diastolic_bp,
                "note": bp_note,
            },
        },
        "befast_ml_analytics": befast_result,
        "disclaimer": CLINICAL_DISCLAIMER,
    }
