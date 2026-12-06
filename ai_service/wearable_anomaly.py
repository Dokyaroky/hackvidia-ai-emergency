"""Personalized Wearable Health Anomaly Detection Module.

Uses Scikit-learn IsolationForest + personalized physiological baseline +
context-aware false-alarm filtering (activity level & sensor signal quality).

All demo datasets generated here are SYNTHETIC for hackathon technical validation
and demonstration only — NOT clinical patient data.
"""

from __future__ import annotations

from dataclasses import dataclass, asdict
from typing import Any, Dict, List, Tuple
import numpy as np
import pandas as pd
from sklearn.ensemble import IsolationForest
from sklearn.metrics import confusion_matrix, f1_score, precision_score, recall_score

from ai_service.decision_engine import CLINICAL_DISCLAIMER


@dataclass
class WearablePoint:
    minute: int
    timestamp: str
    heart_rate_bpm: float
    spo2_pct: float
    activity_spm: float  # steps per minute (0 = rest, 20-60 = walk, >90 = run/exercise)
    signal_quality: float  # 0.0 to 1.0
    ground_truth_alert: int  # 1 = injected resting physiological anomaly, 0 = normal/exercise/artifact
    predicted_alert: int = 0
    status: str = "NORMAL"  # NORMAL | EXERCISE_NORMAL | POOR_SIGNAL | ANOMALY_ALERT
    anomaly_score: float = 0.0
    reason: str = ""


def _build_baseline_training_data(seed: int = 42, n_samples: int = 360) -> pd.DataFrame:
    """Generate personalized 6-hour normal baseline (rest, light walk, moderate exercise)."""
    rng = np.random.default_rng(seed)

    # 70% rest, 20% light walking, 10% moderate exercise
    n_rest = int(n_samples * 0.70)
    n_walk = int(n_samples * 0.20)
    n_run = n_samples - n_rest - n_walk

    hr_rest = rng.normal(72.0, 4.5, n_rest)
    spo2_rest = np.clip(rng.normal(98.0, 0.6, n_rest), 95.5, 100.0)
    act_rest = np.clip(rng.normal(2.0, 2.0, n_rest), 0.0, 12.0)

    hr_walk = rng.normal(98.0, 6.0, n_walk)
    spo2_walk = np.clip(rng.normal(97.8, 0.7, n_walk), 95.0, 100.0)
    act_walk = np.clip(rng.normal(55.0, 10.0, n_walk), 25.0, 80.0)

    hr_run = rng.normal(142.0, 8.0, n_run)
    spo2_run = np.clip(rng.normal(97.2, 0.8, n_run), 94.5, 100.0)
    act_run = np.clip(rng.normal(135.0, 14.0, n_run), 95.0, 175.0)

    df = pd.DataFrame(
        {
            "heart_rate_bpm": np.concatenate([hr_rest, hr_walk, hr_run]),
            "spo2_pct": np.concatenate([spo2_rest, spo2_walk, spo2_run]),
            "activity_spm": np.concatenate([act_rest, act_walk, act_run]),
        }
    )
    # Engineered feature: HR relative to expected HR given activity
    df["hr_above_expected"] = df["heart_rate_bpm"] - (72.0 + 0.52 * df["activity_spm"])
    return df


