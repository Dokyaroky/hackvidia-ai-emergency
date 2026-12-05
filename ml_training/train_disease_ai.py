"""Self-Trainable Script for AI #1 — Disease & Acute Symptom Analytics.

Trains three calibrated scikit-learn models and exports them to `models/trained/`:
1. `stroke_risk_model.joblib`  — Chronic Stroke Risk (supports Kaggle Stroke CSV or bootstrap)
2. `cardiac_risk_model.joblib` — Cardiovascular Risk (supports UCI/Kaggle Heart CSV or bootstrap)
3. `befast_classifier.joblib`  — Acute B.E.F.A.S.T. Neurological Classifier (landmark/DSP CSV or bootstrap)

Usage:
    # Train immediately with synthetic bootstrap datasets (for testing/demo):
    python -m ml_training.train_disease_ai --bootstrap

    # Train using your own downloaded Kaggle CSVs + volunteer B.E.F.A.S.T. CSV:
    python -m ml_training.train_disease_ai \
        --stroke-csv ml_training/datasets/healthcare-dataset-stroke-data.csv \
        --heart-csv ml_training/datasets/heart.csv \
        --befast-csv ml_training/datasets/befast_features.csv
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
from typing import Any, Dict, List, Optional

import joblib
import numpy as np
import pandas as pd
from sklearn.calibration import CalibratedClassifierCV
from sklearn.ensemble import HistGradientBoostingClassifier, RandomForestClassifier
from sklearn.metrics import (
    confusion_matrix,
    f1_score,
    precision_score,
    recall_score,
    roc_auc_score,
)
from sklearn.model_selection import train_test_split

from ai_service.model_registry import TRAINED_MODELS_DIR
from ml_training.dataset_schemas import (
    BEFAST_ML_FEATURES,
    CARDIAC_FEATURES,
    DATASETS_DIR,
    STROKE_FEATURES,
    generate_bootstrap_befast_df,
    generate_bootstrap_cardiac_df,
    generate_bootstrap_stroke_df,
    load_kaggle_heart_csv,
    load_kaggle_stroke_csv,
)


def _train_binary_model(
    df: pd.DataFrame,
    feature_cols: List[str],
    model_name: str,
    use_rf: bool = False,
    seed: int = 42,
) -> tuple[Any, Dict[str, Any]]:
    X = df[feature_cols].astype(float)
    y = df["label"].astype(int)

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.20, stratify=y, random_state=seed
    )

    if use_rf:
        base = RandomForestClassifier(
            n_estimators=200,
            max_depth=10,
            class_weight="balanced",
            random_state=seed,
            n_jobs=-1,
        )
    else:
        base = HistGradientBoostingClassifier(
            max_iter=180,
            max_depth=6,
            learning_rate=0.06,
            class_weight="balanced",
            random_state=seed,
        )

    # Calibrate probabilities so risk scores reflect true event probability
    clf = CalibratedClassifierCV(base, method="sigmoid", cv=3)
    clf.fit(X_train, y_train)

    y_prob = clf.predict_proba(X_test)[:, 1]
    # Use screening-oriented threshold (0.40) to prioritize Sensitivity / low FNR
    threshold = 0.40
    y_pred = (y_prob >= threshold).astype(int)

    tn, fp, fn, tp = confusion_matrix(y_test, y_pred, labels=[0, 1]).ravel()
    sensitivity = float(recall_score(y_test, y_pred, zero_division=0))
    specificity = float(tn / (tn + fp)) if (tn + fp) > 0 else 1.0
    precision = float(precision_score(y_test, y_pred, zero_division=0))
    f1 = float(f1_score(y_test, y_pred, zero_division=0))
    fpr = float(fp / (fp + tn)) if (fp + tn) > 0 else 0.0
    fnr = float(fn / (fn + tp)) if (fn + tp) > 0 else 0.0
    auc = float(roc_auc_score(y_test, y_prob)) if len(np.unique(y_test)) > 1 else 0.0

    # Fit an uncalibrated reference estimator for readable feature importances
    if use_rf:
        ref_est = RandomForestClassifier(
            n_estimators=150, max_depth=8, class_weight="balanced", random_state=seed
        ).fit(X_train, y_train)
        importances = {
            col: round(float(val), 4)
            for col, val in zip(feature_cols, ref_est.feature_importances_)
        }
    else:
        ref_est = RandomForestClassifier(
            n_estimators=120, max_depth=8, class_weight="balanced", random_state=seed
        ).fit(X_train, y_train)
        importances = {
            col: round(float(val), 4)
            for col, val in zip(feature_cols, ref_est.feature_importances_)
        }

    artifact = {
        "model_name": model_name,
        "feature_cols": feature_cols,
        "threshold": threshold,
        "model": clf,
        "feature_importances": importances,
        "trained_at_utc": datetime.now(timezone.utc).isoformat(),
    }

    metrics = {
        "model_name": model_name,
        "samples_total": int(len(df)),
        "samples_train": int(len(X_train)),
        "samples_test": int(len(X_test)),
        "positive_rate": round(float(y.mean()), 4),
        "threshold": threshold,
        "roc_auc": round(auc, 4),
        "sensitivity_recall": round(sensitivity, 4),
        "specificity": round(specificity, 4),
        "precision": round(precision, 4),
        "f1_score": round(f1, 4),
        "false_positive_rate": round(fpr, 4),
        "false_negative_rate": round(fnr, 4),
        "confusion_matrix": {"tp": int(tp), "fp": int(fp), "tn": int(tn), "fn": int(fn)},
        "top_features": dict(sorted(importances.items(), key=lambda kv: kv[1], reverse=True)[:6]),
    }
    return artifact, metrics


def train_all_disease_models(
    stroke_csv: Optional[Path] = None,
    heart_csv: Optional[Path] = None,
    befast_csv: Optional[Path] = None,
    bootstrap: bool = False,
    output_dir: Path = TRAINED_MODELS_DIR,
) -> Dict[str, Any]:
    output_dir.mkdir(parents=True, exist_ok=True)
    DATASETS_DIR.mkdir(parents=True, exist_ok=True)

    report: Dict[str, Any] = {
        "trained_at_utc": datetime.now(timezone.utc).isoformat(),
        "models": {},
    }

    # 1. Stroke Risk Model
    if stroke_csv and stroke_csv.exists():
        stroke_df = load_kaggle_stroke_csv(stroke_csv)
        stroke_src = f"csv:{stroke_csv.name}"
    elif bootstrap:
        stroke_df = generate_bootstrap_stroke_df()
        stroke_df.to_csv(DATASETS_DIR / "bootstrap_stroke.csv", index=False)
        stroke_src = "synthetic_bootstrap"
    else:
        raise FileNotFoundError("Provide --stroke-csv or pass --bootstrap to generate demo training data.")

    stroke_art, stroke_metrics = _train_binary_model(stroke_df, STROKE_FEATURES, "stroke_risk_ai1")
    stroke_art["data_source"] = stroke_src
    stroke_metrics["data_source"] = stroke_src
    joblib.dump(stroke_art, output_dir / "stroke_risk_model.joblib")
    report["models"]["stroke_risk"] = stroke_metrics

    # 2. Cardiac Risk Model
    if heart_csv and heart_csv.exists():
        cardiac_df = load_kaggle_heart_csv(heart_csv)
        cardiac_src = f"csv:{heart_csv.name}"
    elif bootstrap:
        cardiac_df = generate_bootstrap_cardiac_df()
        cardiac_df.to_csv(DATASETS_DIR / "bootstrap_cardiac.csv", index=False)
        cardiac_src = "synthetic_bootstrap"
    else:
        raise FileNotFoundError("Provide --heart-csv or pass --bootstrap.")

    cardiac_art, cardiac_metrics = _train_binary_model(cardiac_df, CARDIAC_FEATURES, "cardiac_risk_ai1")
    cardiac_art["data_source"] = cardiac_src
    cardiac_metrics["data_source"] = cardiac_src
    joblib.dump(cardiac_art, output_dir / "cardiac_risk_model.joblib")
    report["models"]["cardiac_risk"] = cardiac_metrics

    # 3. B.E.F.A.S.T. Multi-Modal Landmark + Speech DSP Classifier
    if befast_csv and befast_csv.exists():
        befast_df = pd.read_csv(befast_csv)
        befast_src = f"csv:{befast_csv.name}"
    elif bootstrap:
        befast_df = generate_bootstrap_befast_df()
        befast_df.to_csv(DATASETS_DIR / "bootstrap_befast_features.csv", index=False)
        befast_src = "synthetic_bootstrap"
    else:
        raise FileNotFoundError("Provide --befast-csv or pass --bootstrap.")

    befast_art, befast_metrics = _train_binary_model(
        befast_df, BEFAST_ML_FEATURES, "befast_classifier_ai1", use_rf=True
    )
    befast_art["data_source"] = befast_src
    befast_metrics["data_source"] = befast_src
    joblib.dump(befast_art, output_dir / "befast_classifier.joblib")
    report["models"]["befast_classifier"] = befast_metrics

    metrics_path = output_dir / "metrics_disease_ai.json"
    metrics_path.write_text(json.dumps(report, indent=2), encoding="utf-8")
    return report


def main() -> None:
    parser = argparse.ArgumentParser(description="Train AI #1 (Disease & B.E.F.A.S.T. Analytics)")
    parser.add_argument("--stroke-csv", type=Path, default=None)
    parser.add_argument("--heart-csv", type=Path, default=None)
    parser.add_argument("--befast-csv", type=Path, default=None)
    parser.add_argument("--bootstrap", action="store_true", help="Generate synthetic bootstrap data if CSVs omitted")
    args = parser.parse_args()

    rep = train_all_disease_models(
        stroke_csv=args.stroke_csv,
        heart_csv=args.heart_csv,
        befast_csv=args.befast_csv,
        bootstrap=args.bootstrap,
    )
    print(json.dumps(rep, indent=2))


if __name__ == "__main__":
    main()
