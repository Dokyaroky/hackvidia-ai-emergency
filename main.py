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
import math
import threading
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional

import cv2
import numpy as np
from fastapi import FastAPI, HTTPException, Query, Response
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
from ai_service.dehydration_screening import evaluate_dehydration, get_dehydration_catalog
from ai_service.disease_analytics import run_disease_analytics
from ai_service.holistic_condition import run_holistic_assessment
from ai_service.medico_rag import get_medico_engine, list_medico_topics
from ai_service.melanoma_abcde import analyze_melanoma_frame
from ai_service.model_registry import get_model_registry
from ai_service.sepsis_screening import evaluate_sepsis_qsofa, get_sepsis_catalog
from ai_service.wearable_anomaly import analyze_live_wearable_stream, run_wearable_scenario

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
    sender_device_id: Optional[str] = Field(default=None)
    patient_summary: Optional[Dict[str, Any]] = Field(default=None)


class SOSAcknowledgeRequest(BaseModel):
    responder_name: str = Field(default="dr. Nadia Putri (Nakes Terverifikasi)")


class SOSChatMessageRequest(BaseModel):
    sender: str = Field(..., min_length=1, max_length=80)
    role: str = Field(default="patient", pattern="^(patient|responder|medico)$")
    message: str = Field(..., min_length=1, max_length=600)


class LiveWearablePointSchema(BaseModel):
    timestamp: str = Field(default="")
    heart_rate_bpm: float = Field(..., ge=20, le=250)
    spo2_pct: Optional[float] = Field(default=None, ge=50, le=100)
    activity_spm: float = Field(default=2.0, ge=0, le=250)
    signal_quality: float = Field(default=0.95, ge=0.0, le=1.0)


class LiveWearableAnalyzeRequest(BaseModel):
    readings: List[LiveWearablePointSchema] = Field(default_factory=list, max_length=180)
    baseline_resting_hr: float = Field(default=72.0, ge=35, le=130)
    beta_blockers: bool = False


class DehydrationEvaluateRequest(BaseModel):
    urine_color_level: int = Field(default=2, ge=1, le=8)
    symptoms: Dict[str, bool] = Field(default_factory=dict)
    hours_since_last_drink: float = Field(default=2.0, ge=0.0, le=72.0)
    live_heart_rate_bpm: Optional[float] = Field(default=None, ge=25, le=240)
    baseline_resting_hr: float = Field(default=72.0, ge=35, le=130)
    age: Optional[float] = Field(default=None, ge=1, le=120)


class SepsisEvaluateRequest(BaseModel):
    altered_mental_status: bool = False
    respiratory_rate_high: bool = False
    low_systolic_bp_or_shock: bool = False
    systolic_bp_mmhg: Optional[float] = Field(default=None, ge=40, le=260)
    respiratory_rate_bpm: Optional[float] = Field(default=None, ge=5, le=60)
    temperature_c: Optional[float] = Field(default=None, ge=32.0, le=43.0)
    live_heart_rate_bpm: Optional[float] = Field(default=None, ge=25, le=240)
    live_spo2_pct: Optional[float] = Field(default=None, ge=50, le=100)
    infection_sources: List[str] = Field(default_factory=list)
    chills_or_mottled_skin: bool = False
    no_urine_12h: bool = False
    age: Optional[float] = Field(default=None, ge=1, le=120)
    immunocompromised_or_diabetes: bool = False


class MedicoChatRequest(BaseModel):
    message: str = Field(..., max_length=1200)
    emergency_mode: bool = False
    medical_profile: Optional[Dict[str, Any]] = None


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
# In-Memory Real-Time Cross-Device 1 km Haversine SOS Broadcast Hub
# ---------------------------------------------------------------------------
_SOS_LOCK = threading.Lock()
_SOS_HUB: Dict[str, Any] = {
    "active": False,
    "seq": 0,
    "acknowledged": False,
    "acknowledged_by": None,
    "sender_device_id": None,
    "event": None,
    "chat_messages": [],
}