class PersonalizedWearableDetector:
    """Personalized baseline + IsolationForest + clinical safety context filter."""

    def __init__(self, seed: int = 42) -> None:
        self.baseline_df = _build_baseline_training_data(seed=seed)
        self.resting_df = self.baseline_df[self.baseline_df["activity_spm"] < 15.0]
        self.rest_hr_mean = float(self.resting_df["heart_rate_bpm"].mean())
        self.rest_hr_std = float(self.resting_df["heart_rate_bpm"].std())
        self.rest_spo2_mean = float(self.resting_df["spo2_pct"].mean())

        self.feature_cols = [
            "heart_rate_bpm",
            "spo2_pct",
            "activity_spm",
            "hr_above_expected",
        ]
        self.model = IsolationForest(
            n_estimators=150,
            contamination=0.02,
            random_state=seed,
        )
        self.model.fit(self.baseline_df[self.feature_cols])

    def analyze_series(self, points: List[WearablePoint]) -> Dict[str, Any]:
        """Score a sequence of wearable points with multi-signal context filtering."""
        rows = []
        for p in points:
            hr_above_exp = p.heart_rate_bpm - (self.rest_hr_mean + 0.52 * p.activity_spm)
            rows.append(
                {
                    "heart_rate_bpm": p.heart_rate_bpm,
                    "spo2_pct": p.spo2_pct,
                    "activity_spm": p.activity_spm,
                    "hr_above_expected": hr_above_exp,
                }
            )
        X = pd.DataFrame(rows)[self.feature_cols]
        raw_scores = -self.model.decision_function(X)  # higher = more anomalous
        iso_preds = self.model.predict(X)  # -1 = anomaly, 1 = normal

        consecutive_anomalies = 0
        alert_indices: List[int] = []

        for idx, p in enumerate(points):
            p.anomaly_score = round(float(raw_scores[idx]), 4)
            hr_above_exp = rows[idx]["hr_above_expected"]

            # 1. Sensor Signal Quality Gate (prevents motion artifact false alarms)
            if p.signal_quality < 0.65:
                p.status = "POOR_SIGNAL"
                p.predicted_alert = 0
                p.reason = "Kualitas sinyal sensor rendah (motion artifact) — tidak memicu alarm."
                consecutive_anomalies = 0
                continue

            # 2. Physiological Exertion Context Gate (prevents exercise false alarms)
            if p.activity_spm >= 85.0 and p.spo2_pct >= 94.0 and 105.0 <= p.heart_rate_bpm <= 175.0:
                p.status = "EXERCISE_NORMAL"
                p.predicted_alert = 0
                p.reason = "Detak jantung tinggi sesuai aktivitas fisik intens (respons fisiologis normal)."
                consecutive_anomalies = 0
                continue

            # 3. Personalized ML + Physiological Safety Rules
            is_ml_anomaly = int(iso_preds[idx] == -1)
            is_resting_hr_spike = p.activity_spm < 20.0 and (
                p.heart_rate_bpm >= self.rest_hr_mean + 35.0
                or p.heart_rate_bpm <= self.rest_hr_mean - 25.0
            )
            is_spo2_drop = p.spo2_pct < 92.0

            if (is_ml_anomaly and abs(hr_above_exp) > 25.0) or is_resting_hr_spike or is_spo2_drop:
                consecutive_anomalies += 1
                reasons = []
                if is_resting_hr_spike:
                    reasons.append(
                        f"HR {p.heart_rate_bpm:.0f} bpm menyimpang jauh dari baseline istirahat ({self.rest_hr_mean:.0f} bpm)"
                    )
                if is_spo2_drop:
                    reasons.append(f"SpO2 turun ke {p.spo2_pct:.1f}% (<92%)")
                if not reasons:
                    reasons.append("Pola multivariat tidak biasa menurut IsolationForest")

                p.status = "ANOMALY_ALERT"
                p.predicted_alert = 1
                p.reason = "; ".join(reasons)
                alert_indices.append(idx)
            else:
                p.status = "NORMAL"
                p.predicted_alert = 0
                p.reason = "Dalam pola baseline personal normal."
                consecutive_anomalies = 0

        # Compute evaluation metrics against synthetic ground truth
        y_true = [p.ground_truth_alert for p in points]
        y_pred = [p.predicted_alert for p in points]

        tn, fp, fn, tp = confusion_matrix(y_true, y_pred, labels=[0, 1]).ravel()
        sensitivity = float(recall_score(y_true, y_pred, zero_division=0))
        specificity = float(tn / (tn + fp)) if (tn + fp) > 0 else 1.0
        precision = float(precision_score(y_true, y_pred, zero_division=0))
        f1 = float(f1_score(y_true, y_pred, zero_division=0))
        fpr = float(fp / (fp + tn)) if (fp + tn) > 0 else 0.0
        fnr = float(fn / (fn + tp)) if (fn + tp) > 0 else 0.0

        # Escalation decision requires sustained anomaly (>= 3 consecutive readings)
        sustained = _max_consecutive(y_pred) >= 3
        if sustained:
            escalation = {
                "level": "CONFIRMATION_REQUIRED",
                "title": "Pola Fisiologis Tidak Biasa Terdeteksi (Konsisten)",
                "message": (
                    "AI mendeteksi penyimpangan konsisten terhadap baseline personal saat istirahat. "
                    "Sistem meminta konfirmasi pengguna sebelum mengeskalasi SOS."
                ),
                "suggest_sos": True,
            }
        elif len(alert_indices) > 0:
            escalation = {
                "level": "MONITOR_CLOSELY",
                "title": "Fluktuasi Singkat Terdeteksi",
                "message": "Terjadi anomali singkat (<3 pembacaan berturut-turut). Pemantauan dilanjutkan.",
                "suggest_sos": False,
            }
        else:
            escalation = {
                "level": "NORMAL",
                "title": "Pola Baseline Normal",
                "message": "Tidak ada anomali istirahat yang memerlukan eskalasi saat ini.",
                "suggest_sos": False,
            }

        return {
            "baseline_summary": {
                "resting_hr_mean_bpm": round(self.rest_hr_mean, 1),
                "resting_hr_std_bpm": round(self.rest_hr_std, 1),
                "resting_spo2_mean_pct": round(self.rest_spo2_mean, 1),
                "model": "Scikit-learn IsolationForest + Context-Aware Safety Filter",
                "data_note": "Data sintetis untuk demonstrasi teknis & pengujian prototipe (bukan data klinis pasien).",
            },
            "escalation": escalation,
            "metrics": {
                "sensitivity_recall": round(sensitivity, 4),
                "specificity": round(specificity, 4),
                "precision": round(precision, 4),
                "f1_score": round(f1, 4),
                "false_positive_rate": round(fpr, 4),
                "false_negative_rate": round(fnr, 4),
                "confusion_matrix": {"tp": int(tp), "fp": int(fp), "tn": int(tn), "fn": int(fn)},
            },
            "points": [asdict(p) for p in points],
            "disclaimer": CLINICAL_DISCLAIMER,
        }


