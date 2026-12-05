"""Self-Trainable Script for AI #2 — Overall Patient Condition & Medical History Fusion AI.

Trains a 4-class calibrated triage classifier predicting overall condition urgency:
    0: LOW_ROUTINE
    1: MODERATE_TELEMEDICINE
    2: HIGH_URGENT_EVAL
    3: CRITICAL_IMMEDIATE_SOS

Combines live AI #1 signals + patient longitudinal medical history & medications,
and saves `models/trained/holistic_condition_model.joblib` + `metrics_holistic_ai.json`.

Usage:
    python -m ml_training.train_holistic_ai --bootstrap
    python -m ml_training.train_holistic_ai --csv ml_training/datasets/my_holistic_data.csv
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
from typing import Any, Dict, Optional

import joblib
import numpy as np
import pandas as pd
from sklearn.calibration import CalibratedClassifierCV
from sklearn.ensemble import HistGradientBoostingClassifier, RandomForestClassifier
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix, f1_score
from sklearn.model_selection import train_test_split

from ai_service.model_registry import TRAINED_MODELS_DIR
from ml_training.dataset_schemas import (
    DATASETS_DIR,
    HOLISTIC_CLASSES,
    HOLISTIC_FEATURES,
    generate_bootstrap_holistic_df,
)


def train_holistic_model(
    csv_path: Optional[Path] = None,
    bootstrap: bool = False,
    output_dir: Path = TRAINED_MODELS_DIR,
    seed: int = 45,
) -> Dict[str, Any]:
    output_dir.mkdir(parents=True, exist_ok=True)
    DATASETS_DIR.mkdir(parents=True, exist_ok=True)

    if csv_path and csv_path.exists():
        df = pd.read_csv(csv_path)
        data_source = f"csv:{csv_path.name}"
    elif bootstrap:
        df = generate_bootstrap_holistic_df()
        df.to_csv(DATASETS_DIR / "bootstrap_holistic_triage.csv", index=False)
        data_source = "synthetic_bootstrap"
    else:
        raise FileNotFoundError("Provide --csv or pass --bootstrap to generate demo training data.")

    X = df[HOLISTIC_FEATURES].astype(float)
    y = df["label"].astype(int)

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.20, stratify=y, random_state=seed
    )

    base = HistGradientBoostingClassifier(
        max_iter=200,
        max_depth=6,
        learning_rate=0.06,
        class_weight="balanced",
        random_state=seed,
    )
    clf = CalibratedClassifierCV(base, method="sigmoid", cv=3)
    clf.fit(X_train, y_train)

    y_pred = clf.predict(X_test)
    acc = float(accuracy_score(y_test, y_pred))
    macro_f1 = float(f1_score(y_test, y_pred, average="macro", zero_division=0))
    cls_rep = classification_report(
        y_test,
        y_pred,
        labels=[0, 1, 2, 3],
        target_names=[HOLISTIC_CLASSES[i] for i in range(4)],
        output_dict=True,
        zero_division=0,
    )
    cm = confusion_matrix(y_test, y_pred, labels=[0, 1, 2, 3]).tolist()

    # Critical class sensitivity (Class 3 recall — most safety-critical metric!)
    crit_recall = float(cls_rep["CRITICAL_IMMEDIATE_SOS"]["recall"])

    # Compute interpretable feature importances via RandomForest reference
    rf_ref = RandomForestClassifier(
        n_estimators=140, max_depth=8, class_weight="balanced", random_state=seed
    ).fit(X_train, y_train)
    importances = {
        col: round(float(val), 4)
        for col, val in zip(HOLISTIC_FEATURES, rf_ref.feature_importances_)
    }

    artifact = {
        "model_name": "holistic_condition_ai2",
        "feature_cols": HOLISTIC_FEATURES,
        "class_names": HOLISTIC_CLASSES,
        "model": clf,
        "feature_importances": importances,
        "data_source": data_source,
        "trained_at_utc": datetime.now(timezone.utc).isoformat(),
    }
    joblib.dump(artifact, output_dir / "holistic_condition_model.joblib")

    report = {
        "model_name": "holistic_condition_ai2",
        "data_source": data_source,
        "trained_at_utc": artifact["trained_at_utc"],
        "samples_total": int(len(df)),
        "samples_train": int(len(X_train)),
        "samples_test": int(len(X_test)),
        "accuracy": round(acc, 4),
        "macro_f1": round(macro_f1, 4),
        "critical_class_sensitivity": round(crit_recall, 4),
        "confusion_matrix_4x4": cm,
        "top_features": dict(sorted(importances.items(), key=lambda kv: kv[1], reverse=True)[:8]),
    }

    (output_dir / "metrics_holistic_ai.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    return report


def main() -> None:
    parser = argparse.ArgumentParser(description="Train AI #2 (Overall Condition + Medical History Fusion)")
    parser.add_argument("--csv", type=Path, default=None)
    parser.add_argument("--bootstrap", action="store_true")
    args = parser.parse_args()

    rep = train_holistic_model(csv_path=args.csv, bootstrap=args.bootstrap)
    print(json.dumps(rep, indent=2))


if __name__ == "__main__":
    main()