def _haversine_meters(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    """Compute geodesic distance in meters between two WGS84 coordinates."""
    r_earth = 6371000.0
    phi1, phi2 = math.radians(lat1), math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dlam = math.radians(lng2 - lng1)
    a = math.sin(dphi / 2.0) ** 2 + math.cos(phi1) * math.cos(phi2) * math.sin(dlam / 2.0) ** 2
    return 2.0 * r_earth * math.atan2(math.sqrt(a), math.sqrt(max(0.0, 1.0 - a)))


# Pre-warm ML models and Medico RAG index at import/startup so cold starts are instant
try:
    get_model_registry().reload()
    get_medico_engine()
except Exception:
    pass


# ---------------------------------------------------------------------------
# Health & Model Registry Endpoints
# ---------------------------------------------------------------------------


@app.get("/api/health")
def health_check() -> Dict[str, Any]:
    reg = get_model_registry().status()
    loaded_count = sum(1 for m in reg.get("models", {}).values() if m.get("loaded"))
    return {
        "status": "ok",
        "version": "0.5.0",
        "trained_models_loaded": loaded_count,
        "modules": [
            "ai1_disease_analytics",
            "ai2_holistic_condition_fusion",
            "befast_sequential_session",
            "befast_cv_blendshapes_iris",
            "speech_dsp_analyzer",
            "melanoma_abcde_cv",
            "cancer_caution_quiz",
            "dehydration_screening",
            "sepsis_qsofa_screening",
            "medico_grounded_rag",
            "wearable_ble_live_isolation_forest",
            "emergency_1km_haversine_hub",
        ],
        "disclaimer": CLINICAL_DISCLAIMER,
    }


@app.get("/api/ai/models")
def list_trained_models() -> Dict[str, Any]:
    status = get_model_registry().status()
    status["engines"] = {
        "mediapipe_face_pose": {"ready": True, "type": "Computer Vision (478 Face + 33 Pose)"},
        "opencv_melanoma_abcde": {"ready": True, "type": "Computer Vision (CIE-LAB RAM-only)"},
        "scipy_speech_dsp": {"ready": True, "type": "Audio DSP (300-3000 Hz + STT)"},
        "wearable_isolation_forest": {"ready": True, "type": "150-Tree Live BLE Anomaly AI"},
        "dehydration_clinical_ai": {"ready": True, "type": "Hydration & Urine-Scale Engine"},
        "sepsis_qsofa_ai": {"ready": True, "type": "Sepsis-3 qSOFA Clinical Triage"},
        "medico_rag_nlp": {"ready": True, "type": f"Grounded TF-IDF RAG ({len(list_medico_topics())} Protokol P3K)"},
    }
    return status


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


@app.post("/api/wearable/analyze-live")
def analyze_live_wearable(req: LiveWearableAnalyzeRequest) -> Dict[str, Any]:
    """Run IsolationForest anomaly analysis on genuine real-time BLE smartwatch readings."""
    return analyze_live_wearable_stream(
        readings=[r.model_dump() for r in req.readings],
        baseline_resting_hr=req.baseline_resting_hr,
        beta_blockers=req.beta_blockers,
    )


# ---------------------------------------------------------------------------
# Cek Dehidrasi, Metode SEPSIS (qSOFA), & Asisten AI Medico (RAG)
# ---------------------------------------------------------------------------


@app.get("/api/dehydration/questions")
def get_dehydration_questions() -> Dict[str, Any]:
    return get_dehydration_catalog()


@app.post("/api/dehydration/evaluate")
def post_dehydration_evaluate(req: DehydrationEvaluateRequest) -> Dict[str, Any]:
    return evaluate_dehydration(
        urine_color_level=req.urine_color_level,
        symptoms=req.symptoms,
        hours_since_last_drink=req.hours_since_last_drink,
        live_heart_rate_bpm=req.live_heart_rate_bpm,
        baseline_resting_hr=req.baseline_resting_hr,
        age=req.age,
    )


@app.get("/api/sepsis/questions")
def get_sepsis_questions() -> Dict[str, Any]:
    return get_sepsis_catalog()


@app.post("/api/sepsis/evaluate")
def post_sepsis_evaluate(req: SepsisEvaluateRequest) -> Dict[str, Any]:
    return evaluate_sepsis_qsofa(
        altered_mental_status=req.altered_mental_status,
        respiratory_rate_high=req.respiratory_rate_high,
        low_systolic_bp_or_shock=req.low_systolic_bp_or_shock,
        systolic_bp_mmhg=req.systolic_bp_mmhg,
        respiratory_rate_bpm=req.respiratory_rate_bpm,
        temperature_c=req.temperature_c,
        live_heart_rate_bpm=req.live_heart_rate_bpm,
        live_spo2_pct=req.live_spo2_pct,
        infection_sources=req.infection_sources,
        chills_or_mottled_skin=req.chills_or_mottled_skin,
        no_urine_12h=req.no_urine_12h,
        age=req.age,
        immunocompromised_or_diabetes=req.immunocompromised_or_diabetes,
    )


@app.get("/api/medico/topics")
def get_medico_topics() -> Dict[str, Any]:
    return {"topics": list_medico_topics()}


@app.post("/api/medico/chat")
def post_medico_chat(req: MedicoChatRequest) -> Dict[str, Any]:
    return get_medico_engine().answer(
        message=req.message,
        emergency_mode=req.emergency_mode,
        medical_profile=req.medical_profile,
    )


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
    if req.sender_device_id:
        event["sender_device_id"] = req.sender_device_id
    now_hm = datetime.now(timezone.utc).strftime("%H:%M UTC")
    with _SOS_LOCK:
        _SOS_HUB["seq"] += 1
        _SOS_HUB["active"] = True
        _SOS_HUB["acknowledged"] = False
        _SOS_HUB["acknowledged_by"] = None
        _SOS_HUB["sender_device_id"] = req.sender_device_id
        event["broadcast_seq"] = _SOS_HUB["seq"]
        _SOS_HUB["event"] = event
        _SOS_HUB["chat_messages"] = [
            {
                "id": 1,
                "sender": "Medico",
                "role": "medico",
                "message": (
                    "Sinyal SOS aktif! Tetap tenang — lokasi GPS & Medical ID Anda telah disiarkan "
                    "ke penolong dan Puskesmas dalam radius 1 km."
                ),
                "time": now_hm,
            }
        ]
    return event


@app.get("/api/emergency/sos/active")
def get_active_sos(
    response: Response,
    lat: Optional[float] = Query(default=None),
    lng: Optional[float] = Query(default=None),
    radius_m: float = Query(default=1000.0, ge=50.0, le=50000.0),
    device_id: Optional[str] = Query(default=None),
) -> Dict[str, Any]:
    response.headers["Cache-Control"] = "no-store, no-cache, must-revalidate"
    with _SOS_LOCK:
        active = bool(_SOS_HUB["active"])
        event = _SOS_HUB["event"]
        ack = bool(_SOS_HUB["acknowledged"])
        sender_id = _SOS_HUB["sender_device_id"]
        is_self = bool(device_id and sender_id and device_id == sender_id)

        distance_m: Optional[int] = None
        eta_min: Optional[int] = None
        within_radius = True
        if active and event and lat is not None and lng is not None:
            loc = event.get("location") or {}
            ev_lat = loc.get("lat")
            ev_lng = loc.get("lng")
            if ev_lat is not None and ev_lng is not None:
                dist = _haversine_meters(float(lat), float(lng), float(ev_lat), float(ev_lng))
                distance_m = int(round(dist))
                eta_min = max(1, int(math.ceil(dist / 80.0)))
                within_radius = dist <= float(radius_m)

        should_alert = active and not ack and not is_self and within_radius
        return {
            "active": active,
            "seq": _SOS_HUB["seq"],
            "acknowledged": ack,
            "acknowledged_by": _SOS_HUB["acknowledged_by"],
            "distance_m": distance_m,
            "eta_min": eta_min,
            "radius_m": int(round(radius_m)),
            "within_radius": within_radius,
            "is_self": is_self,
            "should_alert": should_alert,
            "event": event,
        }


@app.get("/api/emergency/sos/chat")
def get_sos_chat(response: Response) -> Dict[str, Any]:
    response.headers["Cache-Control"] = "no-store, no-cache, must-revalidate"
    with _SOS_LOCK:
        return {
            "active": _SOS_HUB["active"],
            "messages": list(_SOS_HUB["chat_messages"]),
        }


@app.post("/api/emergency/sos/chat")
def post_sos_chat(req: SOSChatMessageRequest) -> Dict[str, Any]:
    now_hm = datetime.now(timezone.utc).strftime("%H:%M UTC")
    with _SOS_LOCK:
        msg = {
            "id": len(_SOS_HUB["chat_messages"]) + 1,
            "sender": req.sender.strip(),
            "role": req.role,
            "message": req.message.strip(),
            "time": now_hm,
        }
        _SOS_HUB["chat_messages"].append(msg)
        return {"ok": True, "message": msg, "messages": list(_SOS_HUB["chat_messages"])}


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
        _SOS_HUB["chat_messages"].append(
            {
                "id": len(_SOS_HUB["chat_messages"]) + 1,
                "sender": req.responder_name,
                "role": "responder",
                "message": "Saya sudah menerima lokasi & Medical ID Anda dan sedang menuju lokasi sekarang. Tetap tenang!",
                "time": datetime.now(timezone.utc).strftime("%H:%M UTC"),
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
        _SOS_HUB["sender_device_id"] = None
        _SOS_HUB["event"] = None
        _SOS_HUB["chat_messages"] = []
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