def _max_consecutive(binary_list: List[int]) -> int:
    best = cur = 0
    for v in binary_list:
        if v == 1:
            cur += 1
            best = max(best, cur)
        else:
            cur = 0
    return best


def generate_scenario(scenario_name: str, seed: int = 101) -> Tuple[str, str, List[WearablePoint]]:
    """Generate a 60-minute synthetic wearable monitoring scenario."""
    rng = np.random.default_rng(seed)
    points: List[WearablePoint] = []

    for m in range(60):
        hr = float(rng.normal(72.0, 3.0))
        spo2 = float(np.clip(rng.normal(98.1, 0.4), 96.0, 100.0))
        act = float(np.clip(rng.normal(2.5, 1.5), 0.0, 10.0))
        qual = float(np.clip(rng.normal(0.94, 0.03), 0.80, 1.0))
        gt = 0
        ts = f"08:{m:02d}"
        points.append(WearablePoint(m, ts, round(hr, 1), round(spo2, 1), round(act, 1), round(qual, 2), gt))

    if scenario_name == "resting_tachycardia":
        title = "Skenario: Lonjakan HR Saat Istirahat (Resting Tachycardia)"
        desc = "Pengguna sedang istirahat, lalu mengalami lonjakan detak jantung mendadak >125 bpm selama 10 menit."
        for m in range(38, 48):
            points[m].heart_rate_bpm = round(float(rng.normal(132.0, 5.0)), 1)
            points[m].spo2_pct = round(float(np.clip(rng.normal(95.5, 0.6), 94.0, 97.5)), 1)
            points[m].activity_spm = round(float(np.clip(rng.normal(1.5, 1.0), 0.0, 5.0)), 1)
            points[m].ground_truth_alert = 1

    elif scenario_name == "hypoxemia_drop":
        title = "Skenario: Penurunan Saturasi Oksigen (SpO2 Drop)"
        desc = "Saturasi oksigen (SpO2) turun di bawah 90% saat istirahat disertai peningkatan detak jantung."
        for m in range(35, 45):
            points[m].spo2_pct = round(float(np.clip(rng.normal(88.5, 1.0), 85.0, 90.8)), 1)
            points[m].heart_rate_bpm = round(float(rng.normal(108.0, 4.0)), 1)
            points[m].activity_spm = round(float(np.clip(rng.normal(1.0, 0.8), 0.0, 4.0)), 1)
            points[m].ground_truth_alert = 1

    elif scenario_name == "exercise_false_alarm_test":
        title = "Skenario: Uji Anti-False-Alarm (Berlari / Olahraga)"
        desc = "Pengguna berlari (HR 148 bpm, 140 langkah/menit). AI harus mengenali konteks aktivitas agar TIDAK mengirim SOS palsu."
        for m in range(20, 40):
            points[m].heart_rate_bpm = round(float(rng.normal(148.0, 6.0)), 1)
            points[m].spo2_pct = round(float(np.clip(rng.normal(97.0, 0.5), 95.5, 99.0)), 1)
            points[m].activity_spm = round(float(np.clip(rng.normal(140.0, 10.0), 115.0, 165.0)), 1)
            points[m].ground_truth_alert = 0

    elif scenario_name == "sensor_artifact_test":
        title = "Skenario: Uji Gangguan Sensor (Motion Artifact)"
        desc = "Smartwatch longgar menghasilkan pembacaan liar dengan kualitas sinyal rendah (<0.65). AI menyaring noise agar tidak terjadi alarm palsu."
        for m in range(25, 33):
            points[m].heart_rate_bpm = round(float(rng.uniform(42.0, 165.0)), 1)
            points[m].spo2_pct = round(float(rng.uniform(82.0, 99.0)), 1)
            points[m].signal_quality = round(float(rng.uniform(0.20, 0.55)), 2)
            points[m].ground_truth_alert = 0

    else:
        title = "Skenario: Baseline Harian Normal"
        desc = "Aktivitas normal: istirahat dan jalan santai tanpa indikasi anomali medis."
        for m in range(15, 30):
            points[m].heart_rate_bpm = round(float(rng.normal(96.0, 4.0)), 1)
            points[m].activity_spm = round(float(rng.normal(52.0, 6.0)), 1)

    return title, desc, points


