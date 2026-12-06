"""Automated unit & API tests for Hackvidia 11.0 Sequential B.E.F.A.S.T. & Wearable AI."""

from __future__ import annotations

import base64
import io
import wave

import cv2
import numpy as np
from fastapi.testclient import TestClient

from ai_service.befast import (
    IDX_LEFT_ELBOW,
    IDX_LEFT_EYE_BOTTOM,
    IDX_LEFT_EYE_INNER,
    IDX_LEFT_EYE_OUTER,
    IDX_LEFT_EYE_TOP,
    IDX_LEFT_IRIS_CENTER,
    IDX_LEFT_SHOULDER,
    IDX_LEFT_WRIST,
    IDX_MOUTH_LEFT,
    IDX_MOUTH_RIGHT,
    IDX_POSE_NOSE,
    IDX_RIGHT_ELBOW,
    IDX_RIGHT_EYE_BOTTOM,
    IDX_RIGHT_EYE_INNER,
    IDX_RIGHT_EYE_OUTER,
    IDX_RIGHT_EYE_TOP,
    IDX_RIGHT_IRIS_CENTER,
    IDX_RIGHT_SHOULDER,
    IDX_RIGHT_WRIST,
    compute_arm_asymmetry_from_landmarks,
    compute_balance_metrics_from_landmarks,
    compute_eye_metrics_from_landmarks,
    compute_face_asymmetry_from_landmarks,
)
from ai_service.befast_session import (
    score_arms_sequence,
    score_balance_sequence,
    score_eyes_sequence,
    score_face_sequence,
)
from ai_service.decision_engine import evaluate_befast_decision
from ai_service.speech_analyzer import evaluate_speech_test
from ai_service.wearable_anomaly import run_wearable_scenario
from main import app


client = TestClient(app)


