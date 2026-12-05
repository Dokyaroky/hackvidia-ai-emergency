"""Canonical CSV Schemas, Kaggle Dataset Adapters & Synthetic Bootstrap Generators.

Supports both:
1. Real public clinical datasets (Kaggle Stroke Prediction, UCI Heart Disease)
2. Volunteer B.E.F.A.S.T. landmark CSV datasets (privacy-safe numerical features)
3. Synthetic bootstrap datasets for immediate local/Colab testing & CI verification.

IMPORTANT: Synthetic bootstrap datasets are for technical pipeline verification and
hackathon demonstration ONLY — replace with real vetted datasets + clinical review
before any clinical deployment.
"""

from __future__ import annotations

from pathlib import Path
from typing import Dict, List

import numpy as np
import pandas as pd

DATASETS_DIR = Path(__file__).resolve().parent / "datasets"

# ---------------------------------------------------------------------------
# Canonical Feature Lists (shared between training scripts & inference engine)
# ---------------------------------------------------------------------------

STROKE_FEATURES: List[str] = [
    "age",
    "sex_male",          # 1 = Male, 0 = Female
    "hypertension",      # 0/1
    "heart_disease",     # 0/1
    "avg_glucose_mg_dl",
    "bmi",
    "smoking_current",   # 0/1
    "smoking_former",    # 0/1
]

CARDIAC_FEATURES: List[str] = [
    "age",
    "sex_male",
    "systolic_bp",
    "cholesterol_mg_dl",
    "fasting_glucose_high",  # 1 if > 120 mg/dL
    "resting_hr",
    "hypertension",
    "diabetes",
    "smoking_current",
    "chest_pain_reported",   # 0/1
]

BEFAST_ML_FEATURES: List[str] = [
    "trunk_tilt_deg",           # Step B abs degrees
    "lateral_sway_std",         # Step B norm std
    "dizziness_reported",       # Step B 0/1
    "ptosis_asymmetry",         # Step E norm eye opening diff
    "gaze_conjugacy_error",     # Step E |gaze_L - gaze_R|
    "vision_symptom_reported",  # Step E 0/1
    "mouth_droop_adj",          # Step F baseline-adjusted mouth corner droop
    "smile_blendshape_diff",    # Step F |smileL - smileR|
    "arm_median_diff",          # Step A median |L - R| wrist height
    "arm_max_drift_drop",       # Step A max downward pronator drift
    "speech_similarity",        # Step S 0..1 transcript accuracy
    "speech_syllable_rate",     # Step S syl/sec
    "speech_pause_ratio",       # Step S 0..1 pause fraction
    "speech_slurred_reported",  # Step S 0/1
]

HOLISTIC_FEATURES: List[str] = [
    # Live AI #1 & acute signals
    "befast_flag_count",        # 0..5
    "befast_ml_risk",           # 0..1 from AI #1
    "stroke_baseline_risk",     # 0..1 from AI #1
    "cardiac_baseline_risk",    # 0..1 from AI #1
    "wearable_anomaly_score",   # 0..1
    "spo2_pct",                 # 70..100
    "hr_delta_from_baseline",   # live_hr - expected_resting_hr
    "acute_chest_pain",         # 0/1
    "acute_shortness_breath",   # 0/1
    # Patient longitudinal medical history
    "age",
    "hypertension",             # 0/1
    "diabetes",                 # 0/1
    "atrial_fibrillation",      # 0/1
    "coronary_heart_disease",   # 0/1
    "prior_stroke_or_tia",      # 0/1
    "asthma_copd",              # 0/1
    "anticoagulants",           # 0/1 (Warfarin/DOAC)
    "beta_blockers",            # 0/1
    "insulin_or_sulfonylurea",  # 0/1
]

# Holistic triage target classes (0..3)
HOLISTIC_CLASSES: Dict[int, str] = {
    0: "LOW_ROUTINE",
    1: "MODERATE_TELEMEDICINE",
    2: "HIGH_URGENT_EVAL",
    3: "CRITICAL_IMMEDIATE_SOS",
}


# ---------------------------------------------------------------------------
# Kaggle Real-Dataset Adapters
# ---------------------------------------------------------------------------


