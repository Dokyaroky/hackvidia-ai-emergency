"""AI-Assisted B.E.F.A.S.T. Visual Screening Module (Face & Arms).

Uses MediaPipe Tasks (FaceLandmarker + PoseLandmarker) and OpenCV to extract
head-roll-compensated facial landmarks and upper-body pose landmarks.

IMPORTANT CLINICAL SAFETY NOTE:
- Detects geometric movement/symmetry indicators ONLY — NOT a stroke diagnosis.
- Thresholds are prototype demonstration values and require clinical validation
  with medical professionals before any real-world clinical deployment.
"""

from __future__ import annotations

import base64
import math
import urllib.request
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

import cv2
import numpy as np

from ai_service.decision_engine import CLINICAL_DISCLAIMER, evaluate_befast_decision

MODELS_DIR = Path(__file__).resolve().parent.parent / "models"
FACE_MODEL_PATH = MODELS_DIR / "face_landmarker.task"
POSE_MODEL_PATH = MODELS_DIR / "pose_landmarker_lite.task"

FACE_MODEL_URL = (
    "https://storage.googleapis.com/mediapipe-models/face_landmarker/"
    "face_landmarker/float16/1/face_landmarker.task"
)
POSE_MODEL_URL = (
    "https://storage.googleapis.com/mediapipe-models/pose_landmarker/"
    "pose_landmarker_lite/float16/1/pose_landmarker_lite.task"
)

# MediaPipe FaceLandmarker key indices
IDX_LEFT_EYE_OUTER = 33
IDX_RIGHT_EYE_OUTER = 263
IDX_LEFT_EYE_TOP = 159
IDX_LEFT_EYE_BOTTOM = 145
IDX_RIGHT_EYE_TOP = 386
IDX_RIGHT_EYE_BOTTOM = 374
IDX_MOUTH_LEFT = 61
IDX_MOUTH_RIGHT = 291
IDX_NOSE_TIP = 1

# MediaPipe PoseLandmarker key indices
IDX_LEFT_SHOULDER = 11
IDX_RIGHT_SHOULDER = 12
IDX_LEFT_ELBOW = 13
IDX_RIGHT_ELBOW = 14
IDX_LEFT_WRIST = 15
IDX_RIGHT_WRIST = 16


def ensure_models_downloaded() -> Tuple[Path, Path]:
    """Download official MediaPipe .task models if not already cached locally."""
    MODELS_DIR.mkdir(parents=True, exist_ok=True)
    if not FACE_MODEL_PATH.exists():
        urllib.request.urlretrieve(FACE_MODEL_URL, FACE_MODEL_PATH)
    if not POSE_MODEL_PATH.exists():
        urllib.request.urlretrieve(POSE_MODEL_URL, POSE_MODEL_PATH)
    return FACE_MODEL_PATH, POSE_MODEL_PATH


def _rotate_point(x: float, y: float, cx: float, cy: float, angle_rad: float) -> Tuple[float, float]:
    """Rotate point (x, y) around (cx, cy) by angle_rad."""
    cos_a = math.cos(angle_rad)
    sin_a = math.sin(angle_rad)
    dx, dy = x - cx, y - cy
    return cx + dx * cos_a - dy * sin_a, cy + dx * sin_a + dy * cos_a


