"""AI-Assisted Melanoma ABCDE Visual Screening Module (OpenCV Computer Vision).

Analyzes a close-up camera image of a skin lesion / mole strictly in-memory (RAM)
with zero disk persistence using classical dermoscopic image processing:
  - A (Asymmetry): Principal-axis alignment + horizontal/vertical mirror XOR asymmetry
  - B (Border Irregularity): Contour compactness P^2 / (4*pi*A) & convex-hull solidity
  - C (Color Variation): CIE-LAB Delta-E dispersion & clinical pigment-zone clustering
  - D (Diameter): User-confirmed millimeter estimate (>= 6 mm clinical threshold) + frame ratio
  - E (Evolving): Patient-reported recent changes (growth, shape/color change, itch, bleeding)

CLINICAL SAFETY DISCLAIMER:
Screening visual indicator ONLY — NOT a dermatological or cancer diagnosis.
"""

from __future__ import annotations

import math
from typing import Any, Dict, List, Optional, Tuple

import cv2
import numpy as np

from ai_service.befast import decode_base64_bgr, encode_bgr_base64

MELANOMA_DISCLAIMER = (
    "DISCLAIMER: Skrining kamera ABCDE ini adalah alat bantu deteksi dini visual, "
    "BUKAN diagnosis medis melanoma atau kanker kulit. Hasil risiko rendah tidak menyingkirkan "
    "kemungkinan keganasan kulit. Konsultasikan ke dokter spesialis kulit (Sp.DVE/Sp.KK) untuk "
    "pemeriksaan dermoskopi langsung."
)


