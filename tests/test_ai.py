"""Automated unit & API tests for Hackvidia 11.0 AI modules."""

from __future__ import annotations

import base64
import cv2
import numpy as np
from fastapi.testclient import TestClient

from ai_service.befast import (
    IDX_LEFT_ELBOW,
    IDX_LEFT_EYE_BOTTOM,
    IDX_LEFT_EYE_OUTER,
    IDX_LEFT_EYE_TOP,
    IDX_LEFT_SHOULDER,
    IDX_LEFT_WRIST,
    IDX_MOUTH_LEFT,
    IDX_MOUTH_RIGHT,
    IDX_RIGHT_ELBOW,
    IDX_RIGHT_EYE_BOTTOM,
    IDX_RIGHT_EYE_OUTER,
    IDX_RIGHT_EYE_TOP,
    IDX_RIGHT_SHOULDER,
    IDX_RIGHT_WRIST,
    compute_arm_asymmetry_from_landmarks,
    compute_face_asymmetry_from_landmarks,
)
from ai_service.decision_engine import evaluate_befast_decision
from ai_service.wearable_anomaly import run_wearable_scenario
from main import app


client = TestClient(app)


def test_face_symmetry_normal_and_asymmetric():
    # Symmetric face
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

    # Drooped right mouth corner
    asym = dict(sym)
    asym[IDX_MOUTH_RIGHT] = (0.58, 0.69)
    res_asym = compute_face_asymmetry_from_landmarks(asym)
    assert res_asym["detected"] is True
    assert res_asym["flag"] is True


def test_arm_asymmetry_balanced_and_drift():
    # Both arms raised evenly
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

    # Right arm drops significantly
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
    # Resting tachycardia should trigger confirmation with high recall
    tach = run_wearable_scenario("resting_tachycardia")
    assert tach["escalation"]["suggest_sos"] is True
    assert tach["metrics"]["sensitivity_recall"] >= 0.8

    # Exercise should NOT trigger false SOS
    ex = run_wearable_scenario("exercise_false_alarm_test")
    assert ex["escalation"]["suggest_sos"] is False
    assert ex["metrics"]["false_positive_rate"] == 0.0

    # Motion artifact should NOT trigger false SOS
    art = run_wearable_scenario("sensor_artifact_test")
    assert art["escalation"]["suggest_sos"] is False
    assert art["metrics"]["false_positive_rate"] == 0.0


def test_api_endpoints():
    r = client.get("/api/health")
    assert r.status_code == 200
    assert r.json()["status"] == "ok"

    # Wearable API
    r2 = client.get("/api/wearable/scenario/hypoxemia_drop")
    assert r2.status_code == 200
    assert r2.json()["escalation"]["suggest_sos"] is True

    # SOS API
    r3 = client.post("/api/emergency/sos", json={"trigger_source": "Pytest Verification"})
    assert r3.status_code == 200
    assert r3.json()["status"] == "ACTIVE_DISPATCH"
    assert len(r3.json()["nearby_responders"]) >= 1

    # B.E.F.A.S.T. API with a blank synthetic image (verifies MediaPipe model download & pipeline end-to-end)
    blank = np.full((240, 320, 3), 128, dtype=np.uint8)
    ok, buf = cv2.imencode(".jpg", blank)
    assert ok
    b64 = base64.b64encode(buf.tobytes()).decode("ascii")
    r4 = client.post("/api/befast/analyze-frame", json={"image_base64": b64, "mode": "both"})
    assert r4.status_code == 200
    body = r4.json()
    assert body["face_analysis"]["detected"] is False
    assert body["arm_analysis"]["detected"] is False
    assert body["annotated_image"].startswith("data:image/jpeg;base64,")