def compute_face_asymmetry_from_landmarks(
    landmarks: Dict[int, Tuple[float, float]],
    mouth_threshold: float = 0.065,
    eye_threshold: float = 0.055,
) -> Dict[str, Any]:
    """Compute head-roll-compensated facial symmetry indicators from normalized landmarks.

    landmarks: dict mapping MediaPipe face landmark index -> (x, y) in normalized [0, 1] coords.
    """
    le = landmarks[IDX_LEFT_EYE_OUTER]
    re = landmarks[IDX_RIGHT_EYE_OUTER]
    ml = landmarks[IDX_MOUTH_LEFT]
    mr = landmarks[IDX_MOUTH_RIGHT]
    let, leb = landmarks[IDX_LEFT_EYE_TOP], landmarks[IDX_LEFT_EYE_BOTTOM]
    ret, reb = landmarks[IDX_RIGHT_EYE_TOP], landmarks[IDX_RIGHT_EYE_BOTTOM]

    eye_dx = re[0] - le[0]
    eye_dy = re[1] - le[1]
    inter_ocular = math.hypot(eye_dx, eye_dy)
    if inter_ocular < 1e-4:
        return {
            "detected": False,
            "flag": False,
            "status": "WAJAH_TERLALU_KECIL",
            "message": "Wajah terlalu jauh dari kamera. Dekatkan wajah ke kamera.",
        }

    roll_rad = math.atan2(eye_dy, eye_dx)
    roll_deg = math.degrees(roll_rad)
    cx = (le[0] + re[0]) / 2.0
    cy = (le[1] + re[1]) / 2.0

    # Compensate head roll by rotating landmarks by -roll_rad
    ml_r = _rotate_point(ml[0], ml[1], cx, cy, -roll_rad)
    mr_r = _rotate_point(mr[0], mr[1], cx, cy, -roll_rad)
    let_r = _rotate_point(let[0], let[1], cx, cy, -roll_rad)
    leb_r = _rotate_point(leb[0], leb[1], cx, cy, -roll_rad)
    ret_r = _rotate_point(ret[0], ret[1], cx, cy, -roll_rad)
    reb_r = _rotate_point(reb[0], reb[1], cx, cy, -roll_rad)

    mouth_y_diff = abs(ml_r[1] - mr_r[1]) / inter_ocular
    left_eye_open = abs(leb_r[1] - let_r[1]) / inter_ocular
    right_eye_open = abs(reb_r[1] - ret_r[1]) / inter_ocular
    eye_open_diff = abs(left_eye_open - right_eye_open)

    excessive_tilt = abs(roll_deg) > 20.0
    face_flag = (mouth_y_diff >= mouth_threshold or eye_open_diff >= eye_threshold) and not excessive_tilt

    if excessive_tilt:
        status = "POSISI_KEPALA_MIRING"
        message = f"Kepala miring {abs(roll_deg):.1f}°. Luruskan kepala ke arah kamera."
    elif face_flag:
        status = "PERLU_PEMERIKSAAN"
        message = "Terdeteksi indikasi asimetri wajah (sudut mulut/mata). Segera evaluasi medis jika ada gejala."
    else:
        status = "SIMETRIS_VISUAL"
        message = "Tidak terdeteksi asimetri visual menonjol (bukan jaminan bebas stroke)."

    return {
        "detected": True,
        "flag": face_flag,
        "status": status,
        "message": message,
        "metrics": {
            "mouth_corner_asymmetry": round(mouth_y_diff, 4),
            "mouth_threshold": mouth_threshold,
            "eye_aperture_asymmetry": round(eye_open_diff, 4),
            "eye_threshold": eye_threshold,
            "head_roll_deg": round(roll_deg, 1),
            "inter_ocular_norm": round(inter_ocular, 4),
        },
    }