def load_kaggle_stroke_csv(csv_path: Path) -> pd.DataFrame:
    """Adapt Kaggle `healthcare-dataset-stroke-data.csv` into canonical STROKE_FEATURES + `label`."""
    df = pd.read_csv(csv_path)
    if set(STROKE_FEATURES + ["label"]).issubset(df.columns):
        return df[STROKE_FEATURES + ["label"]].dropna().copy()

    # Standard Kaggle Stroke dataset columns:
    # gender, age, hypertension, heart_disease, avg_glucose_level, bmi, smoking_status, stroke
    out = pd.DataFrame()
    out["age"] = pd.to_numeric(df["age"], errors="coerce")
    out["sex_male"] = (df["gender"].astype(str).str.lower() == "male").astype(int)
    out["hypertension"] = pd.to_numeric(df["hypertension"], errors="coerce").fillna(0).astype(int)
    out["heart_disease"] = pd.to_numeric(df["heart_disease"], errors="coerce").fillna(0).astype(int)
    out["avg_glucose_mg_dl"] = pd.to_numeric(df["avg_glucose_level"], errors="coerce")
    bmi_col = pd.to_numeric(df["bmi"], errors="coerce")
    out["bmi"] = bmi_col.fillna(bmi_col.median())
    smoke = df["smoking_status"].astype(str).str.lower()
    out["smoking_current"] = smoke.str.contains("smokes").astype(int)
    out["smoking_former"] = smoke.str.contains("formerly").astype(int)
    out["label"] = pd.to_numeric(df["stroke"], errors="coerce").astype(int)
    return out.dropna().reset_index(drop=True)


def load_kaggle_heart_csv(csv_path: Path) -> pd.DataFrame:
    """Adapt UCI/Kaggle `heart.csv` into canonical CARDIAC_FEATURES + `label`."""
    df = pd.read_csv(csv_path)
    if set(CARDIAC_FEATURES + ["label"]).issubset(df.columns):
        return df[CARDIAC_FEATURES + ["label"]].dropna().copy()

    # Standard UCI/Kaggle Heart dataset columns:
    # age, sex, cp, trestbps (or RestingBP), chol (or Cholesterol), fbs (or FastingBS), thalach (or MaxHR), target (or HeartDisease)
    col = {c.lower(): c for c in df.columns}
    out = pd.DataFrame()
    out["age"] = pd.to_numeric(df[col["age"]], errors="coerce")
    sex_raw = df[col["sex"]]
    if sex_raw.dtype == object:
        out["sex_male"] = (sex_raw.astype(str).str.upper().str.startswith("M")).astype(int)
    else:
        out["sex_male"] = pd.to_numeric(sex_raw, errors="coerce").fillna(0).astype(int)

    bp_key = col.get("trestbps") or col.get("restingbp")
    chol_key = col.get("chol") or col.get("cholesterol")
    fbs_key = col.get("fbs") or col.get("fastingbs")
    hr_key = col.get("thalach") or col.get("maxhr")
    cp_key = col.get("cp") or col.get("chestpaintype")
    tgt_key = col.get("target") or col.get("heartdisease")

    bp = pd.to_numeric(df[bp_key], errors="coerce").replace(0, np.nan)
    out["systolic_bp"] = bp.fillna(bp.median())
    chol = pd.to_numeric(df[chol_key], errors="coerce").replace(0, np.nan)
    out["cholesterol_mg_dl"] = chol.fillna(chol.median())
    out["fasting_glucose_high"] = pd.to_numeric(df[fbs_key], errors="coerce").fillna(0).astype(int)
    out["resting_hr"] = np.clip(pd.to_numeric(df[hr_key], errors="coerce").fillna(78) * 0.55, 50, 125)
    out["hypertension"] = (out["systolic_bp"] >= 140).astype(int)
    out["diabetes"] = out["fasting_glucose_high"]
    out["smoking_current"] = 0
    if df[cp_key].dtype == object:
        out["chest_pain_reported"] = (df[cp_key].astype(str).str.upper() != "ASY").astype(int)
    else:
        out["chest_pain_reported"] = (pd.to_numeric(df[cp_key], errors="coerce").fillna(0) > 0).astype(int)
    out["label"] = (pd.to_numeric(df[tgt_key], errors="coerce") > 0).astype(int)
    return out.dropna().reset_index(drop=True)


