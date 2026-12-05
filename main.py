"""FastAPI Server for Hackvidia 11.0 Mobile-First Dual-AI Emergency Platform.

Serves:
- Interactive Web Demo UI (static/index.html)
- AI #1 — Disease & Symptom Analytics:
    POST /api/ai/disease-analytics
- AI #2 — Overall Patient Condition & Medical-History Fusion:
    POST /api/ai/holistic-assessment
- Self-Trained Model Registry & Hot-Reload:
    GET  /api/ai/models
    POST /api/ai/models/reload
- Sequential B.E.F.A.S.T. Screening Session API:
    POST /api/befast/session/start
    POST /api/befast/session/{session_id}/step/{balance|eyes|face|arms|speech}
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
import threading
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional

import cv2
import numpy as np
from fastapi import FastAPI, HTTPException, Response
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

from ai_service.befast import get_befast_analyzer
from ai_service.befast_session import get_session_manager
from ai_service.cancer_caution import (
    evaluate_caution_knowledge_quiz,
    evaluate_caution_screening,
    get_caution_quiz_catalog,
)
from ai_service.decision_engine import CLINICAL_DISCLAIMER, create_simulated_sos_event
from ai_service.disease_analytics import run_disease_analytics
from ai_service.holistic_condition import run_holistic_assessment
from ai_service.melanoma_abcde import analyze_melanoma_frame
from ai_service.model_registry import get_model_registry
from ai_service.wearable_anomaly import run_wearable_scenario

BASE_DIR = Path(__file__).resolve().parent
STATIC_DIR = BASE_DIR / "static"
FLUTTER_WEB_DIR = BASE_DIR / "flutter_web"
FLUTTER_BUILD_DIR = BASE_DIR / "mobile_app" / "build" / "web"


def _resolve_flutter_web_dir() -> Optional[Path]:
    for candidate in (FLUTTER_WEB_DIR, FLUTTER_BUILD_DIR):
        if (candidate / "index.html").exists():
            return candidate
    return None

app = FastAPI(
    title="Hackvidia 11.0 — Mobile-First Dual-AI Emergency Healthcare API",
    description=(
        "AI #1 (Disease & B.E.F.A.S.T. Analytics) + AI #2 (Overall Condition & Medical-History Fusion) "
        "+ Sequential B.E.F.A.S.T. CV/Speech + Wearable Anomaly Detection."
    ),
    version="0.3.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


# ---------------------------------------------------------------------------
# Mobile-Ready Request Schemas
# ---------------------------------------------------------------------------


class MedicalProfileSchema(BaseModel):
    age: float = Field(default=35, ge=1, le=120)
    sex: str = Field(default="male")
    bmi: float = Field(default=23.5, ge=10, le=70)
    avg_glucose_mg_dl: Optional[float] = None
    cholesterol_mg_dl: float = Field(default=190.0)
    baseline_resting_hr: Optional[float] = None
    baseline_systolic_bp: float = Field(default=120.0)
    baseline_diastolic_bp: float = Field(default=80.0)
    smoking_status: str = Field(default="never")
    # Longitudinal medical conditions
    hypertension: bool = False
    diabetes: bool = False
    atrial_fibrillation: bool = False
    coronary_heart_disease: bool = False
    prior_stroke_or_tia: bool = False
    asthma_copd: bool = False
    # Active medications
    anticoagulants: bool = False
    antiplatelets: bool = False
    beta_blockers: bool = False
    insulin_or_sulfonylurea: bool = False
    # Allergies
    drug_allergies: List[str] = Field(default_factory=list)


class LiveVitalsSchema(BaseModel):
    heart_rate_bpm: Optional[float] = None
    spo2_pct: float = Field(default=98.0, ge=50, le=100)
    systolic_bp: Optional[float] = None
    diastolic_bp: Optional[float] = None
    wearable_anomaly_score: float = Field(default=0.05, ge=0.0, le=1.0)
    acute_chest_pain: bool = False
    acute_shortness_breath: bool = False


class DiseaseAnalyticsRequest(BaseModel):
    profile: MedicalProfileSchema
    live_vitals: Optional[LiveVitalsSchema] = None
    befast_features: Optional[Dict[str, float]] = None


class HolisticAssessmentRequest(BaseModel):
    medical_profile: MedicalProfileSchema
    live_vitals: Optional[LiveVitalsSchema] = None
    befast_session_id: Optional[str] = None
    befast_features: Optional[Dict[str, float]] = None
    befast_flag_count_override: Optional[int] = Field(default=None, ge=0, le=5)


class FrameRequest(BaseModel):
    image_base64: str = Field(..., description="Base64-encoded JPEG/PNG image")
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
    patient_summary: Optional[Dict[str, Any]] = Field(default=None)


class SOSAcknowledgeRequest(BaseModel):
    responder_name: str = Field(default="dr. Nadia Putri (Nakes Terverifikasi)")


class MelanomaAnalyzeRequest(BaseModel):
    image_base64: Optional[str] = Field(default=None)
    demo_preset: Optional[str] = Field(default=None)
    estimated_diameter_mm: float = Field(default=5.0, ge=0.5, le=100.0)
    evolving_reported: bool = Field(default=False)
    body_location: str = Field(default="Lengan / Punggung")


class CautionQuizEvaluateRequest(BaseModel):
    mode: str = Field(default="screening", description="'screening' or 'knowledge'")
    responses: Dict[str, int] = Field(default_factory=dict)
    age: Optional[float] = Field(default=None, ge=1, le=120)
    family_cancer_history: bool = Field(default=False)


# ---------------------------------------------------------------------------
# In-Memory Real-Time Cross-Device SOS Broadcast Hub
# ---------------------------------------------------------------------------
_SOS_LOCK = threading.Lock()
_SOS_HUB: Dict[str, Any] = {
    "active": False,
    "seq": 0,
    "acknowledged": False,
    "acknowledged_by": None,
    "event": None,
}


# ---------------------------------------------------------------------------
# Health & Model Registry Endpoints
# ---------------------------------------------------------------------------


@app.get("/api/health")
def health_check() -> Dict[str, Any]:
    return {
        "status": "ok",
        "version": "0.4.0",
        "modules": [
            "ai1_disease_analytics",
            "ai2_holistic_condition_fusion",
            "befast_sequential_session",
            "befast_cv_blendshapes_iris",
            "speech_dsp_analyzer",
            "melanoma_abcde_cv",
            "cancer_caution_quiz",
            "wearable_anomaly",
            "emergency_decision_engine",
        ],
        "disclaimer": CLINICAL_DISCLAIMER,
    }


@app.get("/api/ai/models")
def list_trained_models() -> Dict[str, Any]:
    return get_model_registry().status()


@app.post("/api/ai/models/reload")
def reload_trained_models() -> Dict[str, Any]:
    return get_model_registry().reload()


# ---------------------------------------------------------------------------
# Dual-AI Endpoints (AI #1 & AI #2)
# ---------------------------------------------------------------------------


@app.post("/api/ai/disease-analytics")
def api_disease_analytics(req: DiseaseAnalyticsRequest) -> Dict[str, Any]:
    return run_disease_analytics(
        profile=req.profile.model_dump(exclude_none=True),
        live_vitals=req.live_vitals.model_dump(exclude_none=True) if req.live_vitals else None,
        befast_features=req.befast_features,
    )


@app.post("/api/ai/holistic-assessment")
def api_holistic_assessment(req: HolisticAssessmentRequest) -> Dict[str, Any]:
    try:
        return run_holistic_assessment(
            medical_profile=req.medical_profile.model_dump(exclude_none=True),
            live_vitals=req.live_vitals.model_dump(exclude_none=True) if req.live_vitals else None,
            befast_session_id=req.befast_session_id,
            befast_features=req.befast_features,
            befast_flag_count_override=req.befast_flag_count_override,
        )
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc


# ---------------------------------------------------------------------------
# Sequential B.E.F.A.S.T. Session Endpoints
# ---------------------------------------------------------------------------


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


# ---------------------------------------------------------------------------
# Melanoma ABCDE Camera Screening & C.A.U.T.I.O.N. Cancer Quiz Endpoints
# ---------------------------------------------------------------------------


@app.post("/api/melanoma/analyze")
def analyze_melanoma(req: MelanomaAnalyzeRequest) -> Dict[str, Any]:
    """Run in-memory OpenCV ABCDE visual screening on a skin lesion photo or demo preset."""
    try:
        return analyze_melanoma_frame(
            image_base64=req.image_base64,
            demo_preset=req.demo_preset,
            estimated_diameter_mm=req.estimated_diameter_mm,
            evolving_reported=req.evolving_reported,
            body_location=req.body_location,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.get("/api/cancer/caution-quiz/questions")
def get_caution_questions() -> Dict[str, Any]:
    """Return C.A.U.T.I.O.N. 7-item symptom screening + 7-question cancer knowledge quiz."""
    return get_caution_quiz_catalog()


@app.post("/api/cancer/caution-quiz/evaluate")
def evaluate_caution_quiz(req: CautionQuizEvaluateRequest) -> Dict[str, Any]:
    """Evaluate C.A.U.T.I.O.N. symptom self-screening or cancer awareness knowledge quiz."""
    if req.mode == "knowledge":
        return evaluate_caution_knowledge_quiz(req.responses)
    return evaluate_caution_screening(
        responses=req.responses,
        age=req.age,
        family_cancer_history=req.family_cancer_history,
    )


@app.post("/api/emergency/sos")
def trigger_sos(req: SOSRequest) -> Dict[str, Any]:
    event = create_simulated_sos_event(
        trigger_source=req.trigger_source,
        lat=req.lat,
        lng=req.lng,
        location_label=req.location_label,
        notes=req.notes,
    )
    if req.patient_summary is not None:
        event["patient_summary"] = req.patient_summary
    with _SOS_LOCK:
        _SOS_HUB["seq"] += 1
        _SOS_HUB["active"] = True
        _SOS_HUB["acknowledged"] = False
        _SOS_HUB["acknowledged_by"] = None
        event["broadcast_seq"] = _SOS_HUB["seq"]
        _SOS_HUB["event"] = event
    return event


@app.get("/api/emergency/sos/active")
def get_active_sos(response: Response) -> Dict[str, Any]:
    response.headers["Cache-Control"] = "no-store, no-cache, must-revalidate"
    with _SOS_LOCK:
        return {
            "active": _SOS_HUB["active"],
            "seq": _SOS_HUB["seq"],
            "acknowledged": _SOS_HUB["acknowledged"],
            "acknowledged_by": _SOS_HUB["acknowledged_by"],
            "event": _SOS_HUB["event"],
        }


@app.post("/api/emergency/sos/acknowledge")
def acknowledge_active_sos(req: SOSAcknowledgeRequest) -> Dict[str, Any]:
    with _SOS_LOCK:
        if not _SOS_HUB["active"] or _SOS_HUB["event"] is None:
            return {"active": False, "acknowledged": False, "event": None}
        _SOS_HUB["acknowledged"] = True
        _SOS_HUB["acknowledged_by"] = req.responder_name
        now_str = datetime.now(timezone.utc).strftime("%H:%M:%S UTC")
        _SOS_HUB["event"]["timeline"].append(
            {
                "time": now_str,
                "event": f"KONFIRMASI REAL-TIME: {req.responder_name} menerima SOS & menuju lokasi!",
            }
        )
        return {
            "active": True,
            "seq": _SOS_HUB["seq"],
            "acknowledged": True,
            "acknowledged_by": req.responder_name,
            "event": _SOS_HUB["event"],
        }


@app.post("/api/emergency/sos/clear")
def clear_active_sos() -> Dict[str, Any]:
    with _SOS_LOCK:
        _SOS_HUB["active"] = False
        _SOS_HUB["acknowledged"] = False
        _SOS_HUB["acknowledged_by"] = None
        _SOS_HUB["event"] = None
        return {"active": False, "seq": _SOS_HUB["seq"]}


if STATIC_DIR.exists():
    app.mount("/static", StaticFiles(directory=str(STATIC_DIR)), name="static")


@app.get("/pwa")
def serve_pwa_fallback() -> FileResponse:
    """Serve the lightweight HTML/JS 16-screen Medifirst PWA prototype."""
    index_path = STATIC_DIR / "index.html"
    if not index_path.exists():
        raise HTTPException(status_code=404, detail="PWA frontend UI not found.")
    return FileResponse(str(index_path))


@app.get("/download")
def download_android_apk() -> FileResponse:
    """Serve the signed Medifirst Android APK (v1.0) directly for 1-tap mobile download."""
    apk_path = STATIC_DIR / "downloads" / "Medifirst-v1.0.apk"
    if not apk_path.exists():
        raise HTTPException(status_code=404, detail="Android APK not found.")
    return FileResponse(
        str(apk_path),
        media_type="application/vnd.android.package-archive",
        filename="Medifirst-v1.0.apk",
    )


@app.get("/manifest.json")
def serve_manifest() -> FileResponse:
    fl_dir = _resolve_flutter_web_dir()
    if fl_dir and (fl_dir / "manifest.json").exists():
        return FileResponse(str(fl_dir / "manifest.json"), media_type="application/manifest+json")
    manifest_path = STATIC_DIR / "manifest.json"
    if not manifest_path.exists():
        raise HTTPException(status_code=404, detail="PWA manifest not found.")
    return FileResponse(str(manifest_path), media_type="application/manifest+json")


_ACTIVE_FLUTTER_DIR = _resolve_flutter_web_dir()
if _ACTIVE_FLUTTER_DIR is not None:
    # Single-origin production mount: serves the real compiled Flutter app at `/`
    # while preserving `/api/*`, `/docs`, `/pwa`, and `/static/*`.
    app.mount("/", StaticFiles(directory=str(_ACTIVE_FLUTTER_DIR), html=True), name="flutter_web")
else:

    @app.get("/")
    def serve_index() -> FileResponse:
        index_path = STATIC_DIR / "index.html"
        if not index_path.exists():
            raise HTTPException(status_code=404, detail="Frontend UI not found.")
        return FileResponse(str(index_path))