def compute_arm_asymmetry_from_landmarks(
    landmarks: Dict[int, Tuple[float, float, float]],
    wrist_diff_threshold: float = 0.22,
    min_visibility: float = 0.45,
) -> Dict[str, Any]:
    """Compute arm elevation/drift asymmetry from MediaPipe pose landmarks.

    landmarks: dict mapping PoseLandmarker index -> (x, y, visibility) in normalized [0, 1] coords.
    Note: in image coordinates, smaller y = higher position.
    """
    required = [
        IDX_LEFT_SHOULDER,
        IDX_RIGHT_SHOULDER,
        IDX_LEFT_ELBOW,
        IDX_RIGHT_ELBOW,
        IDX_LEFT_WRIST,
        IDX_RIGHT_WRIST,
    ]
    if any(idx not in landmarks or landmarks[idx][2] < min_visibility for idx in required):
        return {
            "detected": False,
            "flag": False,
            "status": "LENGAN_TIDAK_TERLIHAT",
            "message": "Posisikan kedua bahu, siku, dan pergelangan tangan agar terlihat jelas di kamera.",
        }

    ls = landmarks[IDX_LEFT_SHOULDER]
    rs = landmarks[IDX_RIGHT_SHOULDER]
    le = landmarks[IDX_LEFT_ELBOW]
    re = landmarks[IDX_RIGHT_ELBOW]
    lw = landmarks[IDX_LEFT_WRIST]
    rw = landmarks[IDX_RIGHT_WRIST]

    shoulder_width = math.hypot(rs[0] - ls[0], rs[1] - ls[1])
    if shoulder_width < 0.05:
        return {
            "detected": False,
            "flag": False,
            "status": "JARAK_TERLALU_JAUH",
            "message": "Tubuh terlalu jauh dari kamera. Posisikan tubuh bagian atas dengan jelas.",
        }

    # Relative vertical height of each wrist compared to its own shoulder (positive = raised above/near shoulder)
    left_wrist_rel = (ls[1] - lw[1]) / shoulder_width
    right_wrist_rel = (rs[1] - rw[1]) / shoulder_width
    left_elbow_rel = (ls[1] - le[1]) / shoulder_width
    right_elbow_rel = (rs[1] - re[1]) / shoulder_width

    wrist_height_diff = abs(left_wrist_rel - right_wrist_rel)
    elbow_height_diff = abs(left_elbow_rel - right_elbow_rel)

    # Check if user is actively attempting to raise at least one arm (wrist within 0.45 * shoulder_width below shoulder or higher)
    at_least_one_raised = max(left_wrist_rel, right_wrist_rel) > -0.45

    if not at_least_one_raised:
        return {
            "detected": True,
            "flag": False,
            "status": "MENUNGGU_ANGKAT_LENGAN",
            "message": "Angkat kedua lengan lurus ke depan setinggi bahu dan tahan selama 5–10 detik.",
            "metrics": {
                "wrist_height_diff_norm": round(wrist_height_diff, 4),
                "elbow_height_diff_norm": round(elbow_height_diff, 4),
                "left_wrist_rel": round(left_wrist_rel, 3),
                "right_wrist_rel": round(right_wrist_rel, 3),
                "threshold": wrist_diff_threshold,
            },
        }

    arm_flag = wrist_height_diff >= wrist_diff_threshold
    lower_side = "kiri" if left_wrist_rel < right_wrist_rel else "kanan"

    if arm_flag:
        status = "PERLU_PEMERIKSAAN"
        message = (
            f"Terdeteksi perbedaan ketinggian lengan signifikan (sisi {lower_side} lebih rendah). "
            "Segera evaluasi medis."
        )
    else:
        status = "SEIMBANG_VISUAL"
        message = "Kedua lengan terangkat sejajar secara visual (bukan jaminan bebas stroke)."

    return {
        "detected": True,
        "flag": arm_flag,
        "status": status,
        "message": message,
        "metrics": {
            "wrist_height_diff_norm": round(wrist_height_diff, 4),
            "elbow_height_diff_norm": round(elbow_height_diff, 4),
            "left_wrist_rel": round(left_wrist_rel, 3),
            "right_wrist_rel": round(right_wrist_rel, 3),
            "threshold": wrist_diff_threshold,
        },
    }


