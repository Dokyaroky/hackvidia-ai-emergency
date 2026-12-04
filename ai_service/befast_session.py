"""Sequential B.E.F.A.S.T. Screening Session State Machine & Temporal Scoring Engine.

Implements multi-frame / temporal clinical scoring for every active B.E.F.A.S.T. letter:
- B (Balance): 5s postural lateral sway & persistent trunk tilt (MediaPipe Pose)
- E (Eyes): 6s Left->Center->Right conjugate iris gaze tracking & ptosis (MediaPipe Face+Iris)
- F (Face): Neutral baseline -> Forced Smile dynamic asymmetry (Landmarks + 52 Blendshapes)
- A (Arms): 5-10s temporal pronator drift linear-regression slope & height diff (MediaPipe Pose)
- S (Speech): WAV PCM acoustic fluency DSP + phrase repetition accuracy
- T (Time): Final aggregated report, 4.5-hour thrombolysis golden window, and clinical handoff
"""

from __future__ import annotations

from dataclasses import dataclass, field
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Tuple
import uuid

import numpy as np

from ai_service.befast import decode_base64_bgr, get_befast_analyzer
from ai_service.decision_engine import evaluate_full_befast_report
from ai_service.speech_analyzer import evaluate_speech_test, get_reference_phrase


# ---------------------------------------------------------------------------
# Pure Temporal Scoring Algorithms (unit-testable without webcam)
# ---------------------------------------------------------------------------


def score_balance_sequence(
    samples: List[Dict[str, Any]],
    dizziness_reported: Optional[bool] = None,
) -> Dict[str, Any]:
    """Score 5s postural balance sequence from Pose landmark samples."""
    valid = [s for s in samples if s.get("detected")]
    reasons: List[str] = []
    flag = False

    if dizziness_reported is True:
        flag = True
        reasons.append("Pengguna/pendamping melaporkan pusing mendadak atau kehilangan keseimbangan.")

    if not valid:
        if flag:
            return {
                "step": "B",
                "completed": True,
                "flag": True,
                "status": "PERLU_PEMERIKSAAN",
                "summary": " ".join(reasons),
                "reasons": reasons,
                "metrics": {"valid_frames": 0},
                "dizziness_reported": dizziness_reported,
            }
        return {
            "step": "B",
            "completed": True,
            "flag": False,
            "status": "POSE_TIDAK_TERDETEKSI",
            "summary": "Bahu/tubuh tidak terdeteksi kamera; penilaian hanya berdasarkan laporan gejala.",
            "reasons": [],
            "metrics": {"valid_frames": 0},
            "dizziness_reported": dizziness_reported,
        }

    xs = np.array([float(s["shoulder_mid_x"]) for s in valid], dtype=np.float64)
    widths = np.array([float(s["shoulder_width"]) for s in valid], dtype=np.float64)
    tilts = np.array([float(s["trunk_tilt_deg"]) for s in valid], dtype=np.float64)
    head_offs = np.array([abs(float(s["head_offset_norm"])) for s in valid], dtype=np.float64)

    mean_width = max(float(np.mean(widths)), 0.05)
    norm_xs = xs / mean_width
    sway_std = float(np.std(norm_xs)) if len(norm_xs) > 1 else 0.0
    sway_p2p = float(np.max(norm_xs) - np.min(norm_xs)) if len(norm_xs) > 1 else 0.0
    mean_tilt = float(np.mean(tilts))
    max_abs_tilt = float(np.max(np.abs(tilts)))
    head_offset_mean = float(np.mean(head_offs))

    if abs(mean_tilt) >= 12.0:
        flag = True
        reasons.append(f"Terdeteksi kemiringan bahu/tubuh persisten ({mean_tilt:+.1f}°, batas ±12°).")
    if sway_std >= 0.08 or sway_p2p >= 0.24:
        flag = True
        reasons.append(f"Terdeteksi goyangan lateral tubuh berlebih (sway std {sway_std:.3f}, p2p {sway_p2p:.3f}).")
    if head_offset_mean >= 0.30:
        flag = True
        reasons.append(f"Posisi kepala condong ke satu sisi terhadap bahu (offset {head_offset_mean:.2f}).")

    status = "PERLU_PEMERIKSAAN" if flag else "STABIL_VISUAL"
    summary = (
        " ".join(reasons)
        if flag
        else f"Postur tubuh tampak stabil selama pemeriksaan (kemiringan rata-rata {mean_tilt:+.1f}°, sway {sway_std:.3f})."
    )

    return {
        "step": "B",
        "completed": True,
        "flag": flag,
        "status": status,
        "summary": summary,
        "reasons": reasons,
        "dizziness_reported": dizziness_reported,
        "metrics": {
            "valid_frames": len(valid),
            "mean_trunk_tilt_deg": round(mean_tilt, 1),
            "max_abs_tilt_deg": round(max_abs_tilt, 1),
            "lateral_sway_std": round(sway_std, 4),
            "sway_peak_to_peak": round(sway_p2p, 4),
            "head_offset_mean": round(head_offset_mean, 4),
        },
    }