# Singleton detector instance
_DETECTOR = PersonalizedWearableDetector(seed=42)


def run_wearable_scenario(scenario_name: str) -> Dict[str, Any]:
    title, desc, pts = generate_scenario(scenario_name)
    result = _DETECTOR.analyze_series(pts)
    result["scenario"] = {"id": scenario_name, "title": title, "description": desc}
    return result


def analyze_live_wearable_stream(
    readings: List[Dict[str, Any]],
    baseline_resting_hr: float = 72.0,
    beta_blockers: bool = False,
) -> Dict[str, Any]:
    """Run IsolationForest + context-aware clinical safety gates on REAL BLE smartwatch telemetry."""
    if not readings:
        return {
            "connected_readings_count": 0,
            "status": "NO_DATA",
            "title": "Belum Ada Data Smartwatch",
            "message": "Hubungkan smartwatch Bluetooth (BLE) untuk mulai menganalisis detak jantung secara real-time.",
            "suggest_sos": False,
            "latest_hr_bpm": None,
            "latest_spo2_pct": None,
            "anomaly_score": 0.0,
            "points": [],
            "disclaimer": CLINICAL_DISCLAIMER,
        }

    expected_rest_hr = float(baseline_resting_hr or (60.0 if beta_blockers else 72.0))
    rows = []
    scored_points: List[Dict[str, Any]] = []
    pred_flags: List[int] = []

    for idx, r in enumerate(readings):
        hr = float(r.get("heart_rate_bpm", expected_rest_hr))
        spo2_raw = r.get("spo2_pct")
        spo2 = float(spo2_raw) if (spo2_raw is not None and float(spo2_raw) > 0) else 98.0
        act = float(r.get("activity_spm", 2.0))
        qual = float(r.get("signal_quality", 0.95))
        hr_above_exp = hr - (expected_rest_hr + 0.52 * act)
        rows.append(
            {
                "heart_rate_bpm": hr,
                "spo2_pct": spo2,
                "activity_spm": act,
                "hr_above_expected": hr_above_exp,
            }
        )

    X = pd.DataFrame(rows)[_DETECTOR.feature_cols]
    raw_scores = -_DETECTOR.model.decision_function(X)
    iso_preds = _DETECTOR.model.predict(X)

    for idx, r in enumerate(readings):
        hr = rows[idx]["heart_rate_bpm"]
        spo2_raw = r.get("spo2_pct")
        has_spo2 = spo2_raw is not None and float(spo2_raw) > 0
        spo2 = float(spo2_raw) if has_spo2 else None
        act = rows[idx]["activity_spm"]
        qual = float(r.get("signal_quality", 0.95))
        hr_above_exp = rows[idx]["hr_above_expected"]
        score = round(float(raw_scores[idx]), 4)

        if qual < 0.65:
            status, alert, reason = "POOR_SIGNAL", 0, "Kualitas sinyal sensor BLE rendah — diabaikan."
        elif act >= 85.0 and (spo2 is None or spo2 >= 94.0) and 105.0 <= hr <= 180.0:
            status, alert, reason = "EXERCISE_NORMAL", 0, "Detak jantung meningkat normal sesuai aktivitas fisik."
        else:
            is_ml_anom = int(iso_preds[idx] == -1)
            is_hr_crit = act < 20.0 and (hr >= expected_rest_hr + 38.0 or hr <= max(38.0, expected_rest_hr - 28.0))
            is_spo2_crit = spo2 is not None and spo2 < 92.0
            if (is_ml_anom and abs(hr_above_exp) > 25.0) or is_hr_crit or is_spo2_crit:
                reasons = []
                if is_hr_crit:
                    reasons.append(f"HR {hr:.0f} bpm menyimpang jauh dari baseline ({expected_rest_hr:.0f} bpm)")
                if is_spo2_crit and spo2 is not None:
                    reasons.append(f"SpO₂ turun ke {spo2:.0f}% (<92%)")
                if not reasons:
                    reasons.append("Pola multivariat anomali (IsolationForest)")
                status, alert, reason = "ANOMALY_ALERT", 1, "; ".join(reasons)
            else:
                status, alert, reason = "NORMAL", 0, "Dalam rentang baseline personal normal."

        pred_flags.append(alert)
        scored_points.append(
            {
                "index": idx,
                "timestamp": str(r.get("timestamp", "")),
                "heart_rate_bpm": round(hr, 1),
                "spo2_pct": round(spo2, 1) if spo2 is not None else None,
                "activity_spm": round(act, 1),
                "signal_quality": round(qual, 2),
                "predicted_alert": alert,
                "status": status,
                "anomaly_score": score,
                "reason": reason,
            }
        )

    sustained_crit = _max_consecutive(pred_flags) >= 2
    latest = scored_points[-1]
    if sustained_crit:
        overall_status = "CRITICAL_SOS"
        title = "ANOMALI VITAL KONSISTEN TERDETEKSI!"
        message = (
            f"Smartwatch mencatat anomali berturut-turut ({latest['reason']}). "
            "Konfirmasi kondisi Anda atau biarkan SOS otomatis aktif."
        )
        suggest_sos = True
    elif any(pred_flags):
        overall_status = "WARNING"
        title = "Fluktuasi Singkat Terdeteksi"
        message = f"Pembacaan terbaru perlu dipantau ({latest['reason']}). Belum memicu SOS otomatis."
        suggest_sos = False
    else:
        overall_status = "NORMAL"
        title = "Normal — Terpantau Real-Time"
        message = (
            f"Detak jantung {latest['heart_rate_bpm']:.0f} bpm sesuai baseline istirahat personal "
            f"({expected_rest_hr:.0f} bpm)."
        )
        suggest_sos = False

    return {
        "connected_readings_count": len(scored_points),
        "status": overall_status,
        "title": title,
        "message": message,
        "suggest_sos": suggest_sos,
        "latest_hr_bpm": latest["heart_rate_bpm"],
        "latest_spo2_pct": latest["spo2_pct"],
        "anomaly_score": latest["anomaly_score"],
        "baseline_resting_hr_bpm": round(expected_rest_hr, 1),
        "points": scored_points[-60:],
        "disclaimer": CLINICAL_DISCLAIMER,
    }
