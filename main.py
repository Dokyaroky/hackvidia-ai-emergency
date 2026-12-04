"""FastAPI Server for Hackvidia 11.0 AI Emergency Response Prototype.

Serves:
- Interactive Web Demo UI (static/index.html)
- POST /api/befast/analyze-frame : Computer Vision B.E.F.A.S.T. (MediaPipe + OpenCV)
- GET  /api/wearable/scenario/{scenario_id} : Personalized IsolationForest Anomaly Detection
- POST /api/emergency/sos : Simulated Hybrid Emergency Alert (GPS + Push + SMS + Responder Dispatch)
- GET  /api/health : Health check
"""

from __future__ import annotations

import base64
from pathlib import Path
from typing import Any, Dict, Optional

import cv2
import numpy as np
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

from ai_service.befast import get_befast_analyzer
from ai_service.decision_engine import CLINICAL_DISCLAIMER, create_simulated_sos_event
from ai_service.wearable_anomaly import run_wearable_scenario

BASE_DIR = Path(__file__).resolve().parent
STATIC_DIR = BASE_DIR / "static"

app = FastAPI(
    title="Hackvidia 11.0 — AI Emergency Response Prototype",
    description=(
        "AI-Assisted B.E.F.A.S.T. Visual Screening (MediaPipe + OpenCV) & "
        "Personalized Wearable Anomaly Detection (IsolationForest + Context Filter)."
    ),
    version="0.1.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


class FrameRequest(BaseModel):
    image_base64: str = Field(..., description="Base64-encoded JPEG/PNG image (with or without data URI prefix)")
    mode: str = Field(default="both", pattern="^(face|arms|both)$")
    manual_symptoms: Optional[Dict[str, bool]] = Field(
        default=None,
        description="Optional manual B.E.F.A.S.T. checklist: balance, eyes, speech",
    )
    return_annotated: bool = True


class SOSRequest(BaseModel):
    trigger_source: str = Field(default="Manual SOS Button")
    lat: float = Field(default=-6.8915)
    lng: float = Field(default=107.6107)
    location_label: str = Field(default="Kawasan Kampus Pilot (Bandung)")
    notes: str = Field(default="")


@app.get("/api/health")
def health_check() -> Dict[str, Any]:
    return {
        "status": "ok",
        "modules": ["befast_cv", "wearable_anomaly", "emergency_decision_engine"],
        "disclaimer": CLINICAL_DISCLAIMER,
    }


@app.post("/api/befast/analyze-frame")
def analyze_befast_frame(req: FrameRequest) -> Dict[str, Any]:
    raw_b64 = req.image_base64
    if "," in raw_b64:
        raw_b64 = raw_b64.split(",", 1)[1]

    try:
        img_bytes = base64.b64decode(raw_b64)
        arr = np.frombuffer(img_bytes, dtype=np.uint8)
        frame = cv2.imdecode(arr, cv2.IMREAD_COLOR)
    except Exception as exc:
        raise HTTPException(status_code=400, detail=f"Invalid image data: {exc}") from exc

    if frame is None:
        raise HTTPException(status_code=400, detail="Could not decode image bytes.")

    analyzer = get_befast_analyzer()
    return analyzer.analyze_bgr_frame(
        bgr_frame=frame,
        mode=req.mode,
        manual_symptoms=req.manual_symptoms,
        return_annotated=req.return_annotated,
    )


@app.get("/api/wearable/scenario/{scenario_id}")
def get_wearable_scenario(scenario_id: str) -> Dict[str, Any]:
    valid = {
        "normal_baseline",
        "resting_tachycardia",
        "hypoxemia_drop",
        "exercise_false_alarm_test",
        "sensor_artifact_test",
    }
    if scenario_id not in valid:
        raise HTTPException(
            status_code=400,
            detail=f"Unknown scenario '{scenario_id}'. Valid options: {sorted(valid)}",
        )
    return run_wearable_scenario(scenario_id)


@app.post("/api/emergency/sos")
def trigger_sos(req: SOSRequest) -> Dict[str, Any]:
    return create_simulated_sos_event(
        trigger_source=req.trigger_source,
        lat=req.lat,
        lng=req.lng,
        location_label=req.location_label,
        notes=req.notes,
    )


if STATIC_DIR.exists():
    app.mount("/static", StaticFiles(directory=str(STATIC_DIR)), name="static")


@app.get("/")
def serve_index() -> FileResponse:
    index_path = STATIC_DIR / "index.html"
    if not index_path.exists():
        raise HTTPException(status_code=404, detail="Frontend UI not found.")
    return FileResponse(str(index_path))