def score_eyes_sequence(
    tagged_samples: List[Tuple[str, Dict[str, Any]]],
    vision_symptom_reported: Optional[bool] = None,
) -> Dict[str, Any]:
    """Score Left->Center->Right gaze pursuit and eyelid ptosis sequence."""
    valid = [(pos, s) for pos, s in tagged_samples if s.get("detected") and not s.get("is_blinking", False)]
    reasons: List[str] = []
    flag = False

    if vision_symptom_reported is True:
        flag = True
        reasons.append("Dilaporkan penglihatan kabur mendadak, berbayang (diplopia), atau hilang sebagian.")

    if not valid:
        status = "PERLU_PEMERIKSAAN" if flag else "MATA_TIDAK_TERDETEKSI"
        summary = " ".join(reasons) if flag else "Iris/mata tidak terdeteksi jelas; penilaian berdasarkan laporan gejala."
        return {
            "step": "E",
            "completed": True,
            "flag": flag,
            "status": status,
            "summary": summary,
            "reasons": reasons,
            "vision_symptom_reported": vision_symptom_reported,
            "metrics": {"valid_frames": 0},
        }

    center_samples = [s for pos, s in valid if pos == "center"] or [s for _, s in valid]
    left_samples = [s for pos, s in valid if pos == "left"]
    right_samples = [s for pos, s in valid if pos == "right"]

    ptosis_asym = float(np.median([float(s["ptosis_asymmetry"]) for s in center_samples]))
    conjugacy_err = float(np.median([float(s["gaze_conjugacy_error"]) for _, s in valid]))
    mean_roll = float(np.mean([abs(float(s.get("head_roll_deg", 0.0))) for _, s in valid]))

    left_gaze = float(np.median([float(s["gaze_mean_ratio"]) for s in left_samples])) if left_samples else None
    right_gaze = float(np.median([float(s["gaze_mean_ratio"]) for s in right_samples])) if right_samples else None
    pursuit_range = abs(right_gaze - left_gaze) if (left_gaze is not None and right_gaze is not None) else None

    if ptosis_asym >= 0.055 and mean_roll <= 20.0:
        flag = True
        reasons.append(f"Terdeteksi asimetri bukaan kelopak mata / indikasi ptosis ({ptosis_asym:.3f}, batas 0.055).")
    if conjugacy_err >= 0.18:
        flag = True
        reasons.append(
            f"Terdeteksi gerakan kedua bola mata tidak selaras / disconjugate gaze (selisih {conjugacy_err:.3f})."
        )
    if pursuit_range is not None and pursuit_range < 0.045:
        flag = True
        reasons.append(
            f"Pergeseran lirikan mata kiri-ke-kanan sangat minimal ({pursuit_range:.3f}) — indikasi keterbatasan gerak mata."
        )

    status = "PERLU_PEMERIKSAAN" if flag else "NORMAL_VISUAL"
    summary = (
        " ".join(reasons)
        if flag
        else (
            f"Gerakan mata tampak selaras (ptosis {ptosis_asym:.3f}, selisih konjugasi {conjugacy_err:.3f}"
            + (f", rentang lirikan {pursuit_range:.2f}" if pursuit_range is not None else "")
            + ")."
        )
    )

    return {
        "step": "E",
        "completed": True,
        "flag": flag,
        "status": status,
        "summary": summary,
        "reasons": reasons,
        "vision_symptom_reported": vision_symptom_reported,
        "metrics": {
            "valid_frames": len(valid),
            "ptosis_asymmetry": round(ptosis_asym, 4),
            "gaze_conjugacy_error": round(conjugacy_err, 4),
            "left_gaze_ratio": round(left_gaze, 4) if left_gaze is not None else None,
            "right_gaze_ratio": round(right_gaze, 4) if right_gaze is not None else None,
            "gaze_pursuit_range": round(pursuit_range, 4) if pursuit_range is not None else None,
        },
    }