def generate_demo_lesion_image(preset: str = "benign_symmetric") -> np.ndarray:
    """Generate a realistic synthetic skin + lesion image for interactive camera-less demos.

    Runs through the exact same OpenCV segmentation and ABCDE feature extraction pipeline
    as a real camera photo.
    """
    rng = np.random.default_rng(42 if preset == "benign_symmetric" else 99)
    h, w = 320, 320
    # Warm skin-tone canvas in BGR with subtle skin texture noise
    img = np.zeros((h, w, 3), dtype=np.uint8)
    img[:, :] = (165, 192, 224)  # realistic warm medium skin tone (BGR)
    noise = rng.normal(0, 4.5, (h, w, 3))
    img = np.clip(img.astype(np.float32) + noise, 0, 255).astype(np.uint8)

    # Subtle vignette illumination
    yy, xx = np.mgrid[0:h, 0:w]
    dist = np.sqrt(((xx - w / 2) / (w / 2)) ** 2 + ((yy - h / 2) / (h / 2)) ** 2)
    illum = np.clip(1.06 - 0.14 * dist, 0.85, 1.05)[..., None]
    img = np.clip(img.astype(np.float32) * illum, 0, 255).astype(np.uint8)

    if preset == "suspicious_asymmetric":
        # Irregular scalloped polygon contour with multiple pigment zones
        angles = np.linspace(0, 2 * math.pi, 48, endpoint=False)
        pts = []
        for i, ang in enumerate(angles):
            r = (
                58.0
                + 24.0 * math.sin(2.0 * ang + 0.4)
                + 15.0 * math.cos(5.0 * ang)
                + 10.0 * math.sin(7.0 * ang)
            )
            if ang > math.pi * 1.15:
                r *= 0.62  # strong asymmetry on one side
            px = int(w * 0.50 + r * math.cos(ang))
            py = int(h * 0.50 + r * 0.82 * math.sin(ang))
            pts.append([px, py])
        poly = np.array(pts, dtype=np.int32)
        mask = np.zeros((h, w), dtype=np.uint8)
        cv2.fillPoly(mask, [poly], 255)

        # Base dark brown pigment
        img[mask > 0] = (54, 72, 108)
        # Asymmetric dark/black nodule on upper-left quadrant
        cv2.circle(img, (132, 132), 26, (28, 30, 38), -1)
        # Reddish/erythematous patch on right edge
        cv2.ellipse(img, (198, 165), (26, 17), 20, 0, 360, (68, 74, 178), -1)
        # Pale blue-gray regression patch near lower center
        cv2.ellipse(img, (164, 184), (20, 14), -15, 0, 360, (148, 140, 134), -1)
        # Clip inner patches back to exact irregular lesion mask
        bg = img.copy()
        bg[:, :] = (165, 192, 224)
        bg = np.clip(bg.astype(np.float32) * illum + noise, 0, 255).astype(np.uint8)
        soft_mask = cv2.GaussianBlur(mask, (5, 5), 1.2).astype(np.float32) / 255.0
        img = np.clip(
            img.astype(np.float32) * soft_mask[..., None]
            + bg.astype(np.float32) * (1.0 - soft_mask[..., None]),
            0,
            255,
        ).astype(np.uint8)
    else:
        # Symmetric uniform benign-pattern nevus (smooth circular border, uniform light-brown)
        mask = np.zeros((h, w), dtype=np.uint8)
        cv2.circle(mask, (w // 2, h // 2), 36, 255, -1)
        lesion = img.copy()
        lesion[:, :] = (78, 106, 142)
        lesion = np.clip(lesion.astype(np.float32) + rng.normal(0, 3.0, (h, w, 3)), 0, 255).astype(np.uint8)
        soft_mask = cv2.GaussianBlur(mask, (7, 7), 1.5).astype(np.float32) / 255.0
        img = np.clip(
            lesion.astype(np.float32) * soft_mask[..., None]
            + img.astype(np.float32) * (1.0 - soft_mask[..., None]),
            0,
            255,
        ).astype(np.uint8)

    return img


def _segment_lesion(bgr: np.ndarray) -> Tuple[np.ndarray, Optional[np.ndarray], np.ndarray]:
    """Segment the central skin lesion using CIE-LAB Delta-E contrast against surrounding skin."""
    h, w = bgr.shape[:2]
    # Smooth micro-hair / texture noise while keeping border sharpness
    smooth = cv2.bilateralFilter(bgr, d=7, sigmaColor=40, sigmaSpace=40)
    lab = cv2.cvtColor(smooth, cv2.COLOR_BGR2LAB).astype(np.float32)

    # Estimate surrounding skin reference color from an outer border ring (12% margin)
    border_mask = np.zeros((h, w), dtype=bool)
    m_y = max(8, int(h * 0.14))
    m_x = max(8, int(w * 0.14))
    border_mask[:m_y, :] = True
    border_mask[h - m_y :, :] = True
    border_mask[:, :m_x] = True
    border_mask[:, w - m_x :] = True

    skin_lab_median = np.median(lab[border_mask], axis=0)

    # Color contrast distance from surrounding skin (emphasize luminance + chromaticity)
    diff = lab - skin_lab_median.reshape(1, 1, 3)
    delta_e = np.sqrt(1.15 * diff[:, :, 0] ** 2 + 1.0 * diff[:, :, 1] ** 2 + 1.0 * diff[:, :, 2] ** 2)

    # Soft central radial prior so background corners aren't picked over centered mole
    yy, xx = np.mgrid[0:h, 0:w]
    rad = np.sqrt(((xx - w / 2.0) / (w * 0.48)) ** 2 + ((yy - h / 2.0) / (h * 0.48)) ** 2)
    central_weight = np.clip(1.15 - 0.55 * rad, 0.25, 1.0)
    score_map = delta_e * central_weight

    max_val = float(np.percentile(score_map, 99.5))
    if max_val < 6.0:
        return np.zeros((h, w), dtype=np.uint8), None, skin_lab_median

    norm_u8 = np.clip((score_map / max(max_val, 1.0)) * 255.0, 0, 255).astype(np.uint8)
    otsu_thresh, binary = cv2.threshold(norm_u8, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    # Guard against low-contrast skin frames producing tiny/noisy thresholds
    min_delta_thresh = max(14.0, float(np.percentile(delta_e[border_mask], 92)) + 5.0)
    binary = cv2.bitwise_and(binary, (delta_e >= min_delta_thresh).astype(np.uint8) * 255)

    # Zero out outer 4% frame border to avoid frame-edge artifacts
    pad = max(4, int(min(h, w) * 0.04))
    binary[:pad, :] = 0
    binary[h - pad :, :] = 0
    binary[:, :pad] = 0
    binary[:, w - pad :] = 0

    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    binary = cv2.morphologyEx(binary, cv2.MORPH_CLOSE, kernel, iterations=2)
    binary = cv2.morphologyEx(binary, cv2.MORPH_OPEN, kernel, iterations=1)

    contours, _ = cv2.findContours(binary, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    if not contours:
        return np.zeros((h, w), dtype=np.uint8), None, skin_lab_median

    # Pick the largest contour close to image center with clinically meaningful pixel area
    min_area = h * w * 0.004
    max_area = h * w * 0.65
    best_cnt = None
    best_score = -1.0
    cx0, cy0 = w / 2.0, h / 2.0

    for cnt in contours:
        area = cv2.contourArea(cnt)
        if area < min_area or area > max_area:
            continue
        M = cv2.moments(cnt)
        if M["m00"] <= 1e-6:
            continue
        cx = M["m10"] / M["m00"]
        cy = M["m01"] / M["m00"]
        dist_center = math.hypot((cx - cx0) / w, (cy - cy0) / h)
        if dist_center > 0.42:
            continue
        rank = area / (1.0 + 3.5 * dist_center)
        if rank > best_score:
            best_score = rank
            best_cnt = cnt

    if best_cnt is None:
        return np.zeros((h, w), dtype=np.uint8), None, skin_lab_median

    clean_mask = np.zeros((h, w), dtype=np.uint8)
    cv2.drawContours(clean_mask, [best_cnt], -1, 255, -1)
    return clean_mask, best_cnt, skin_lab_median


def _compute_asymmetry(mask: np.ndarray, contour: np.ndarray) -> Tuple[float, float, Tuple[float, float]]:
    """Align lesion along principal axis and measure horizontal & vertical mirror asymmetry (0..1)."""
    M = cv2.moments(contour)
    cx = float(M["m10"] / max(M["m00"], 1e-6))
    cy = float(M["m01"] / max(M["m00"], 1e-6))

    angle_deg = 0.0
    if len(contour) >= 5:
        (_, _), (_, _), ell_angle = cv2.fitEllipse(contour)
        angle_deg = float(ell_angle)

    h, w = mask.shape
    rot_mat = cv2.getRotationMatrix2D((cx, cy), angle_deg, 1.0)
    # Shift centroid to exact canvas center so flips mirror directly around lesion centroid
    rot_mat[0, 2] += (w / 2.0) - cx
    rot_mat[1, 2] += (h / 2.0) - cy
    aligned = cv2.warpAffine(mask, rot_mat, (w, h), flags=cv2.INTER_NEAREST)
    aligned_bin = (aligned > 127).astype(np.uint8)

    total_px = float(np.sum(aligned_bin))
    if total_px <= 1.0:
        return 0.0, angle_deg, (cx, cy)

    flip_lr = np.fliplr(aligned_bin)
    flip_ud = np.flipud(aligned_bin)

    asym_lr = float(np.sum(np.bitwise_xor(aligned_bin, flip_lr))) / (2.0 * total_px)
    asym_ud = float(np.sum(np.bitwise_xor(aligned_bin, flip_ud))) / (2.0 * total_px)
    asym_score = float(np.clip(0.5 * (asym_lr + asym_ud), 0.0, 1.0))
    return asym_score, angle_deg, (cx, cy)


def _compute_color_variation(
    bgr: np.ndarray,
    mask: np.ndarray,
    skin_lab_median: np.ndarray,
) -> Dict[str, Any]:
    """Quantify CIE-LAB pigment heterogeneity and clinical color zones inside lesion mask."""
    lab = cv2.cvtColor(bgr, cv2.COLOR_BGR2LAB).astype(np.float32)
    hsv = cv2.cvtColor(bgr, cv2.COLOR_BGR2HSV).astype(np.float32)

    lesion_lab = lab[mask > 127]
    lesion_hsv = hsv[mask > 127]
    if len(lesion_lab) < 20:
        return {
            "lab_color_std": 0.0,
            "distinct_color_count": 1,
            "detected_pigments": ["Seragam"],
        }

    # Combined perceptual color dispersion across L, a, b channels
    std_l = float(np.std(lesion_lab[:, 0]))
    std_a = float(np.std(lesion_lab[:, 1]))
    std_b = float(np.std(lesion_lab[:, 2]))
    lab_std = math.sqrt(std_l**2 + 1.3 * std_a**2 + 1.3 * std_b**2)

    L = lesion_lab[:, 0]
    a = lesion_lab[:, 1]
    b = lesion_lab[:, 2]
    S = lesion_hsv[:, 1]
    n_px = float(len(L))

    skin_l = float(skin_lab_median[0])
    # Dermoscopic pigment buckets
    buckets = {
        "Hitam / Sangat Gelap": float(np.sum(L < 62.0)) / n_px,
        "Cokelat Tua": float(np.sum((L >= 62.0) & (L < 118.0) & (a < 146.0))) / n_px,
        "Cokelat Muda": float(np.sum((L >= 118.0) & (L < skin_l - 8.0) & (b >= 132.0) & (a < 146.0))) / n_px,
        "Kemerahan / Eritema": float(np.sum((a >= 146.0) & (L >= 55.0))) / n_px,
        "Biru-Abu / Regresi Pucat": float(np.sum((L >= 115.0) & (S < 42.0) & (b < 134.0))) / n_px,
    }

    detected = [name for name, ratio in buckets.items() if ratio >= 0.045]
    if not detected:
        detected = ["Cokelat Seragam"]

    return {
        "lab_color_std": round(lab_std, 2),
        "distinct_color_count": len(detected),
        "detected_pigments": detected,
    }


def _render_annotated_overlay(
    bgr: np.ndarray,
    contour: Optional[np.ndarray],
    centroid: Tuple[float, float],
    angle_deg: float,
    triage_level: str,
    flagged_letters: List[str],
) -> Optional[str]:
    """Render visual CV segmentation overlay (contour, principal axes, flags) in RAM."""
    vis = bgr.copy()
    h, w = vis.shape[:2]

    color_map = {
        "HIGH_URGENT_DERMATOLOGIST": (40, 40, 225),   # red
        "MODERATE_DERMATOLOGIST_CHECK": (18, 148, 240),  # amber
        "LOW_ROUTINE_MONITORING": (90, 175, 45),       # green
    }
    accent = color_map.get(triage_level, (210, 140, 30))

    if contour is not None:
        cv2.drawContours(vis, [contour], -1, accent, 2)
        x, y, bw, bh = cv2.boundingRect(contour)
        cv2.rectangle(vis, (x, y), (x + bw, y + bh), (235, 220, 80), 1)

        # Draw principal symmetry axes through centroid
        cx, cy = int(centroid[0]), int(centroid[1])
        rad = math.radians(angle_deg)
        axis_len = int(max(bw, bh) * 0.58)
        dx1, dy1 = int(axis_len * math.cos(rad)), int(axis_len * math.sin(rad))
        dx2, dy2 = int(-axis_len * math.sin(rad)), int(axis_len * math.cos(rad))
        cv2.line(vis, (cx - dx1, cy - dy1), (cx + dx1, cy + dy1), (255, 230, 80), 1, cv2.LINE_AA)
        cv2.line(vis, (cx - dx2, cy - dy2), (cx + dx2, cy + dy2), (255, 230, 80), 1, cv2.LINE_AA)
        cv2.circle(vis, (cx, cy), 3, (255, 255, 255), -1)
    else:
        cv2.circle(vis, (w // 2, h // 2), min(w, h) // 4, (148, 163, 184), 1, cv2.LINE_AA)

    # Compact top HUD bar
    cv2.rectangle(vis, (0, 0), (w, 28), (15, 23, 42), -1)
    badge = f"ABCDE CV: {','.join(flagged_letters) if flagged_letters else 'Normal/Simetris'}"
    cv2.putText(vis, badge, (10, 19), cv2.FONT_HERSHEY_SIMPLEX, 0.48, (248, 250, 252), 1, cv2.LINE_AA)
    return encode_bgr_base64(vis, quality=82)


def analyze_melanoma_frame(
    image_base64: Optional[str] = None,
    demo_preset: Optional[str] = None,
    estimated_diameter_mm: float = 5.0,
    evolving_reported: bool = False,
    body_location: str = "Lengan / Punggung",
) -> Dict[str, Any]:
    """Run OpenCV ABCDE melanoma visual screening on a camera photo or synthetic preset."""
    if image_base64:
        raw_bgr = decode_base64_bgr(image_base64)
        source_mode = "live_camera_or_upload"
    elif demo_preset in ("benign_symmetric", "suspicious_asymmetric"):
        raw_bgr = generate_demo_lesion_image(demo_preset)
        source_mode = f"demo_cv:{demo_preset}"
    else:
        raise ValueError("Sertakan foto kamera (image_base64) atau pilih demo_preset.")

    # Normalize to 320x320 center-cropped square for consistent geometric metrics
    h0, w0 = raw_bgr.shape[:2]
    side = min(h0, w0)
    y0 = (h0 - side) // 2
    x0 = (w0 - side) // 2
    square = raw_bgr[y0 : y0 + side, x0 : x0 + side]
    bgr = cv2.resize(square, (320, 320), interpolation=cv2.INTER_AREA)

    mask, contour, skin_lab_median = _segment_lesion(bgr)
    lesion_detected = contour is not None

    if lesion_detected:
        area = float(cv2.contourArea(contour))
        perimeter = float(cv2.arcLength(contour, True))
        hull = cv2.convexHull(contour)
        hull_area = float(cv2.contourArea(hull))

        asymmetry_score, angle_deg, centroid = _compute_asymmetry(mask, contour)
        compactness = (perimeter**2) / max(4.0 * math.pi * area, 1e-6)
        solidity = area / max(hull_area, 1e-6)
        color_info = _compute_color_variation(bgr, mask, skin_lab_median)
        _, _, bw, bh = cv2.boundingRect(contour)
        lesion_frame_pct = round(100.0 * max(bw, bh) / 320.0, 1)
    else:
        asymmetry_score = 0.0
        angle_deg = 0.0
        centroid = (160.0, 160.0)
        compactness = 1.0
        solidity = 1.0
        color_info = {
            "lab_color_std": 0.0,
            "distinct_color_count": 0,
            "detected_pigments": [],
        }
        lesion_frame_pct = 0.0

    # --- Clinical ABCDE Criterion Evaluation ---
    flag_a = lesion_detected and asymmetry_score >= 0.22
    flag_b = lesion_detected and (compactness >= 1.48 or solidity <= 0.88)
    flag_c = lesion_detected and (
        color_info["distinct_color_count"] >= 3 or color_info["lab_color_std"] >= 18.0
    )
    flag_d = float(estimated_diameter_mm) >= 6.0
    flag_e = bool(evolving_reported)

    # Calibrated 0..100 visual + clinical screening score
    score = 0.0
    if lesion_detected:
        score += min(25.0, (asymmetry_score / 0.35) * 22.0)
        border_excess = max(0.0, compactness - 1.15) * 18.0 + max(0.0, 0.94 - solidity) * 90.0
        score += min(22.0, border_excess)
        color_excess = max(0.0, color_info["distinct_color_count"] - 1) * 9.0 + max(
            0.0, color_info["lab_color_std"] - 10.0
        ) * 0.7
        score += min(23.0, color_excess)
    if flag_d:
        score += 15.0
    if flag_e:
        score += 22.0
    risk_score = int(round(min(99.0, max(4.0 if lesion_detected else 0.0, score))))

    flagged_letters = [
        letter
        for letter, is_flag in [
            ("A", flag_a),
            ("B", flag_b),
            ("C", flag_c),
            ("D", flag_d),
            ("E", flag_e),
        ]
        if is_flag
    ]

    if len(flagged_letters) >= 3 or risk_score >= 58 or (flag_e and len(flagged_letters) >= 2):
        triage_level = "HIGH_URGENT_DERMATOLOGIST"
        headline = "PERLU EVALUASI DOKTER KULIT SEGERA (Indikasi ABCDE Tinggi)"
        recommended_action = (
            "Ditemukan beberapa indikator ABCDE yang menonjol. Segera jadwalkan pemeriksaan "
            "dermoskopi langsung ke dokter spesialis kulit (Sp.DVE/Sp.KK) dalam 1–2 minggu."
        )
    elif len(flagged_letters) >= 1 or risk_score >= 28:
        triage_level = "MODERATE_DERMATOLOGIST_CHECK"
        headline = "PERLU PEMANTAUAN & KONSULTASI DOKTER (Indikasi ABCDE Sedang)"
        recommended_action = (
            "Terdapat 1–2 indikator yang perlu diperhatikan. Disarankan berkonsultasi dengan dokter "
            "dan memfoto ulang lesi 2–4 minggu lagi untuk memantau perubahan."
        )
    else:
        triage_level = "LOW_ROUTINE_MONITORING"
        headline = (
            "POLA VISUAL SIMETRIS / SERAGAM (Tetap Pantau Berkala)"
            if lesion_detected
            else "LESI BELUM TERDETEKSI JELAS DI TENGAH KAMERA"
        )
        recommended_action = (
            "Lesi tampak simetris dengan tepi relatif rapi saat ini. Tetap lakukan pemeriksaan "
            "kulit mandiri bulanan dan konsultasikan jika muncul perubahan ukuran, warna, atau perdarahan."
            if lesion_detected
            else "Arahkan tahi lalat tepat di tengah lingkaran kamera dengan pencahayaan terang tanpa bayangan, lalu pindai ulang."
        )

    annotated_b64 = _render_annotated_overlay(
        bgr=bgr,
        contour=contour,
        centroid=centroid,
        angle_deg=angle_deg,
        triage_level=triage_level,
        flagged_letters=flagged_letters,
    )

    criteria = [
        {
            "code": "A",
            "title": "Asymmetry (Asimetri)",
            "flag": flag_a,
            "value_label": f"Indeks Asimetri {(asymmetry_score * 100):.0f}%" if lesion_detected else "Tidak terdeteksi",
            "detail": (
                "Bentuk kedua belah lesi tampak tidak simetris."
                if flag_a
                else "Bentuk lesi relatif simetris pada sumbu utama."
            ),
        },
        {
            "code": "B",
            "title": "Border (Tepi Lesi)",
            "flag": flag_b,
            "value_label": (
                f"Kompaksi {compactness:.2f} · Soliditas {(solidity * 100):.0f}%"
                if lesion_detected
                else "Tidak terdeteksi"
            ),
            "detail": (
                "Tepi lesi tampak bergerigi, berlekuk, atau kurang teratur."
                if flag_b
                else "Tepi lesi tampak relatif halus dan berbatas tegas."
            ),
        },
        {
            "code": "C",
            "title": "Color (Variasi Warna)",
            "flag": flag_c,
            "value_label": (
                f"{color_info['distinct_color_count']} zona warna ({', '.join(color_info['detected_pigments'][:3])})"
                if lesion_detected
                else "Tidak terdeteksi"
            ),
            "detail": (
                "Terdeteksi beberapa variasi pigmen warna dalam satu lesi."
                if flag_c
                else "Distribusi warna pigmen tampak relatif seragam."
            ),
        },
        {
            "code": "D",
            "title": "Diameter (≥ 6 mm)",
            "flag": flag_d,
            "value_label": f"{estimated_diameter_mm:.1f} mm (rasio frame {lesion_frame_pct:.0f}%)",
            "detail": (
                "Diameter mencapai atau melebihi ambang klinis 6 mm (seukuran penghapus pensil)."
                if flag_d
                else "Diameter di bawah 6 mm (tetap evaluasi jika bentuk/warna berubah)."
            ),
        },
        {
            "code": "E",
            "title": "Evolving (Perubahan)",
            "flag": flag_e,
            "value_label": "Dilaporkan Berubah" if flag_e else "Tidak Ada Perubahan Dilaporkan",
            "detail": (
                "Perubahan ukuran, warna, bentuk, gatal, atau perdarahan merupakan sinyal evaluasi penting."
                if flag_e
                else "Tidak dilaporkan perubahan baru dalam beberapa minggu terakhir."
            ),
        },
    ]

    return {
        "lesion_detected": lesion_detected,
        "source_mode": source_mode,
        "body_location": body_location,
        "risk_score": risk_score,
        "triage_level": triage_level,
        "headline": headline,
        "recommended_action": recommended_action,
        "flagged_count": len(flagged_letters),
        "flagged_letters": flagged_letters,
        "metrics": {
            "asymmetry_score": round(asymmetry_score, 4),
            "border_compactness": round(compactness, 3),
            "border_solidity": round(solidity, 4),
            "lab_color_std": color_info["lab_color_std"],
            "distinct_color_count": color_info["distinct_color_count"],
            "detected_pigments": color_info["detected_pigments"],
            "estimated_diameter_mm": round(float(estimated_diameter_mm), 1),
            "lesion_frame_pct": lesion_frame_pct,
            "evolving_reported": flag_e,
        },
        "criteria": criteria,
        "annotated_image_base64": annotated_b64,
        "privacy_note": "Zero Image Persistence: citra diproses sementara di RAM dan tidak disimpan ke disk/server.",
        "disclaimer": MELANOMA_DISCLAIMER,
    }