# ---------------------------------------------------------------------------
# Realistic Synthetic Bootstrap Generators (for instant local/Colab training)
# ---------------------------------------------------------------------------


def generate_bootstrap_stroke_df(n_samples: int = 2500, seed: int = 42) -> pd.DataFrame:
    rng = np.random.default_rng(seed)
    age = rng.integers(18, 88, size=n_samples).astype(float)
    sex_male = rng.integers(0, 2, size=n_samples)
    hypertension = (rng.random(n_samples) < (0.08 + 0.008 * np.maximum(0, age - 35))).astype(int)
    heart_disease = (rng.random(n_samples) < (0.03 + 0.006 * np.maximum(0, age - 45))).astype(int)
    avg_glucose = np.clip(rng.normal(98 + 0.45 * age + 28 * hypertension, 32, size=n_samples), 58, 310)
    bmi = np.clip(rng.normal(25.5 + 2.5 * hypertension, 5.2, size=n_samples), 16, 50)
    smoke_r = rng.random(n_samples)
    smoking_current = (smoke_r < 0.22).astype(int)
    smoking_former = ((smoke_r >= 0.22) & (smoke_r < 0.42)).astype(int)

    logit = (
        -6.2
        + 0.068 * age
        + 0.95 * hypertension
        + 1.15 * heart_disease
        + 0.011 * np.maximum(0, avg_glucose - 110)
        + 0.03 * np.maximum(0, bmi - 25)
        + 0.45 * smoking_current
        + 0.20 * smoking_former
        + rng.normal(0, 0.45, size=n_samples)
    )
    prob = 1.0 / (1.0 + np.exp(-logit))
    label = (rng.random(n_samples) < prob).astype(int)

    return pd.DataFrame(
        {
            "age": age,
            "sex_male": sex_male,
            "hypertension": hypertension,
            "heart_disease": heart_disease,
            "avg_glucose_mg_dl": np.round(avg_glucose, 1),
            "bmi": np.round(bmi, 1),
            "smoking_current": smoking_current,
            "smoking_former": smoking_former,
            "label": label,
        }
    )


def generate_bootstrap_cardiac_df(n_samples: int = 2200, seed: int = 43) -> pd.DataFrame:
    rng = np.random.default_rng(seed)
    age = rng.integers(22, 85, size=n_samples).astype(float)
    sex_male = rng.integers(0, 2, size=n_samples)
    hypertension = (rng.random(n_samples) < (0.10 + 0.009 * np.maximum(0, age - 35))).astype(int)
    diabetes = (rng.random(n_samples) < (0.06 + 0.005 * np.maximum(0, age - 40))).astype(int)
    systolic_bp = np.clip(rng.normal(118 + 26 * hypertension + 0.25 * (age - 30), 14, size=n_samples), 90, 210)
    cholesterol = np.clip(rng.normal(192 + 0.7 * (age - 30) + 20 * diabetes, 38, size=n_samples), 120, 380)
    fasting_high = ((diabetes == 1) | (rng.random(n_samples) < 0.08)).astype(int)
    resting_hr = np.clip(rng.normal(73 + 6 * hypertension, 10, size=n_samples), 48, 125)
    smoking = (rng.random(n_samples) < 0.25).astype(int)
    chest_pain = (rng.random(n_samples) < (0.12 + 0.18 * hypertension + 0.15 * smoking)).astype(int)

    logit = (
        -5.8
        + 0.055 * age
        + 0.45 * sex_male
        + 0.028 * np.maximum(0, systolic_bp - 120)
        + 0.012 * np.maximum(0, cholesterol - 200)
        + 0.75 * diabetes
        + 0.65 * smoking
        + 1.35 * chest_pain
        + rng.normal(0, 0.45, size=n_samples)
    )
    prob = 1.0 / (1.0 + np.exp(-logit))
    label = (rng.random(n_samples) < prob).astype(int)

    return pd.DataFrame(
        {
            "age": age,
            "sex_male": sex_male,
            "systolic_bp": np.round(systolic_bp, 1),
            "cholesterol_mg_dl": np.round(cholesterol, 1),
            "fasting_glucose_high": fasting_high,
            "resting_hr": np.round(resting_hr, 1),
            "hypertension": hypertension,
            "diabetes": diabetes,
            "smoking_current": smoking,
            "chest_pain_reported": chest_pain,
            "label": label,
        }
    )