def _make_wav_base64(samples_float: np.ndarray, sample_rate: int = 16000) -> str:
    pcm = np.clip(samples_float * 32767.0, -32768, 32767).astype(np.int16)
    buf = io.BytesIO()
    with wave.open(buf, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(pcm.tobytes())
    return "data:audio/wav;base64," + base64.b64encode(buf.getvalue()).decode("ascii")


def _synthesize_pulsed_speech_wav(
    duration_sec: float = 4.0,
    syllable_hz: float = 3.2,
    sample_rate: int = 16000,
    pause_ranges: list[tuple[float, float]] | None = None,
) -> str:
    """Synthesize a clean vocal-band (650 Hz + 1300 Hz) syllable-modulated waveform."""
    t = np.linspace(0.0, duration_sec, int(sample_rate * duration_sec), endpoint=False)
    carrier = 0.6 * np.sin(2.0 * np.pi * 650.0 * t) + 0.3 * np.sin(2.0 * np.pi * 1300.0 * t)
    # Continuous fluent speech envelope pulsing at syllable_hz (peaks + smooth dips without dead gaps)
    envelope = 0.18 + 0.82 * (0.5 + 0.5 * np.sin(2.0 * np.pi * syllable_hz * t)) ** 2
    sig = 0.5 * carrier * envelope
    for start_s, end_s in (pause_ranges or []):
        sig[(t >= start_s) & (t <= end_s)] = 0.0
    return _make_wav_base64(sig, sample_rate)


# ---------------------------------------------------------------------------
# Existing Tests (Backward Compatibility)
# ---------------------------------------------------------------------------


def test_face_symmetry_normal_and_asymmetric():
    sym = {
        IDX_LEFT_EYE_OUTER: (0.35, 0.40),
        IDX_RIGHT_EYE_OUTER: (0.65, 0.40),
        IDX_LEFT_EYE_TOP: (0.38, 0.38),
        IDX_LEFT_EYE_BOTTOM: (0.38, 0.41),
        IDX_RIGHT_EYE_TOP: (0.62, 0.38),
        IDX_RIGHT_EYE_BOTTOM: (0.62, 0.41),
        IDX_MOUTH_LEFT: (0.42, 0.65),
        IDX_MOUTH_RIGHT: (0.58, 0.65),
    }
    res_sym = compute_face_asymmetry_from_landmarks(sym)
    assert res_sym["detected"] is True
    assert res_sym["flag"] is False

    asym = dict(sym)
    asym[IDX_MOUTH_RIGHT] = (0.58, 0.69)
    res_asym = compute_face_asymmetry_from_landmarks(asym)
    assert res_asym["detected"] is True
    assert res_asym["flag"] is True


def test_arm_asymmetry_balanced_and_drift():
    even = {
        IDX_LEFT_SHOULDER: (0.35, 0.45, 0.95),
        IDX_RIGHT_SHOULDER: (0.65, 0.45, 0.95),
        IDX_LEFT_ELBOW: (0.30, 0.45, 0.95),
        IDX_RIGHT_ELBOW: (0.70, 0.45, 0.95),
        IDX_LEFT_WRIST: (0.28, 0.44, 0.95),
        IDX_RIGHT_WRIST: (0.72, 0.45, 0.95),
    }
    res_even = compute_arm_asymmetry_from_landmarks(even)
    assert res_even["detected"] is True
    assert res_even["flag"] is False

    drift = dict(even)
    drift[IDX_RIGHT_WRIST] = (0.72, 0.60, 0.95)
    res_drift = compute_arm_asymmetry_from_landmarks(drift)
    assert res_drift["detected"] is True
    assert res_drift["flag"] is True


def test_clinical_safety_decision_never_claims_stroke_free():
    res_ok = evaluate_befast_decision(face_flag=False, arm_flag=False)
    assert res_ok["suggest_sos"] is False
    assert "BUKAN alat diagnosis" in res_ok["disclaimer"]
    assert "tidak dapat menyingkirkan kemungkinan stroke" in res_ok["recommended_action"]

    res_alert = evaluate_befast_decision(face_flag=True, arm_flag=False)
    assert res_alert["suggest_sos"] is True
    assert res_alert["risk_level"] == "NEEDS_IMMEDIATE_EVALUATION"


def test_wearable_scenarios_and_false_alarm_suppression():
    tach = run_wearable_scenario("resting_tachycardia")
    assert tach["escalation"]["suggest_sos"] is True
    assert tach["metrics"]["sensitivity_recall"] >= 0.8

    ex = run_wearable_scenario("exercise_false_alarm_test")
    assert ex["escalation"]["suggest_sos"] is False
    assert ex["metrics"]["false_positive_rate"] == 0.0

    art = run_wearable_scenario("sensor_artifact_test")
    assert art["escalation"]["suggest_sos"] is False
    assert art["metrics"]["false_positive_rate"] == 0.0


def test_api_endpoints():
    r = client.get("/api/health")
    assert r.status_code == 200
    assert r.json()["status"] == "ok"

    r2 = client.get("/api/wearable/scenario/hypoxemia_drop")
    assert r2.status_code == 200
    assert r2.json()["escalation"]["suggest_sos"] is True

    r3 = client.post("/api/emergency/sos", json={"trigger_source": "Pytest Verification"})
    assert r3.status_code == 200
    assert r3.json()["status"] == "ACTIVE_DISPATCH"

    blank = np.full((240, 320, 3), 128, dtype=np.uint8)
    ok, buf = cv2.imencode(".jpg", blank)
    assert ok
    b64 = base64.b64encode(buf.tobytes()).decode("ascii")
    r4 = client.post("/api/befast/analyze-frame", json={"image_base64": b64, "mode": "both"})
    assert r4.status_code == 200
    body = r4.json()
    assert body["face_analysis"]["detected"] is False
    assert body["annotated_image"].startswith("data:image/jpeg;base64,")


# ---------------------------------------------------------------------------
# New Sequential B.E.F.A.S.T. Clinical AI Algorithm Tests
# ---------------------------------------------------------------------------


def test_balance_sway_and_tilt_detection():
    # Steady upright posture across 8 frames
    steady_samples = []
    for dx in [0.0, 0.002, -0.002, 0.001, -0.001, 0.0, 0.002, -0.001]:
        lm = {
            IDX_POSE_NOSE: (0.50 + dx, 0.28, 0.95),
            IDX_LEFT_SHOULDER: (0.35 + dx, 0.50, 0.95),
            IDX_RIGHT_SHOULDER: (0.65 + dx, 0.50, 0.95),
        }
        steady_samples.append(compute_balance_metrics_from_landmarks(lm))

    res_ok = score_balance_sequence(steady_samples, dizziness_reported=False)
    assert res_ok["flag"] is False
    assert res_ok["status"] == "STABIL_VISUAL"

    # Persistent ~15 deg lateral trunk tilt
    tilted_samples = []
    for _ in range(8):
        lm = {
            IDX_POSE_NOSE: (0.56, 0.30, 0.95),
            IDX_LEFT_SHOULDER: (0.35, 0.46, 0.95),
            IDX_RIGHT_SHOULDER: (0.65, 0.54, 0.95),  # dy=0.08 over dx=0.30 -> ~14.9 deg
        }
        tilted_samples.append(compute_balance_metrics_from_landmarks(lm))

    res_tilt = score_balance_sequence(tilted_samples, dizziness_reported=False)
    assert res_tilt["flag"] is True
    assert abs(res_tilt["metrics"]["mean_trunk_tilt_deg"]) >= 12.0


def test_eye_gaze_conjugacy_and_ptosis():
    def _eye_frame(iris_l_ratio: float, iris_r_ratio: float, right_eye_droop: float = 0.0):
        # Left eye span: x in [0.30, 0.42], Right eye span: x in [0.58, 0.70]
        lm = {
            IDX_LEFT_EYE_OUTER: (0.30, 0.40),
            IDX_LEFT_EYE_INNER: (0.42, 0.40),
            IDX_RIGHT_EYE_INNER: (0.58, 0.40),
            IDX_RIGHT_EYE_OUTER: (0.70, 0.40),
            IDX_LEFT_EYE_TOP: (0.36, 0.38),
            IDX_LEFT_EYE_BOTTOM: (0.36, 0.42),
            IDX_RIGHT_EYE_TOP: (0.64, 0.38 + right_eye_droop),
            IDX_RIGHT_EYE_BOTTOM: (0.64, 0.42),
            IDX_LEFT_IRIS_CENTER: (0.30 + 0.12 * iris_l_ratio, 0.40),
            IDX_RIGHT_IRIS_CENTER: (0.58 + 0.12 * iris_r_ratio, 0.40),
        }
        return compute_eye_metrics_from_landmarks(lm)

    # Normal conjugate smooth pursuit Left (0.28) -> Center (0.50) -> Right (0.72)
    normal_seq = [
        ("left", _eye_frame(0.28, 0.29)),
        ("left", _eye_frame(0.27, 0.28)),
        ("center", _eye_frame(0.50, 0.51)),
        ("center", _eye_frame(0.50, 0.50)),
        ("right", _eye_frame(0.72, 0.71)),
        ("right", _eye_frame(0.73, 0.72)),
    ]
    res_ok = score_eyes_sequence(normal_seq, vision_symptom_reported=False)
    assert res_ok["flag"] is False
    assert res_ok["metrics"]["gaze_pursuit_range"] > 0.3

    # Unilateral ptosis (right eyelid drooped significantly)
    ptosis_seq = [
        ("left", _eye_frame(0.28, 0.28, right_eye_droop=0.03)),
        ("center", _eye_frame(0.50, 0.50, right_eye_droop=0.03)),
        ("right", _eye_frame(0.72, 0.72, right_eye_droop=0.03)),
    ]
    res_ptosis = score_eyes_sequence(ptosis_seq, vision_symptom_reported=False)
    assert res_ptosis["flag"] is True

    # Disconjugate gaze (left eye tracks right, right eye stuck left)
    disconj_seq = [
        ("left", _eye_frame(0.25, 0.55)),
        ("center", _eye_frame(0.50, 0.50)),
        ("right", _eye_frame(0.78, 0.42)),
    ]
    res_disconj = score_eyes_sequence(disconj_seq, vision_symptom_reported=False)
    assert res_disconj["flag"] is True


def test_face_neutral_to_smile_delta_and_blendshapes():
    base_lm = {
        IDX_LEFT_EYE_OUTER: (0.35, 0.40),
        IDX_RIGHT_EYE_OUTER: (0.65, 0.40),
        IDX_LEFT_EYE_TOP: (0.38, 0.38),
        IDX_LEFT_EYE_BOTTOM: (0.38, 0.41),
        IDX_RIGHT_EYE_TOP: (0.62, 0.38),
        IDX_RIGHT_EYE_BOTTOM: (0.62, 0.41),
        IDX_MOUTH_LEFT: (0.42, 0.65),
        IDX_MOUTH_RIGHT: (0.58, 0.65),
    }

    # Symmetric neutral -> symmetric smile
    neutral = [
        compute_face_asymmetry_from_landmarks(base_lm, blendshapes={"mouthSmileLeft": 0.05, "mouthSmileRight": 0.05})
        for _ in range(3)
    ]
    smile_lm_ok = dict(base_lm)
    smile_lm_ok[IDX_MOUTH_LEFT] = (0.40, 0.62)
    smile_lm_ok[IDX_MOUTH_RIGHT] = (0.60, 0.62)
    smile_ok = [
        compute_face_asymmetry_from_landmarks(smile_lm_ok, blendshapes={"mouthSmileLeft": 0.78, "mouthSmileRight": 0.75})
        for _ in range(4)
    ]
    res_ok = score_face_sequence(neutral, smile_ok)
    assert res_ok["flag"] is False

    # Asymmetric smile (right side fails to lift -> mouth droop + blendshape gap)
    smile_lm_weak = dict(base_lm)
    smile_lm_weak[IDX_MOUTH_LEFT] = (0.40, 0.61)
    smile_lm_weak[IDX_MOUTH_RIGHT] = (0.58, 0.65)
    smile_weak = [
        compute_face_asymmetry_from_landmarks(smile_lm_weak, blendshapes={"mouthSmileLeft": 0.82, "mouthSmileRight": 0.14})
        for _ in range(4)
    ]
    res_weak = score_face_sequence(neutral, smile_weak)
    assert res_weak["flag"] is True
    assert res_weak["metrics"]["blendshape_smile_asymmetry"] >= 0.5


def test_arm_temporal_pronator_drift():
    def _arm_sample(lw_y: float, rw_y: float):
        lm = {
            IDX_LEFT_SHOULDER: (0.35, 0.45, 0.95),
            IDX_RIGHT_SHOULDER: (0.65, 0.45, 0.95),
            IDX_LEFT_ELBOW: (0.30, 0.45, 0.95),
            IDX_RIGHT_ELBOW: (0.70, 0.45, 0.95),
            IDX_LEFT_WRIST: (0.28, lw_y, 0.95),
            IDX_RIGHT_WRIST: (0.72, rw_y, 0.95),
        }
        return compute_arm_asymmetry_from_landmarks(lm)

    # Stable hold over 8 seconds
    stable_seq = [(t * 1.0, _arm_sample(0.44, 0.445)) for t in range(9)]
    res_ok = score_arms_sequence(stable_seq)
    assert res_ok["flag"] is False
    assert len(res_ok["timeseries"]) == 9

    # Pronator drift: both arms start level at t=0 (0.44), right arm progressively drifts down to 0.56 by t=8s
    drift_seq = [(t * 1.0, _arm_sample(0.44, 0.44 + 0.015 * t)) for t in range(9)]
    res_drift = score_arms_sequence(drift_seq)
    assert res_drift["flag"] is True
    assert res_drift["metrics"]["right_drift_drop"] >= 0.30
    assert res_drift["metrics"]["left_drift_drop"] < 0.05


def test_speech_wav_dsp_and_transcript():
    # Clean pulsed speech WAV + accurate Indonesian transcript -> passes
    good_wav = _synthesize_pulsed_speech_wav(duration_sec=4.0, syllable_hz=3.2)
    res_ok = evaluate_speech_test(
        language="id",
        wav_base64=good_wav,
        transcript="Hari ini langit biru dan angin bertiup pelan di taman",
    )
    assert res_ok["completed"] is True
    assert res_ok["flag"] is False
    assert res_ok["transcript_analysis"]["similarity"] >= 0.95
    assert res_ok["acoustic_analysis"]["syllable_rate_sps"] >= 2.0

    # Garbled/incomplete transcript -> triggers aphasia flag
    res_aphasia = evaluate_speech_test(
        language="id",
        wav_base64=good_wav,
        transcript="hari... eee... meja rusak",
    )
    assert res_aphasia["flag"] is True

    # Silent WAV -> triggers low speech activity flag
    silent_wav = _make_wav_base64(np.zeros(16000 * 3, dtype=np.float32))
    res_silent = evaluate_speech_test(language="id", wav_base64=silent_wav)
    assert res_silent["flag"] is True

    # Hesitant broken speech with multiple long mid-sentence pauses (>50% pause ratio) -> triggers flag
    hesitant_wav = _synthesize_pulsed_speech_wav(
        duration_sec=4.0,
        syllable_hz=2.5,
        pause_ranges=[(0.5, 1.7), (2.2, 3.4)],
    )
    res_hesitant = evaluate_speech_test(language="id", wav_base64=hesitant_wav)
    assert res_hesitant["flag"] is True
    assert res_hesitant["acoustic_analysis"]["long_pause_count"] >= 2


def test_full_sequential_befast_session_api():
    # 1. Start session
    start_res = client.post("/api/befast/session/start", json={"language": "id", "arm_duration_sec": 8})
    assert start_res.status_code == 200
    sid = start_res.json()["session_id"]

    # Create a tiny valid blank JPEG frame for pipeline testing
    blank = np.full((180, 240, 3), 130, dtype=np.uint8)
    ok, buf = cv2.imencode(".jpg", blank)
    assert ok
    frame_b64 = "data:image/jpeg;base64," + base64.b64encode(buf.tobytes()).decode("ascii")

    # 2. Submit B (dizziness=False)
    r_b = client.post(
        f"/api/befast/session/{sid}/step/balance",
        json={"frames_base64": [frame_b64, frame_b64], "dizziness_reported": False},
    )
    assert r_b.status_code == 200
    assert r_b.json()["step_result"]["step"] == "B"

    # 3. Submit E (vision symptom=True -> triggers E flag!)
    r_e = client.post(
        f"/api/befast/session/{sid}/step/eyes",
        json={
            "frames": [{"target": "left", "image_base64": frame_b64}, {"target": "center", "image_base64": frame_b64}],
            "vision_symptom_reported": True,
        },
    )
    assert r_e.status_code == 200
    assert r_e.json()["step_result"]["flag"] is True

    # 4. Submit F
    r_f = client.post(
        f"/api/befast/session/{sid}/step/face",
        json={"neutral_frames_base64": [frame_b64], "smile_frames_base64": [frame_b64]},
    )
    assert r_f.status_code == 200

    # 5. Submit A
    r_a = client.post(
        f"/api/befast/session/{sid}/step/arms",
        json={"frames": [{"t_sec": 0.0, "image_base64": frame_b64}, {"t_sec": 2.0, "image_base64": frame_b64}]},
    )
    assert r_a.status_code == 200

    # 6. Submit S (clean audio + matching transcript)
    good_wav = _synthesize_pulsed_speech_wav(duration_sec=3.5, syllable_hz=3.0)
    r_s = client.post(
        f"/api/befast/session/{sid}/step/speech",
        json={
            "wav_base64": good_wav,
            "transcript": "Hari ini langit biru dan angin bertiup pelan di taman",
        },
    )
    assert r_s.status_code == 200
    assert r_s.json()["step_result"]["flag"] is False

    # 7. Finalize (Step T) with onset 45 minutes ago -> within 4.5h golden window!
    r_t = client.post(f"/api/befast/session/{sid}/finalize", json={"onset_minutes_ago": 45})
    assert r_t.status_code == 200
    report = r_t.json()
    assert report["overall_risk"] == "HIGH_RISK_IMMEDIATE_EVALUATION"
    assert "E" in report["flagged_letters"]
    assert report["suggest_sos"] is True
    assert report["golden_window"]["status"] == "WITHIN_GOLDEN_WINDOW"
    assert report["golden_window"]["remaining_minutes"] == 225
    assert len(report["scorecard"]) == 5
    assert "BUKAN alat diagnosis" in report["disclaimer"]


# ---------------------------------------------------------------------------
# New Dual-AI (AI #1 Disease Analytics + AI #2 Holistic Condition) Tests
# ---------------------------------------------------------------------------


def test_self_training_pipeline_and_model_registry_reload():
    from ai_service.model_registry import get_model_registry
    from ml_training.train_disease_ai import train_all_disease_models
    from ml_training.train_holistic_ai import train_holistic_model

    ai1_rep = train_all_disease_models(bootstrap=True)
    assert ai1_rep["models"]["stroke_risk"]["roc_auc"] >= 0.70
    assert ai1_rep["models"]["cardiac_risk"]["roc_auc"] >= 0.70
    assert ai1_rep["models"]["befast_classifier"]["sensitivity_recall"] >= 0.90

    ai2_rep = train_holistic_model(bootstrap=True)
    assert ai2_rep["critical_class_sensitivity"] >= 0.85

    r_reload = client.post("/api/ai/models/reload")
    assert r_reload.status_code == 200
    status = r_reload.json()
    for key in ("stroke_risk", "cardiac_risk", "befast_classifier", "holistic_condition"):
        assert status["models"][key]["loaded"] is True


def test_ai1_disease_analytics_api_contrast():
    low_res = client.post(
        "/api/ai/disease-analytics",
        json={
            "profile": {"age": 23, "sex": "female", "bmi": 21.0, "smoking_status": "never"},
            "live_vitals": {"heart_rate_bpm": 70, "spo2_pct": 99.0, "systolic_bp": 112, "diastolic_bp": 74},
        },
    )
    assert low_res.status_code == 200
    low_body = low_res.json()
    assert low_body["diseases"]["hypertensive_screening"]["status"] == "NORMAL_RANGE"

    high_res = client.post(
        "/api/ai/disease-analytics",
        json={
            "profile": {
                "age": 72,
                "sex": "male",
                "bmi": 31.0,
                "hypertension": True,
                "diabetes": True,
                "coronary_heart_disease": True,
                "prior_stroke_or_tia": True,
                "avg_glucose_mg_dl": 220.0,
                "smoking_status": "current",
            },
            "live_vitals": {
                "heart_rate_bpm": 102,
                "spo2_pct": 95.0,
                "systolic_bp": 188,
                "diastolic_bp": 122,
                "acute_chest_pain": True,
            },
        },
    )
    assert high_res.status_code == 200
    high_body = high_res.json()
    assert high_body["diseases"]["stroke_risk"]["probability"] > low_body["diseases"]["stroke_risk"]["probability"]
    assert high_body["diseases"]["cardiac_risk"]["probability"] > low_body["diseases"]["cardiac_risk"]["probability"]
    assert high_body["diseases"]["hypertensive_screening"]["status"] == "HYPERTENSIVE_CRISIS"


def test_ai2_holistic_medical_history_and_medication_guardrails():
    # Identical mild vitals for two contrasting medical histories
    mild_vitals = {
        "heart_rate_bpm": 104,
        "spo2_pct": 94.5,
        "wearable_anomaly_score": 0.45,
    }

    r_young = client.post(
        "/api/ai/holistic-assessment",
        json={
            "medical_profile": {"age": 22, "sex": "male"},
            "live_vitals": mild_vitals,
        },
    )
    assert r_young.status_code == 200
    young = r_young.json()

    r_elder = client.post(
        "/api/ai/holistic-assessment",
        json={
            "medical_profile": {
                "age": 69,
                "sex": "male",
                "hypertension": True,
                "diabetes": True,
                "atrial_fibrillation": True,
                "prior_stroke_or_tia": True,
                "anticoagulants": True,
                "beta_blockers": True,
                "insulin_or_sulfonylurea": True,
                "drug_allergies": ["Penicillin", "Aspirin"],
            },
            "live_vitals": mild_vitals,
            "befast_flag_count_override": 1,
        },
    )
    assert r_elder.status_code == 200
    elder = r_elder.json()

    # Medical history + acute B.E.F.A.S.T. escalates to CRITICAL_IMMEDIATE_SOS
    assert elder["triage_level"] == "CRITICAL_IMMEDIATE_SOS"
    assert elder["suggest_sos"] is True
    assert elder["triage_class_index"] > young["triage_class_index"]

    # Verify medication-aware & allergy-aware clinical guardrails fired
    alert_titles = " ".join(a["title"] for a in elder["medication_and_history_alerts"])
    assert "Antikoagulan" in alert_titles
    assert "Hipoglikemia" in alert_titles
    assert "Beta-Blocker" in alert_titles
    assert "Alergi" in alert_titles
    assert "Penicillin" in elder["paramedic_handoff_text"]
    assert len(elder["explainable_factors"]) >= 1

    # Hard safety override: severe hypoxemia (<90%) ALWAYS forces CRITICAL_IMMEDIATE_SOS even in a healthy 22yo
    r_hypox = client.post(
        "/api/ai/holistic-assessment",
        json={
            "medical_profile": {"age": 22, "sex": "female"},
            "live_vitals": {"heart_rate_bpm": 115, "spo2_pct": 86.0, "wearable_anomaly_score": 0.8},
        },
    )
    assert r_hypox.status_code == 200
    assert r_hypox.json()["triage_level"] == "CRITICAL_IMMEDIATE_SOS"
    assert r_hypox.json()["suggest_sos"] is True


def test_befast_session_into_ai2_holistic_fusion():
    """Verify live fusion: Sequential B.E.F.A.S.T. session -> AI #2 Holistic Condition + Medical History."""
    start_res = client.post("/api/befast/session/start", json={"language": "id", "arm_duration_sec": 8})
    assert start_res.status_code == 200
    sid = start_res.json()["session_id"]

    blank = np.full((180, 240, 3), 130, dtype=np.uint8)
    ok, buf = cv2.imencode(".jpg", blank)
    assert ok
    frame_b64 = "data:image/jpeg;base64," + base64.b64encode(buf.tobytes()).decode("ascii")

    # Submit Step E with acute vision symptom -> triggers E flag
    r_e = client.post(
        f"/api/befast/session/{sid}/step/eyes",
        json={
            "frames": [{"target": "center", "image_base64": frame_b64}],
            "vision_symptom_reported": True,
        },
    )
    assert r_e.status_code == 200
    assert r_e.json()["step_result"]["flag"] is True

    # Submit Step S with clean pulsed audio
    good_wav = _synthesize_pulsed_speech_wav(duration_sec=3.5, syllable_hz=3.0)
    r_s = client.post(
        f"/api/befast/session/{sid}/step/speech",
        json={
            "wav_base64": good_wav,
            "transcript": "Hari ini langit biru dan angin bertiup pelan di taman",
        },
    )
    assert r_s.status_code == 200

    # Fuse the live B.E.F.A.S.T. session directly into AI #2 Holistic Assessment
    r_hol = client.post(
        "/api/ai/holistic-assessment",
        json={
            "befast_session_id": sid,
            "medical_profile": {
                "age": 68,
                "sex": "male",
                "hypertension": True,
                "diabetes": True,
                "prior_stroke_or_tia": True,
                "anticoagulants": True,
                "insulin_or_sulfonylurea": True,
                "drug_allergies": ["Penicillin"],
            },
            "live_vitals": {"heart_rate_bpm": 98, "spo2_pct": 96.0, "systolic_bp": 162, "diastolic_bp": 96},
        },
    )
    assert r_hol.status_code == 200
    hol = r_hol.json()
    assert hol["triage_level"] == "CRITICAL_IMMEDIATE_SOS"
    assert hol["suggest_sos"] is True
    alert_titles = " ".join(a["title"] for a in hol["medication_and_history_alerts"])
    assert "Antikoagulan" in alert_titles
    assert "Hipoglikemia" in alert_titles
    assert "Alergi" in alert_titles


def test_medifirst_pwa_frontend_routes():
    """Verify the single-origin Flutter Web app (/), HTML PWA fallback (/pwa), and manifest are served."""
    r_root = client.get("/")
    assert r_root.status_code == 200
    assert "Medifirst" in r_root.text

    r_pwa = client.get("/pwa")
    assert r_pwa.status_code == 200
    html = r_pwa.text
    assert "Medifirst" in html
    assert 'id="screen-s01"' in html
    assert 'id="screen-s16"' in html
    assert "/static/app.js" in html
    assert "/static/styles.css" in html

    r_manifest = client.get("/manifest.json")
    assert r_manifest.status_code == 200
    manifest = r_manifest.json()
    assert "Medifirst" in manifest["name"]
    assert manifest["display"] == "standalone"


def test_realtime_sos_cross_device_hub():
    """Verify cross-device SOS broadcast hub: trigger -> poll active -> responder acknowledge -> clear."""
    r_clear0 = client.post("/api/emergency/sos/clear")
    assert r_clear0.status_code == 200
    assert r_clear0.json()["active"] is False

    r_trig = client.post(
        "/api/emergency/sos",
        json={
            "trigger_source": "Laptop A Pasien SOS",
            "notes": "B.E.F.A.S.T. E Flagged",
            "patient_summary": {
                "full_name": "Budi Santoso",
                "age": 68,
                "blood_type": "O+",
                "anticoagulants": True,
                "drug_allergies": ["Penicillin"],
            },
        },
    )
    assert r_trig.status_code == 200
    ev = r_trig.json()
    assert ev["broadcast_seq"] >= 1
    assert ev["patient_summary"]["anticoagulants"] is True

    r_active = client.get("/api/emergency/sos/active")
    assert r_active.status_code == 200
    active_body = r_active.json()
    assert active_body["active"] is True
    assert active_body["acknowledged"] is False
    assert active_body["event"]["event_id"] == ev["event_id"]

    r_ack = client.post("/api/emergency/sos/acknowledge", json={"responder_name": "dr. Nadia Putri"})
    assert r_ack.status_code == 200
    ack_body = r_ack.json()
    assert ack_body["acknowledged"] is True
    assert ack_body["acknowledged_by"] == "dr. Nadia Putri"

    r_clear = client.post("/api/emergency/sos/clear")
    assert r_clear.status_code == 200
    assert r_clear.json()["active"] is False


def test_melanoma_abcde_cv_screening_api():
    """Verify OpenCV Melanoma ABCDE segmentation, benign vs suspicious contrast, and overlay output."""
    r_benign = client.post(
        "/api/melanoma/analyze",
        json={
            "demo_preset": "benign_symmetric",
            "estimated_diameter_mm": 3.5,
            "evolving_reported": False,
        },
    )
    assert r_benign.status_code == 200
    b = r_benign.json()
    assert b["lesion_detected"] is True
    assert b["triage_level"] == "LOW_ROUTINE_MONITORING"
    assert b["flagged_count"] == 0
    assert b["annotated_image_base64"].startswith("data:image/jpeg;base64,")
    assert "BUKAN diagnosis medis" in b["disclaimer"]

    r_susp = client.post(
        "/api/melanoma/analyze",
        json={
            "demo_preset": "suspicious_asymmetric",
            "estimated_diameter_mm": 8.5,
            "evolving_reported": True,
            "body_location": "Punggung Atas",
        },
    )
    assert r_susp.status_code == 200
    s = r_susp.json()
    assert s["lesion_detected"] is True
    assert s["triage_level"] == "HIGH_URGENT_DERMATOLOGIST"
    assert s["risk_score"] > b["risk_score"]
    assert "D" in s["flagged_letters"]
    assert "E" in s["flagged_letters"]
    assert any(code in s["flagged_letters"] for code in ("A", "B", "C"))
    assert len(s["criteria"]) == 5


def test_cancer_caution_screening_and_knowledge_quiz_api():
    """Verify C.A.U.T.I.O.N. catalog, symptom self-screening, and 7-question knowledge quiz."""
    r_cat = client.get("/api/cancer/caution-quiz/questions")
    assert r_cat.status_code == 200
    cat = r_cat.json()
    assert len(cat["screening_items"]) == 7
    assert len(cat["knowledge_questions"]) == 7

    # High-priority screening with persistent O (mole change) + U (unusual bleeding)
    r_scr = client.post(
        "/api/cancer/caution-quiz/evaluate",
        json={
            "mode": "screening",
            "responses": {"C": 0, "A": 0, "U": 2, "T": 0, "I": 0, "O": 2, "N": 1},
            "age": 55,
            "family_cancer_history": True,
        },
    )
    assert r_scr.status_code == 200
    scr = r_scr.json()
    assert scr["triage_level"] == "HIGH_PRIORITY_ONCOLOGY_SCREENING"
    assert scr["recommend_melanoma_scan"] is True
    assert "U" in scr["persistent_letters"]
    assert "O" in scr["persistent_letters"]

    # Perfect 7/7 knowledge quiz score
    r_know = client.post(
        "/api/cancer/caution-quiz/evaluate",
        json={
            "mode": "knowledge",
            "responses": {
                "q_c": 0,
                "q_a": 1,
                "q_u": 1,
                "q_t": 2,
                "q_i": 0,
                "q_o": 1,
                "q_n": 0,
            },
        },
    )
    assert r_know.status_code == 200
    know = r_know.json()
    assert know["correct_count"] == 7
    assert know["score_pct"] == 100
    assert len(know["breakdown"]) == 7


def test_dehydration_screening_api():
    r_cat = client.get("/api/dehydration/questions")
    assert r_cat.status_code == 200
    assert len(r_cat.json()["urine_color_scale"]) == 8

    # Well-hydrated baseline
    r_ok = client.post(
        "/api/dehydration/evaluate",
        json={"urine_color_level": 2, "symptoms": {}, "hours_since_last_drink": 1.0},
    )
    assert r_ok.status_code == 200
    assert r_ok.json()["severity_tier"] == "TERHIDRASI_BAIK"
    assert r_ok.json()["suggest_sos"] is False

    # Severe dehydration with confusion + dark urine + live smartwatch tachycardia -> SOS
    r_sev = client.post(
        "/api/dehydration/evaluate",
        json={
            "urine_color_level": 8,
            "symptoms": {"confusion_or_fainting": True, "low_urine_output": True, "fluid_loss_event": True},
            "hours_since_last_drink": 10.0,
            "live_heart_rate_bpm": 122.0,
            "baseline_resting_hr": 72.0,
            "age": 70,
        },
    )
    assert r_sev.status_code == 200
    sev = r_sev.json()
    assert sev["severity_tier"] == "DEHIDRASI_BERAT_DARURAT"
    assert sev["suggest_sos"] is True
    assert sev["smartwatch_hr_used"] is True


def test_sepsis_qsofa_screening_api():
    r_cat = client.get("/api/sepsis/questions")
    assert r_cat.status_code == 200
    assert len(r_cat.json()["qsofa_criteria"]) == 3

    # qSOFA 0 -> Low risk
    r_low = client.post("/api/sepsis/evaluate", json={"temperature_c": 36.8})
    assert r_low.status_code == 200
    assert r_low.json()["qsofa_score"] == 0
    assert r_low.json()["suggest_sos"] is False

    # qSOFA >= 2 + live smartwatch tachycardia/hypoxemia -> HIGH_SEPSIS_ALERT_SOS
    r_high = client.post(
        "/api/sepsis/evaluate",
        json={
            "altered_mental_status": True,
            "respiratory_rate_high": True,
            "systolic_bp_mmhg": 92.0,
            "temperature_c": 39.2,
            "live_heart_rate_bpm": 118.0,
            "live_spo2_pct": 89.0,
            "infection_sources": ["respiratory"],
            "age": 68,
            "immunocompromised_or_diabetes": True,
        },
    )
    assert r_high.status_code == 200
    high = r_high.json()
    assert high["qsofa_score"] == 3
    assert high["triage_level"] == "HIGH_SEPSIS_ALERT_SOS"
    assert high["suggest_sos"] is True


def test_medico_grounded_rag_and_guardrails():
    r_topics = client.get("/api/medico/topics")
    assert r_topics.status_code == 200
    assert len(r_topics.json()["topics"]) >= 12

    # Sprain / terkilir consultation query (non-emergency)
    r_sprain = client.post(
        "/api/medico/chat",
        json={"message": "kaki saya terkilir dan agak bengkak saat berjalan, harus bagaimana?"},
    )
    assert r_sprain.status_code == 200
    sp = r_sprain.json()
    assert sp["matched_topic"] == "sprain_rice"
    assert sp["emergency_mode"] is False
    assert "PMI" in sp["sources"]

    # Stroke emergency query + Anticoagulant Medical ID guardrail
    r_emerg = client.post(
        "/api/medico/chat",
        json={
            "message": "ayah saya tiba-tiba wajah mencong dan bicara pelo seperti stroke",
            "medical_profile": {"anticoagulants": True, "insulin_or_sulfonylurea": True},
        },
    )
    assert r_emerg.status_code == 200
    em = r_emerg.json()
    assert em["emergency_mode"] is True
    assert em["suggest_sos"] is True
    assert len(em["medical_guardrails"]) >= 2


def test_wearable_live_ble_stream_analysis():
    # Empty stream -> NO_DATA
    r_empty = client.post("/api/wearable/analyze-live", json={"readings": []})
    assert r_empty.status_code == 200
    assert r_empty.json()["status"] == "NO_DATA"

    # Normal resting BLE readings -> NORMAL
    r_ok = client.post(
        "/api/wearable/analyze-live",
        json={
            "baseline_resting_hr": 72.0,
            "readings": [
                {"timestamp": "19:00:01", "heart_rate_bpm": 74.0, "spo2_pct": 98.0},
                {"timestamp": "19:00:05", "heart_rate_bpm": 75.0, "spo2_pct": 98.0},
                {"timestamp": "19:00:10", "heart_rate_bpm": 73.0, "spo2_pct": 99.0},
            ],
        },
    )
    assert r_ok.status_code == 200
    assert r_ok.json()["status"] == "NORMAL"
    assert r_ok.json()["suggest_sos"] is False

    # Sustained resting tachycardia + low SpO2 -> CRITICAL_SOS
    r_crit = client.post(
        "/api/wearable/analyze-live",
        json={
            "baseline_resting_hr": 70.0,
            "readings": [
                {"timestamp": "19:01:00", "heart_rate_bpm": 136.0, "spo2_pct": 88.0, "activity_spm": 1.0},
                {"timestamp": "19:01:05", "heart_rate_bpm": 140.0, "spo2_pct": 87.0, "activity_spm": 1.0},
            ],
        },
    )
    assert r_crit.status_code == 200
    assert r_crit.json()["status"] == "CRITICAL_SOS"
    assert r_crit.json()["suggest_sos"] is True


def test_sos_1km_haversine_radius_and_chat():
    # Trigger SOS at ITB Bandung (-6.8915, 107.6107) from phone A
    r_trig = client.post(
        "/api/emergency/sos",
        json={
            "trigger_source": "Hold SOS Button",
            "lat": -6.8915,
            "lng": 107.6107,
            "sender_device_id": "phone-A",
        },
    )
    assert r_trig.status_code == 200

    # Phone A itself must NOT self-alert
    r_self = client.get(
        "/api/emergency/sos/active",
        params={"lat": -6.8915, "lng": 107.6107, "radius_m": 1000, "device_id": "phone-A"},
    )
    assert r_self.json()["is_self"] is True
    assert r_self.json()["should_alert"] is False

    # Phone B 350m away (~0.003 deg north) -> within 1 km -> MUST alert!
    r_near = client.get(
        "/api/emergency/sos/active",
        params={"lat": -6.8883, "lng": 107.6107, "radius_m": 1000, "device_id": "phone-B"},
    )
    near = r_near.json()
    assert near["within_radius"] is True
    assert near["should_alert"] is True
    assert 200 <= near["distance_m"] <= 500

    # Phone C 3.5 km away -> outside 1 km -> MUST NOT alert!
    r_far = client.get(
        "/api/emergency/sos/active",
        params={"lat": -6.8600, "lng": 107.6107, "radius_m": 1000, "device_id": "phone-C"},
    )
    far = r_far.json()
    assert far["within_radius"] is False
    assert far["should_alert"] is False
    assert far["distance_m"] > 3000

    # Cross-device emergency chat works
    r_chat = client.post(
        "/api/emergency/sos/chat",
        json={"sender": "Budi", "role": "patient", "message": "Saya di lantai 2 dekat lobi"},
    )
    assert r_chat.status_code == 200
    assert any("lantai 2" in m["message"] for m in r_chat.json()["messages"])

    client.post("/api/emergency/sos/clear")




