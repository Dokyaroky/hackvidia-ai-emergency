"""Model Registry for loading and hot-reloading self-trained AI #1 and AI #2 artifacts.

Models trained locally or via Google Colab are placed in `models/trained/`:
- stroke_risk_model.joblib       (AI #1 — Chronic Stroke Risk)
- cardiac_risk_model.joblib      (AI #1 — Cardiovascular Risk)
- befast_classifier.joblib       (AI #1 — B.E.F.A.S.T. Landmark/DSP Classifier)
- holistic_condition_model.joblib (AI #2 — Overall Patient Condition + Medical History Triage)
- metrics_disease_ai.json        (Evaluation metrics for AI #1)
- metrics_holistic_ai.json       (Evaluation metrics for AI #2)

If a model file has not been trained yet, the registry safely reports `loaded=False`
so runtime services fall back to calibrated clinical heuristics without crashing.
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any, Dict, Optional

import joblib

BASE_DIR = Path(__file__).resolve().parent.parent
TRAINED_MODELS_DIR = BASE_DIR / "models" / "trained"

MODEL_FILES: Dict[str, str] = {
    "stroke_risk": "stroke_risk_model.joblib",
    "cardiac_risk": "cardiac_risk_model.joblib",
    "befast_classifier": "befast_classifier.joblib",
    "holistic_condition": "holistic_condition_model.joblib",
}

METRICS_FILES: Dict[str, str] = {
    "disease_ai": "metrics_disease_ai.json",
    "holistic_ai": "metrics_holistic_ai.json",
}


class ModelRegistry:
    """Lazy-loading, hot-reloadable registry for joblib ML pipelines."""

    def __init__(self, models_dir: Path = TRAINED_MODELS_DIR) -> None:
        self.models_dir = models_dir
        self._cache: Dict[str, Any] = {}
        self._metrics: Dict[str, Any] = {}
        self._loaded_once = False

    def reload(self) -> Dict[str, Any]:
        """Reload all `.joblib` models and `.json` metric reports from disk."""
        self.models_dir.mkdir(parents=True, exist_ok=True)
        self._cache.clear()
        self._metrics.clear()

        for key, filename in MODEL_FILES.items():
            path = self.models_dir / filename
            if path.exists():
                self._cache[key] = joblib.load(path)

        for key, filename in METRICS_FILES.items():
            path = self.models_dir / filename
            if path.exists():
                try:
                    self._metrics[key] = json.loads(path.read_text(encoding="utf-8"))
                except Exception:
                    self._metrics[key] = {"error": "Invalid metrics JSON"}

        self._loaded_once = True
        return self.status()

    def get_model(self, key: str) -> Optional[Any]:
        if not self._loaded_once:
            self.reload()
        return self._cache.get(key)

    def status(self) -> Dict[str, Any]:
        if not self._loaded_once:
            self.reload()
        models_info = {}
        for key, filename in MODEL_FILES.items():
            path = self.models_dir / filename
            models_info[key] = {
                "filename": filename,
                "loaded": key in self._cache,
                "exists_on_disk": path.exists(),
                "size_kb": round(path.stat().st_size / 1024.0, 1) if path.exists() else 0.0,
            }
        return {
            "models_dir": str(self.models_dir),
            "models": models_info,
            "metrics": self._metrics,
        }


_REGISTRY = ModelRegistry()


def get_model_registry() -> ModelRegistry:
    return _REGISTRY