class BEFASTAnalyzer:
    """Runs MediaPipe FaceLandmarker + PoseLandmarker + OpenCV frame checks."""

    def __init__(self) -> None:
        self._initialized = False
        self._face_landmarker = None
        self._pose_landmarker = None
        self._mp = None

    def _lazy_init(self) -> None:
        if self._initialized:
            return
        import mediapipe as mp
        from mediapipe.tasks import python as mp_python
        from mediapipe.tasks.python import vision as mp_vision

        face_path, pose_path = ensure_models_downloaded()

        face_opts = mp_vision.FaceLandmarkerOptions(
            base_options=mp_python.BaseOptions(model_asset_path=str(face_path)),
            running_mode=mp_vision.RunningMode.IMAGE,
            num_faces=1,
            min_face_detection_confidence=0.5,
            min_face_presence_confidence=0.5,
        )
        pose_opts = mp_vision.PoseLandmarkerOptions(
            base_options=mp_python.BaseOptions(model_asset_path=str(pose_path)),
            running_mode=mp_vision.RunningMode.IMAGE,
            num_poses=1,
            min_pose_detection_confidence=0.5,
            min_pose_presence_confidence=0.5,
        )

        self._mp = mp
        self._face_landmarker = mp_vision.FaceLandmarker.create_from_options(face_opts)
        self._pose_landmarker = mp_vision.PoseLandmarker.create_from_options(pose_opts)
        self._initialized = True

    def analyze_bgr_frame(
        self,
        bgr_frame: np.ndarray,
        mode: str = "both",  # "face" | "arms" | "both"
        manual_symptoms: Optional[Dict[str, bool]] = None,
        return_annotated: bool = True,
    ) -> Dict[str, Any]:
        """Analyze a BGR OpenCV image for B.E.F.A.S.T. Face & Arm indicators."""
        self._lazy_init()
        h, w = bgr_frame.shape[:2]

        # Frame lighting quality check
        gray = cv2.cvtColor(bgr_frame, cv2.COLOR_BGR2GRAY)
        brightness = float(np.mean(gray))
        lighting_ok = 40.0 <= brightness <= 235.0
        lighting_note = (
            "Pencahayaan baik"
            if lighting_ok
            else ("Terlalu gelap — tambah pencahayaan" if brightness < 40.0 else "Terlalu terang / silau")
        )

        rgb = cv2.cvtColor(bgr_frame, cv2.COLOR_BGR2RGB)
        mp_image = self._mp.Image(image_format=self._mp.ImageFormat.SRGB, data=rgb)

        annotated = bgr_frame.copy()

        # 1. Face Analysis
        face_res: Dict[str, Any] = {
            "detected": False,
            "flag": False,
            "status": "BELUM_DIPERIKSA",
            "message": "Mode pemeriksaan wajah tidak aktif.",
        }
        if mode in ("face", "both"):
            face_out = self._face_landmarker.detect(mp_image)
            if face_out.face_landmarks:
                lms = face_out.face_landmarks[0]
                lm_map = {
                    idx: (lms[idx].x, lms[idx].y)
                    for idx in [
                        IDX_LEFT_EYE_OUTER,
                        IDX_RIGHT_EYE_OUTER,
                        IDX_LEFT_EYE_TOP,
                        IDX_LEFT_EYE_BOTTOM,
                        IDX_RIGHT_EYE_TOP,
                        IDX_RIGHT_EYE_BOTTOM,
                        IDX_MOUTH_LEFT,
                        IDX_MOUTH_RIGHT,
                        IDX_NOSE_TIP,
                    ]
                }
                face_res = compute_face_asymmetry_from_landmarks(lm_map)
                if return_annotated:
                    self._draw_face_overlay(annotated, lm_map, face_res["flag"], w, h)
            else:
                face_res = {
                    "detected": False,
                    "flag": False,
                    "status": "WAJAH_TIDAK_TERDETEKSI",
                    "message": "Wajah tidak terdeteksi. Arahkan kamera langsung ke wajah dengan pencahayaan cukup.",
                }

        # 2. Arm / Pose Analysis
        arm_res: Dict[str, Any] = {
            "detected": False,
            "flag": False,
            "status": "BELUM_DIPERIKSA",
            "message": "Mode pemeriksaan lengan tidak aktif.",
        }
        if mode in ("arms", "both"):
            pose_out = self._pose_landmarker.detect(mp_image)
            if pose_out.pose_landmarks:
                plms = pose_out.pose_landmarks[0]
                pmap = {
                    idx: (plms[idx].x, plms[idx].y, getattr(plms[idx], "visibility", 1.0))
                    for idx in [
                        IDX_LEFT_SHOULDER,
                        IDX_RIGHT_SHOULDER,
                        IDX_LEFT_ELBOW,
                        IDX_RIGHT_ELBOW,
                        IDX_LEFT_WRIST,
                        IDX_RIGHT_WRIST,
                    ]
                }
                arm_res = compute_arm_asymmetry_from_landmarks(pmap)
                if return_annotated:
                    self._draw_pose_overlay(annotated, pmap, arm_res["flag"], w, h)
            else:
                arm_res = {
                    "detected": False,
                    "flag": False,
                    "status": "POSE_TIDAK_TERDETEKSI",
                    "message": "Tubuh bagian atas tidak terdeteksi. Mundur sedikit agar bahu dan lengan terlihat.",
                }

        decision = evaluate_befast_decision(
            face_flag=bool(face_res.get("flag", False)),
            arm_flag=bool(arm_res.get("flag", False)),
            manual_symptoms=manual_symptoms,
        )

        annotated_b64: Optional[str] = None
        if return_annotated:
            ok, buf = cv2.imencode(".jpg", annotated, [int(cv2.IMWRITE_JPEG_QUALITY), 82])
            if ok:
                annotated_b64 = "data:image/jpeg;base64," + base64.b64encode(buf.tobytes()).decode("ascii")

        return {
            "mode": mode,
            "quality": {
                "brightness": round(brightness, 1),
                "lighting_ok": lighting_ok,
                "lighting_note": lighting_note,
                "frame_size": {"width": w, "height": h},
            },
            "face_analysis": face_res,
            "arm_analysis": arm_res,
            "decision": decision,
            "annotated_image": annotated_b64,
            "disclaimer": CLINICAL_DISCLAIMER,
        }

    @staticmethod
    def _draw_face_overlay(
        img: np.ndarray,
        lm_map: Dict[int, Tuple[float, float]],
        flagged: bool,
        w: int,
        h: int,
    ) -> None:
        color = (0, 60, 255) if flagged else (80, 220, 100)  # BGR: red-orange if flagged, green otherwise
        pts = {k: (int(v[0] * w), int(v[1] * h)) for k, v in lm_map.items()}

        # Eye baseline & mouth corner line
        cv2.line(img, pts[IDX_LEFT_EYE_OUTER], pts[IDX_RIGHT_EYE_OUTER], (255, 200, 60), 2)
        cv2.line(img, pts[IDX_MOUTH_LEFT], pts[IDX_MOUTH_RIGHT], color, 2)

        for idx in [
            IDX_LEFT_EYE_OUTER,
            IDX_RIGHT_EYE_OUTER,
            IDX_MOUTH_LEFT,
            IDX_MOUTH_RIGHT,
            IDX_NOSE_TIP,
        ]:
            cv2.circle(img, pts[idx], 5, color, -1)
            cv2.circle(img, pts[idx], 7, (255, 255, 255), 1)

    @staticmethod
    def _draw_pose_overlay(
        img: np.ndarray,
        pmap: Dict[int, Tuple[float, float, float]],
        flagged: bool,
        w: int,
        h: int,
    ) -> None:
        color = (0, 60, 255) if flagged else (255, 190, 40)
        connections = [
            (IDX_LEFT_SHOULDER, IDX_RIGHT_SHOULDER),
            (IDX_LEFT_SHOULDER, IDX_LEFT_ELBOW),
            (IDX_LEFT_ELBOW, IDX_LEFT_WRIST),
            (IDX_RIGHT_SHOULDER, IDX_RIGHT_ELBOW),
            (IDX_RIGHT_ELBOW, IDX_RIGHT_WRIST),
        ]
        for a, b in connections:
            if pmap[a][2] >= 0.45 and pmap[b][2] >= 0.45:
                pa = (int(pmap[a][0] * w), int(pmap[a][1] * h))
                pb = (int(pmap[b][0] * w), int(pmap[b][1] * h))
                cv2.line(img, pa, pb, color, 3)

        for idx, (x, y, vis) in pmap.items():
            if vis >= 0.45:
                pt = (int(x * w), int(y * h))
                cv2.circle(img, pt, 6, color, -1)
                cv2.circle(img, pt, 8, (255, 255, 255), 1)


_ANALYZER = BEFASTAnalyzer()


def get_befast_analyzer() -> BEFASTAnalyzer:
    return _ANALYZER
