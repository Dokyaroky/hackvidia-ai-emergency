"""Privacy-Safe B.E.F.A.S.T. Dataset Builder (From Image Folders OR Live Webcam).

Extracts numerical MediaPipe FaceLandmarker + PoseLandmarker features into
`ml_training/datasets/befast_features.csv` WITHOUT saving raw patient photos.

Usage (from image folders — works locally AND inside Google Colab!):
    python -m ml_training.record_befast_dataset \
        --normal-dir path/to/normal_faces \
        --asymmetric-dir path/to/asymmetric_faces \
        --output ml_training/datasets/befast_features.csv
"""

from __future__ import annotations

import argparse
from pathlib import Path
from typing import Dict, List

import cv2
import pandas as pd

from ai_service.befast import get_befast_analyzer
from ml_training.dataset_schemas import BEFAST_ML_FEATURES, DATASETS_DIR

IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".bmp", ".webp"}


def extract_features_from_image(image_path: Path, label: int) -> Dict[str, float] | None:
    """Run MediaPipe Face + Pose on one image and return a canonical BEFAST_ML_FEATURES row."""
    bgr = cv2.imread(str(image_path))
    if bgr is None:
        return None

    analyzer = get_befast_analyzer()
    face = analyzer.extract_face_sample(bgr, return_annotated=False)
    eye = analyzer.extract_eye_sample(bgr, return_annotated=False)
    bal = analyzer.extract_balance_sample(bgr, return_annotated=False)
    arm = analyzer.extract_arm_sample(bgr, return_annotated=False)

    if not face.get("detected") and not arm.get("detected"):
        return None

    f_m = face.get("metrics", {})
    a_m = arm.get("metrics", {})

    return {
        "trunk_tilt_deg": abs(float(bal.get("trunk_tilt_deg", 0.0))) if bal.get("detected") else 0.0,
        "lateral_sway_std": 0.015,
        "dizziness_reported": 0.0,
        "ptosis_asymmetry": float(eye.get("ptosis_asymmetry", 0.0)) if eye.get("detected") else 0.0,
        "gaze_conjugacy_error": float(eye.get("gaze_conjugacy_error", 0.04)) if eye.get("detected") else 0.04,
        "vision_symptom_reported": 0.0,
        "mouth_droop_adj": float(f_m.get("mouth_corner_asymmetry", 0.0)),
        "smile_blendshape_diff": float(f_m.get("smile_blendshape_diff", 0.0)),
        "arm_median_diff": float(a_m.get("wrist_height_diff_norm", 0.05)) if arm.get("detected") else 0.05,
        "arm_max_drift_drop": 0.03,
        "speech_similarity": 0.90,
        "speech_syllable_rate": 3.2,
        "speech_pause_ratio": 0.08,
        "speech_slurred_reported": 0.0,
        "label": int(label),
    }


def build_csv_from_image_folders(
    normal_dir: Path,
    asymmetric_dir: Path,
    output_csv: Path = DATASETS_DIR / "befast_features.csv",
) -> pd.DataFrame:
    rows: List[Dict[str, float]] = []

    for folder, lbl in [(normal_dir, 0), (asymmetric_dir, 1)]:
        if not folder.exists():
            continue
        for img_path in sorted(folder.rglob("*")):
            if img_path.suffix.lower() in IMAGE_EXTS:
                row = extract_features_from_image(img_path, label=lbl)
                if row is not None:
                    rows.append(row)

    df = pd.DataFrame(rows, columns=BEFAST_ML_FEATURES + ["label"])
    output_csv.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(output_csv, index=False)
    print(f"Extracted {len(df)} valid landmark rows -> {output_csv}")
    return df


def main() -> None:
    parser = argparse.ArgumentParser(description="Extract MediaPipe B.E.F.A.S.T. features from image folders")
    parser.add_argument("--normal-dir", type=Path, required=True)
    parser.add_argument("--asymmetric-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, default=DATASETS_DIR / "befast_features.csv")
    args = parser.parse_args()

    build_csv_from_image_folders(args.normal_dir, args.asymmetric_dir, args.output)


if __name__ == "__main__":
    main()