def generate_bootstrap_befast_df(n_samples: int = 1600, seed: int = 44) -> pd.DataFrame:
    """Synthetic landmark + speech DSP feature table (55% normal, 45% acute neurological signs)."""
    rng = np.random.default_rng(seed)
    n_neg = int(n_samples * 0.55)
    n_pos = n_samples - n_neg

    # Normal volunteers
    neg = pd.DataFrame(
        {
            "trunk_tilt_deg": np.abs(rng.normal(2.5, 2.2, n_neg)),
            "lateral_sway_std": np.clip(rng.normal(0.018, 0.012, n_neg), 0.002, 0.065),
            "dizziness_reported": (rng.random(n_neg) < 0.03).astype(int),
            "ptosis_asymmetry": np.clip(rng.normal(0.015, 0.010, n_neg), 0.0, 0.045),
            "gaze_conjugacy_error": np.clip(rng.normal(0.04, 0.025, n_neg), 0.0, 0.13),
            "vision_symptom_reported": (rng.random(n_neg) < 0.02).astype(int),
            "mouth_droop_adj": np.clip(rng.normal(0.018, 0.012, n_neg), 0.0, 0.052),
            "smile_blendshape_diff": np.clip(rng.normal(0.05, 0.04, n_neg), 0.0, 0.17),
            "arm_median_diff": np.clip(rng.normal(0.05, 0.035, n_neg), 0.0, 0.16),
            "arm_max_drift_drop": np.clip(rng.normal(0.03, 0.025, n_neg), 0.0, 0.12),
            "speech_similarity": np.clip(rng.normal(0.88, 0.08, n_neg), 0.62, 1.0),
            "speech_syllable_rate": np.clip(rng.normal(3.3, 0.65, n_neg), 1.8, 5.5),
            "speech_pause_ratio": np.clip(rng.normal(0.08, 0.07, n_neg), 0.0, 0.30),
            "speech_slurred_reported": np.zeros(n_neg, dtype=int),
            "label": np.zeros(n_neg, dtype=int),
        }
    )

    # Positive acute neuro presentations (randomly affecting 1..3 B.E.F.A.S.T. domains per sample)
    pos = pd.DataFrame(
        {
            "trunk_tilt_deg": np.abs(rng.normal(3.0, 2.5, n_pos)),
            "lateral_sway_std": np.clip(rng.normal(0.02, 0.015, n_pos), 0.002, 0.07),
            "dizziness_reported": np.zeros(n_pos, dtype=int),
            "ptosis_asymmetry": np.clip(rng.normal(0.018, 0.012, n_pos), 0.0, 0.048),
            "gaze_conjugacy_error": np.clip(rng.normal(0.05, 0.03, n_pos), 0.0, 0.14),
            "vision_symptom_reported": np.zeros(n_pos, dtype=int),
            "mouth_droop_adj": np.clip(rng.normal(0.02, 0.015, n_pos), 0.0, 0.052),
            "smile_blendshape_diff": np.clip(rng.normal(0.06, 0.04, n_pos), 0.0, 0.18),
            "arm_median_diff": np.clip(rng.normal(0.06, 0.04, n_pos), 0.0, 0.17),
            "arm_max_drift_drop": np.clip(rng.normal(0.04, 0.03, n_pos), 0.0, 0.13),
            "speech_similarity": np.clip(rng.normal(0.86, 0.09, n_pos), 0.60, 1.0),
            "speech_syllable_rate": np.clip(rng.normal(3.1, 0.6, n_pos), 1.8, 5.0),
            "speech_pause_ratio": np.clip(rng.normal(0.10, 0.08, n_pos), 0.0, 0.30),
            "speech_slurred_reported": np.zeros(n_pos, dtype=int),
            "label": np.ones(n_pos, dtype=int),
        }
    )

    # Inject realistic domain abnormalities (Face, Arm, Speech, Balance, Eyes)
    for i in range(n_pos):
        affected = rng.choice(["B", "E", "F", "A", "S"], size=int(rng.integers(1, 4)), replace=False)
        if "B" in affected:
            pos.at[i, "trunk_tilt_deg"] = float(rng.uniform(12.5, 26.0))
            pos.at[i, "lateral_sway_std"] = float(rng.uniform(0.08, 0.19))
            pos.at[i, "dizziness_reported"] = int(rng.random() < 0.7)
        if "E" in affected:
            pos.at[i, "ptosis_asymmetry"] = float(rng.uniform(0.058, 0.14))
            pos.at[i, "gaze_conjugacy_error"] = float(rng.uniform(0.17, 0.38))
            pos.at[i, "vision_symptom_reported"] = int(rng.random() < 0.65)
        if "F" in affected:
            pos.at[i, "mouth_droop_adj"] = float(rng.uniform(0.065, 0.18))
            pos.at[i, "smile_blendshape_diff"] = float(rng.uniform(0.24, 0.72))
        if "A" in affected:
            pos.at[i, "arm_median_diff"] = float(rng.uniform(0.20, 0.55))
            pos.at[i, "arm_max_drift_drop"] = float(rng.uniform(0.17, 0.50))
        if "S" in affected:
            pos.at[i, "speech_similarity"] = float(rng.uniform(0.10, 0.52))
            pos.at[i, "speech_syllable_rate"] = float(rng.uniform(0.5, 1.45))
            pos.at[i, "speech_pause_ratio"] = float(rng.uniform(0.38, 0.78))
            pos.at[i, "speech_slurred_reported"] = int(rng.random() < 0.75)

    return pd.concat([neg, pos], ignore_index=True).sample(frac=1.0, random_state=seed).reset_index(drop=True)