def score_face_sequence(
    neutral_samples: List[Dict[str, Any]],
    smile_samples: List[Dict[str, Any]],
) -> Dict[str, Any]:
    """Score Neutral-to-Smile dynamic facial symmetry using landmarks + neural blendshapes."""
    valid_neutral = [
        s for s in neutral_samples
        if s.get("detected") and abs(float(s["metrics"]["head_roll_deg"])) <= 20.0
    ]
    valid_smile = [
        s for s in smile_samples
        if s.get("detected") and abs(float(s["metrics"]["head_roll_deg"])) <= 20.0
    ]

    if not valid_smile:
        return {
            "step": "F",
            "completed": True,
            "flag": False,
            "status": "WAJAH_TIDAK_TERDETEKSI",
            "summary": "Wajah tidak terdeteksi jelas saat fase senyum (pastikan wajah lurus dan cukup cahaya).",
            "reasons": [],
            "metrics": {"neutral_frames": len(valid_neutral), "smile_frames": 0},
        }

    # Pick peak smile frames (top 50% by combined smile blendshape score, or all if blendshapes zero)
    sorted_smile = sorted(
        valid_smile,
        key=lambda s: float(s["metrics"].get("smile_left_bs", 0.0)) + float(s["metrics"].get("smile_right_bs", 0.0)),
        reverse=True,
    )
    peak_n = max(1, (len(sorted_smile) + 1) // 2)
    peak_smile = sorted_smile[:peak_n]

    smile_y_signed = float(np.median([float(s["metrics"]["mouth_y_signed"]) for s in peak_smile]))
    raw_mouth_droop = float(np.median([float(s["metrics"]["mouth_corner_asymmetry"]) for s in peak_smile]))
    smile_bs_l = float(np.median([float(s["metrics"].get("smile_left_bs", 0.0)) for s in peak_smile]))
    smile_bs_r = float(np.median([float(s["metrics"].get("smile_right_bs", 0.0)) for s in peak_smile]))
    smile_left_h = float(np.median([float(s["metrics"].get("left_mouth_height", 0.0)) for s in peak_smile]))
    smile_right_h = float(np.median([float(s["metrics"].get("right_mouth_height", 0.0)) for s in peak_smile]))

    if valid_neutral:
        neut_y_signed = float(np.median([float(s["metrics"]["mouth_y_signed"]) for s in valid_neutral]))
        neut_bs_l = float(np.median([float(s["metrics"].get("smile_left_bs", 0.0)) for s in valid_neutral]))
        neut_bs_r = float(np.median([float(s["metrics"].get("smile_right_bs", 0.0)) for s in valid_neutral]))
        neut_left_h = float(np.median([float(s["metrics"].get("left_mouth_height", 0.0)) for s in valid_neutral]))
        neut_right_h = float(np.median([float(s["metrics"].get("right_mouth_height", 0.0)) for s in valid_neutral]))

        baseline_adjusted_droop = abs(smile_y_signed - neut_y_signed)
        delta_bs_l = max(0.0, smile_bs_l - neut_bs_l)
        delta_bs_r = max(0.0, smile_bs_r - neut_bs_r)
        blendshape_smile_asym = abs(delta_bs_l - delta_bs_r)
        lift_l = smile_left_h - neut_left_h
        lift_r = smile_right_h - neut_right_h
        dynamic_lift_asym = abs(lift_l - lift_r)
    else:
        baseline_adjusted_droop = raw_mouth_droop
        blendshape_smile_asym = abs(smile_bs_l - smile_bs_r)
        dynamic_lift_asym = 0.0

    reasons: List[str] = []
    flag = False

    if blendshape_smile_asym >= 0.22:
        flag = True
        weaker = "kiri" if smile_bs_l < smile_bs_r else "kanan"
        reasons.append(
            f"Asimetri aktivasi senyum signifikan (sisi {weaker} lebih lemah, selisih blendshape {blendshape_smile_asym:.2f})."
        )
    if baseline_adjusted_droop >= 0.06:
        flag = True
        reasons.append(
            f"Sudut mulut turun tidak simetris saat tersenyum dibanding posisi netral ({baseline_adjusted_droop:.3f}, batas 0.060)."
        )
    elif raw_mouth_droop >= 0.085 and not valid_neutral:
        flag = True
        reasons.append(f"Terdeteksi asimetri sudut mulut menonjol ({raw_mouth_droop:.3f}).")
    if valid_neutral and dynamic_lift_asym >= 0.075:
        flag = True
        reasons.append(f"Selisih kenaikan sudut mulut kiri vs kanan saat tersenyum tinggi ({dynamic_lift_asym:.3f}).")

    status = "PERLU_PEMERIKSAAN" if flag else "SIMETRIS_VISUAL"
    summary = (
        " ".join(reasons)
        if flag
        else (
            f"Simetri senyum tampak seimbang (selisih sudut mulut terkoreksi {baseline_adjusted_droop:.3f}, "
            f"selisih blendshape senyum {blendshape_smile_asym:.2f})."
        )
    )

    return {
        "step": "F",
        "completed": True,
        "flag": flag,
        "status": status,
        "summary": summary,
        "reasons": reasons,
        "metrics": {
            "neutral_frames": len(valid_neutral),
            "smile_frames": len(valid_smile),
            "raw_mouth_droop": round(raw_mouth_droop, 4),
            "baseline_adjusted_droop": round(baseline_adjusted_droop, 4),
            "blendshape_smile_asymmetry": round(blendshape_smile_asym, 4),
            "smile_left_bs": round(smile_bs_l, 4),
            "smile_right_bs": round(smile_bs_r, 4),
            "dynamic_lift_asymmetry": round(dynamic_lift_asym, 4),
        },
    }


def score_arms_sequence(
    timed_samples: List[Tuple[float, Dict[str, Any]]],
) -> Dict[str, Any]:
    """Score temporal pronator arm drift test via median asymmetry + linear regression slope."""
    valid = [
        (float(t), s)
        for t, s in timed_samples
        if s.get("detected") and s.get("metrics") and s.get("arms_raised", True)
    ]

    if not valid:
        return {
            "step": "A",
            "completed": True,
            "flag": False,
            "status": "LENGAN_TIDAK_TERANGKAT",
            "summary": "Kedua lengan tidak terdeteksi terangkat penuh di depan kamera.",
            "reasons": [],
            "timeseries": [],
            "metrics": {"valid_frames": 0},
        }

    valid.sort(key=lambda pair: pair[0])
    t0 = valid[0][0]
    ts = np.array([t - t0 for t, _ in valid], dtype=np.float64)
    left_vals = np.array([float(s["metrics"]["left_wrist_rel"]) for _, s in valid], dtype=np.float64)
    right_vals = np.array([float(s["metrics"]["right_wrist_rel"]) for _, s in valid], dtype=np.float64)
    diffs = np.abs(left_vals - right_vals)

    median_diff = float(np.median(diffs))
    max_diff = float(np.max(diffs))
    duration = float(ts[-1] - ts[0]) if len(ts) >= 2 else 0.0

    # Linear regression slope (height change per second; negative slope => arm sinking downward)
    if len(ts) >= 3 and duration >= 1.0:
        slope_l = float(np.polyfit(ts, left_vals, 1)[0])
        slope_r = float(np.polyfit(ts, right_vals, 1)[0])
        left_drift_drop = max(0.0, -(slope_l * duration))
        right_drift_drop = max(0.0, -(slope_r * duration))
    else:
        slope_l = 0.0
        slope_r = 0.0
        left_drift_drop = 0.0
        right_drift_drop = 0.0

    drift_asymmetry = abs(left_drift_drop - right_drift_drop)

    reasons: List[str] = []
    flag = False

    if median_diff >= 0.20:
        flag = True
        lower_side = "kiri" if float(np.median(left_vals)) < float(np.median(right_vals)) else "kanan"
        reasons.append(
            f"Perbedaan ketinggian lengan konsisten (lengan {lower_side} lebih rendah, selisih median {median_diff:.2f})."
        )
    if drift_asymmetry >= 0.15 and max(left_drift_drop, right_drift_drop) >= 0.16:
        flag = True
        drifting_side = "kiri" if left_drift_drop > right_drift_drop else "kanan"
        reasons.append(
            f"Terdeteksi penurunan progresif (pronator drift) pada lengan {drifting_side} sebesar {max(left_drift_drop, right_drift_drop):.2f} selama {duration:.1f} detik."
        )

    status = "PERLU_PEMERIKSAAN" if flag else "SEIMBANG_VISUAL"
    summary = (
        " ".join(reasons)
        if flag
        else (
            f"Kedua lengan bertahan sejajar selama {duration:.1f} dtk "
            f"(selisih median {median_diff:.2f}, drift kiri {left_drift_drop:.2f} / kanan {right_drift_drop:.2f})."
        )
    )

    timeseries = [
        {
            "t": round(float(ts[i]), 2),
            "left": round(float(left_vals[i]), 3),
            "right": round(float(right_vals[i]), 3),
            "diff": round(float(diffs[i]), 3),
        }
        for i in range(len(ts))
    ]

    return {
        "step": "A",
        "completed": True,
        "flag": flag,
        "status": status,
        "summary": summary,
        "reasons": reasons,
        "timeseries": timeseries,
        "metrics": {
            "valid_frames": len(valid),
            "hold_duration_sec": round(duration, 2),
            "median_height_diff": round(median_diff, 4),
            "max_height_diff": round(max_diff, 4),
            "left_drift_drop": round(left_drift_drop, 4),
            "right_drift_drop": round(right_drift_drop, 4),
            "drift_asymmetry": round(drift_asymmetry, 4),
            "left_slope_per_sec": round(slope_l, 4),
            "right_slope_per_sec": round(slope_r, 4),
        },
    }


# ---------------------------------------------------------------------------
# Stateful Session Manager (B -> E -> F -> A -> S -> T)
# ---------------------------------------------------------------------------


@dataclass
class BEFASTSession:
    session_id: str
    language: str = "id"
    arm_duration_sec: int = 8
    created_at_utc: str = field(default_factory=lambda: datetime.now(timezone.utc).isoformat())
    step_results: Dict[str, Dict[str, Any]] = field(default_factory=dict)
    snapshots: Dict[str, Optional[str]] = field(default_factory=dict)
    final_report: Optional[Dict[str, Any]] = None


class BEFASTSessionManager:
    """In-memory manager for sequential B.E.F.A.S.T. screening sessions."""

    def __init__(self, max_sessions: int = 50) -> None:
        self._sessions: Dict[str, BEFASTSession] = {}
        self._max_sessions = max_sessions

    def start_session(self, language: str = "id", arm_duration_sec: int = 8) -> Dict[str, Any]:
        if len(self._sessions) >= self._max_sessions:
            oldest_key = next(iter(self._sessions))
            del self._sessions[oldest_key]

        sid = f"BF-{uuid.uuid4().hex[:8].upper()}"
        lang = "en" if language.lower() == "en" else "id"
        arm_sec = max(5, min(10, int(arm_duration_sec)))
        session = BEFASTSession(session_id=sid, language=lang, arm_duration_sec=arm_sec)
        self._sessions[sid] = session

        return {
            "session_id": sid,
            "language": lang,
            "arm_duration_sec": arm_sec,
            "speech_reference_phrase": get_reference_phrase(lang),
            "sequence": ["B", "E", "F", "A", "S", "T"],
            "created_at_utc": session.created_at_utc,
        }

    def get_session(self, session_id: str) -> BEFASTSession:
        if session_id not in self._sessions:
            raise KeyError(f"Session '{session_id}' tidak ditemukan.")
        return self._sessions[session_id]

    def submit_balance(
        self,
        session_id: str,
        frames_base64: List[str],
        dizziness_reported: Optional[bool] = None,
    ) -> Dict[str, Any]:
        session = self.get_session(session_id)
        analyzer = get_befast_analyzer()
        samples: List[Dict[str, Any]] = []
        snapshot: Optional[str] = None

        for idx, b64 in enumerate(frames_base64):
            frame = decode_base64_bgr(b64)
            want_ann = idx == len(frames_base64) // 2
            s = analyzer.extract_balance_sample(frame, return_annotated=want_ann)
            if s.get("annotated_image"):
                snapshot = s.pop("annotated_image")
            samples.append(s)

        result = score_balance_sequence(samples, dizziness_reported=dizziness_reported)
        session.step_results["B"] = result
        session.snapshots["B"] = snapshot
        return {"session_id": session_id, "step_result": result, "snapshot": snapshot}

    def submit_eyes(
        self,
        session_id: str,
        tagged_frames: List[Tuple[str, str]],
        vision_symptom_reported: Optional[bool] = None,
    ) -> Dict[str, Any]:
        session = self.get_session(session_id)
        analyzer = get_befast_analyzer()
        tagged_samples: List[Tuple[str, Dict[str, Any]]] = []
        snapshot: Optional[str] = None

        for pos, b64 in tagged_frames:
            frame = decode_base64_bgr(b64)
            want_ann = snapshot is None and pos == "center"
            s = analyzer.extract_eye_sample(frame, return_annotated=want_ann)
            if s.get("annotated_image"):
                snapshot = s.pop("annotated_image")
            tagged_samples.append((pos, s))

        result = score_eyes_sequence(tagged_samples, vision_symptom_reported=vision_symptom_reported)
        session.step_results["E"] = result
        session.snapshots["E"] = snapshot
        return {"session_id": session_id, "step_result": result, "snapshot": snapshot}

    def submit_face(
        self,
        session_id: str,
        neutral_frames_base64: List[str],
        smile_frames_base64: List[str],
    ) -> Dict[str, Any]:
        session = self.get_session(session_id)
        analyzer = get_befast_analyzer()

        neutral_samples: List[Dict[str, Any]] = []
        for b64 in neutral_frames_base64:
            frame = decode_base64_bgr(b64)
            neutral_samples.append(analyzer.extract_face_sample(frame, return_annotated=False))

        smile_samples: List[Dict[str, Any]] = []
        snapshot: Optional[str] = None
        for idx, b64 in enumerate(smile_frames_base64):
            frame = decode_base64_bgr(b64)
            want_ann = idx == len(smile_frames_base64) // 2
            s = analyzer.extract_face_sample(frame, return_annotated=want_ann)
            if s.get("annotated_image"):
                snapshot = s.pop("annotated_image")
            smile_samples.append(s)

        result = score_face_sequence(neutral_samples, smile_samples)
        session.step_results["F"] = result
        session.snapshots["F"] = snapshot
        return {"session_id": session_id, "step_result": result, "snapshot": snapshot}

    def submit_arms(
        self,
        session_id: str,
        timed_frames: List[Tuple[float, str]],
    ) -> Dict[str, Any]:
        session = self.get_session(session_id)
        analyzer = get_befast_analyzer()

        timed_samples: List[Tuple[float, Dict[str, Any]]] = []
        snapshot: Optional[str] = None
        last_idx = max(0, len(timed_frames) - 1)
        for idx, (t_sec, b64) in enumerate(timed_frames):
            frame = decode_base64_bgr(b64)
            want_ann = idx == last_idx
            s = analyzer.extract_arm_sample(frame, return_annotated=want_ann)
            if s.get("annotated_image"):
                snapshot = s.pop("annotated_image")
            timed_samples.append((t_sec, s))

        result = score_arms_sequence(timed_samples)
        session.step_results["A"] = result
        session.snapshots["A"] = snapshot
        return {"session_id": session_id, "step_result": result, "snapshot": snapshot}

    def submit_speech(
        self,
        session_id: str,
        wav_base64: Optional[str] = None,
        transcript: Optional[str] = None,
        companion_slurred: Optional[bool] = None,
    ) -> Dict[str, Any]:
        session = self.get_session(session_id)
        result = evaluate_speech_test(
            language=session.language,
            wav_base64=wav_base64,
            transcript=transcript,
            companion_slurred=companion_slurred,
        )
        session.step_results["S"] = result
        return {"session_id": session_id, "step_result": result}

    def finalize_session(
        self,
        session_id: str,
        onset_minutes_ago: Optional[int] = None,
    ) -> Dict[str, Any]:
        session = self.get_session(session_id)
        report = evaluate_full_befast_report(
            session_id=session.session_id,
            step_results=session.step_results,
            snapshots=session.snapshots,
            onset_minutes_ago=onset_minutes_ago,
        )
        session.final_report = report
        return report


_SESSION_MANAGER = BEFASTSessionManager()


def get_session_manager() -> BEFASTSessionManager:
    return _SESSION_MANAGER
