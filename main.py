"""FastAPI Server for Hackvidia 11.0 AI Emergency Response Prototype.

Serves:
- Interactive Web Demo UI (static/index.html)
- Sequential B.E.F.A.S.T. Screening Session API:
    POST /api/befast/session/start
    POST /api/befast/session/{session_id}/step/balance
    POST /api/befast/session/{session_id}/step/eyes
    POST /api/befast/session/{session_id}/step/face
    POST /api/befast/session/{session_id}/step/arms
    POST /api/befast/session/{session_id}/step/speech
    POST /api/befast/session/{session_id}/finalize
- Single-Frame B.E.F.A.S.T. API (backward compatible):
    POST /api/befast/analyze-frame
- Personalized Wearable Anomaly Detection:
    GET  /api/wearable/scenario/{scenario_id}
- Hybrid Emergency Alert Dispatch:
    POST /api/emergency/sos
- Health Check:
    GET  /api/health
"""

from __future__ import annotations

import base64
from pathlib import Path
from typing import Any, Dict, List, Optional

import cv2
import numpy as np
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

from ai_service.befast import get_befast_analyzer
from ai_service.befast_session import get_session_manager
from ai_service.decision_engine import CLINICAL_DISCLAIMER, create_simulated_sos_event
from ai_service.wearable_anomaly import run_wearable_scenario

BASE_DIR = Path(__file__).resolve().parent
STATIC_DIR = BASE_DIR / "static"

app = FastAPI(
    title="Hackvidia 11.0 — AI Emergency Response Prototype",
    description=(
        "Full Sequential AI B.E.F.A.S.T. Screening (MediaPipe Face+Iris+Blendshapes, Pose Drift, Audio Speech DSP) & "
        "Personalized Wearable Anomaly Detection (IsolationForest + Context Filter)."
    ),
    version="0.2.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


# ---------------------------------------------------------------------------
# Request Schemas
# ---------------------------------------------------------------------------


class FrameRequest(BaseModel):
    image_base64: str = Field(..., description="Base64-encoded JPEG/PNG image (with or without data URI prefix)")
    mode: str = Field(default="both", pattern="^(face|arms|both)$")
    manual_symptoms: Optional[Dict[str, bool]] = Field(default=None)
    return_annotated: bool = True


class SessionStartRequest(BaseModel):
    language: str = Field(default="id", pattern="^(id|en)$")
    arm_duration_sec: int = Field(default=8, ge=5, le=10)


class BalanceStepRequest(BaseModel):
    frames_base64: List[str] = Field(default_factory=list, max_length=40)
    dizziness_reported: Optional[bool] = None


class TaggedEyeFrame(BaseModel):
    target: str = Field(..., pattern="^(left|center|right)$")
    image_base64: str


class EyesStepRequest(BaseModel):
    frames: List[TaggedEyeFrame] = Field(default_factory=list, max_length=45)
    vision_symptom_reported: Optional[bool] = None


class FaceStepRequest(BaseModel):
    neutral_frames_base64: List[str] = Field(default_factory=list, max_length=25)
    smile_frames_base64: List[str] = Field(default_factory=list, max_length=30)


class TimedArmFrame(BaseModel):
    t_sec: float
    image_base64: str


class ArmsStepRequest(BaseModel):
    frames: List[TimedArmFrame] = Field(default_factory=list, max_length=60)


class SpeechStepRequest(BaseModel):
    wav_base64: Optional[str] = None
    transcript: Optional[str] = None
    companion_slurred: Optional[bool] = None


class FinalizeSessionRequest(BaseModel):
    onset_minutes_ago: Optional[int] = Field(default=None, ge=0, le=10080)


class SOSRequest(BaseModel):
    trigger_source: str = Field(default="Manual SOS Button")
    lat: float = Field(default=-6.8915)
    lng: float = Field(default=107.6107)
    location_label: str = Field(default="Kawasan Kampus Pilot (Bandung)")
    notes: str = Field(default="")


# ---------------------------------------------------------------------------
# Endpoints
# ---------------------------------------------------------------------------


@app.get("/api/health")
def health_check() -> Dict[str, Any]:
    return {
        "status": "ok",
        "version": "0.2.0",
        "modules": [
            "befast_sequential_session",
            "befast_cv_blendshapes_iris",
            "speech_dsp_analyzer",
            "wearable_anomaly",
            "emergency_decision_engine",
        ],
        "disclaimer": CLINICAL_DISCLAIMER,
    }


@app.post("/api/befast/session/start")
def start_befast_session(req: SessionStartRequest) -> Dict[str, Any]:
    return get_session_manager().start_session(
        language=req.language,
        arm_duration_sec=req.arm_duration_sec,
    )


@app.post("/api/befast/session/{session_id}/step/balance")
def submit_balance_step(session_id: str, req: BalanceStepRequest) -> Dict[str, Any]:
    try:
        return get_session_manager().submit_balance(
            session_id=session_id,
            frames_base64=req.frames_base64,
            dizziness_reported=req.dizziness_reported,
        )
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.post("/api/befast/session/{session_id}/step/eyes")
def submit_eyes_step(session_id: str, req: EyesStepRequest) -> Dict[str, Any]:
    try:
        tagged = [(f.target, f.image_base64) for f in req.frames]
        return get_session_manager().submit_eyes(
            session_id=session_id,
            tagged_frames=tagged,
            vision_symptom_reported=req.vision_symptom_reported,
        )
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.post("/api/befast/session/{session_id}/step/face")
def submit_face_step(session_id: str, req: FaceStepRequest) -> Dict[str, Any]:
    try:
        return get_session_manager().submit_face(
            session_id=session_id,
            neutral_frames_base64=req.neutral_frames_base64,
            smile_frames_base64=req.smile_frames_base64,
        )
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.post("/api/befast/session/{session_id}/step/arms")
def submit_arms_step(session_id: str, req: ArmsStepRequest) -> Dict[str, Any]:
    try:
        timed = [(f.t_sec, f.image_base64) for f in req.frames]
        return get_session_manager().submit_arms(session_id=session_id, timed_frames=timed)
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.post("/api/befast/session/{session_id}/step/speech")
def submit_speech_step(session_id: str, req: SpeechStepRequest) -> Dict[str, Any]:
    try:
        return get_session_manager().submit_speech(
            session_id=session_id,
            wav_base64=req.wav_base64,
            transcript=req.transcript,
            companion_slurred=req.companion_slurred,
        )
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc


@app.post("/api/befast/session/{session_id}/finalize")
def finalize_befast_session(session_id: str, req: FinalizeSessionRequest) -> Dict[str, Any]:
    try:
        return get_session_manager().finalize_session(
            session_id=session_id,
            onset_minutes_ago=req.onset_minutes_ago,
        )
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc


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