def generate_bootstrap_holistic_df(n_samples: int = 3000, seed: int = 45) -> pd.DataFrame:
    """Generate fused [live AI #1 signals + medical history] triage dataset for AI #2 training."""
    rng = np.random.default_rng(seed)

    age = rng.integers(18, 88, size=n_samples).astype(float)
    hypertension = (rng.random(n_samples) < (0.10 + 0.008 * np.maximum(0, age - 35))).astype(int)
    diabetes = (rng.random(n_samples) < (0.06 + 0.005 * np.maximum(0, age - 40))).astype(int)
    afib = (rng.random(n_samples) < (0.02 + 0.004 * np.maximum(0, age - 50))).astype(int)
    chd = (rng.random(n_samples) < (0.03 + 0.005 * np.maximum(0, age - 45))).astype(int)
    prior_stroke = (rng.random(n_samples) < (0.02 + 0.004 * np.maximum(0, age - 50))).astype(int)
    asthma_copd = (rng.random(n_samples) < 0.12).astype(int)

    anticoag = ((afib == 1) | (prior_stroke == 1) & (rng.random(n_samples) < 0.55)).astype(int)
    beta_block = ((hypertension == 1) & (rng.random(n_samples) < 0.45) | (chd == 1) & (rng.random(n_samples) < 0.6)).astype(int)
    insulin = ((diabetes == 1) & (rng.random(n_samples) < 0.45)).astype(int)

    # Simulate realistic acute scenarios mix (45% routine, 25% mild/moderate, 15% high urgent, 15% critical)
    scenario = rng.choice([0, 1, 2, 3], size=n_samples, p=[0.42, 0.25, 0.16, 0.17])

    befast_flags = np.zeros(n_samples, dtype=int)
    befast_ml = np.clip(rng.normal(0.08, 0.06, n_samples), 0.0, 0.35)
    wearable_anom = np.clip(rng.normal(0.10, 0.08, n_samples), 0.0, 0.40)
    spo2 = np.clip(rng.normal(97.8, 0.9, n_samples), 94.5, 100.0)
    hr_delta = rng.normal(2.0, 7.0, n_samples)
    chest_pain = np.zeros(n_samples, dtype=int)
    sob = np.zeros(n_samples, dtype=int)

    # Scenario 1: Mild / Moderate physiological elevation
    m1 = scenario == 1
    wearable_anom[m1] = rng.uniform(0.30, 0.65, m1.sum())
    hr_delta[m1] = rng.uniform(16, 36, m1.sum())
    spo2[m1] = rng.uniform(93.0, 96.5, m1.sum())
    sob[m1] = (rng.random(m1.sum()) < 0.35).astype(int)

    # Scenario 2: High urgent risk (strong vital anomaly + high medical risk or chest pain)
    m2 = scenario == 2
    wearable_anom[m2] = rng.uniform(0.60, 0.95, m2.sum())
    hr_delta[m2] = rng.uniform(32, 62, m2.sum())
    spo2[m2] = rng.uniform(90.5, 94.5, m2.sum())
    chest_pain[m2] = (rng.random(m2.sum()) < 0.55).astype(int)
    sob[m2] = (rng.random(m2.sum()) < 0.55).astype(int)
    befast_ml[m2] = rng.uniform(0.30, 0.60, m2.sum())

    # Scenario 3: Critical emergency (acute B.E.F.A.S.T. positive or severe hypoxemia)
    m3 = scenario == 3
    befast_flags[m3] = rng.integers(1, 5, size=m3.sum())
    befast_ml[m3] = rng.uniform(0.65, 0.99, m3.sum())
    wearable_anom[m3] = rng.uniform(0.55, 0.98, m3.sum())
    spo2[m3] = np.where(rng.random(m3.sum()) < 0.35, rng.uniform(82.0, 89.5, m3.sum()), rng.uniform(92.0, 97.5, m3.sum()))
    hr_delta[m3] = rng.uniform(25, 68, m3.sum())

    stroke_base = np.clip(0.04 + 0.005 * np.maximum(0, age - 40) + 0.18 * hypertension + 0.25 * prior_stroke + 0.16 * afib, 0.01, 0.95)
    cardiac_base = np.clip(0.05 + 0.004 * np.maximum(0, age - 40) + 0.18 * hypertension + 0.28 * chd + 0.14 * diabetes, 0.01, 0.95)

    # Clinical triage label integrating BOTH live acute signals AND medical history burden
    history_burden = (
        0.35 * prior_stroke
        + 0.30 * chd
        + 0.25 * afib
        + 0.18 * hypertension
        + 0.15 * diabetes
        + 0.15 * anticoag
        + 0.006 * np.maximum(0, age - 50)
    )
    severity_score = (
        2.4 * (befast_flags > 0).astype(float)
        + 1.6 * befast_ml
        + 1.3 * wearable_anom
        + 2.2 * (spo2 < 90.0).astype(float)
        + 0.8 * (spo2 < 93.0).astype(float)
        + 1.1 * chest_pain
        + 0.6 * sob
        + 0.016 * np.maximum(0, hr_delta - 12.0)
        + 0.95 * history_burden
        + rng.normal(0, 0.18, n_samples)
    )

    label = np.zeros(n_samples, dtype=int)
    label[severity_score >= 1.15] = 1
    label[severity_score >= 2.25] = 2
    label[(severity_score >= 3.30) | (befast_flags >= 1) | (spo2 < 90.0)] = 3

    return pd.DataFrame(
        {
            "befast_flag_count": befast_flags,
            "befast_ml_risk": np.round(befast_ml, 4),
            "stroke_baseline_risk": np.round(stroke_base, 4),
            "cardiac_baseline_risk": np.round(cardiac_base, 4),
            "wearable_anomaly_score": np.round(wearable_anom, 4),
            "spo2_pct": np.round(spo2, 1),
            "hr_delta_from_baseline": np.round(hr_delta, 1),
            "acute_chest_pain": chest_pain,
            "acute_shortness_breath": sob,
            "age": age,
            "hypertension": hypertension,
            "diabetes": diabetes,
            "atrial_fibrillation": afib,
            "coronary_heart_disease": chd,
            "prior_stroke_or_tia": prior_stroke,
            "asthma_copd": asthma_copd,
            "anticoagulants": anticoag,
            "beta_blockers": beta_block,
            "insulin_or_sulfonylurea": insulin,
            "label": label,
        }
    )
