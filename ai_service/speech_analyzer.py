"""AI-Assisted Speech Screening Analyzer (B.E.F.A.S.T. — S: Speech).

Combines:
1. Language/Repetition Accuracy (Aphasia indicator): Compares optional Web Speech API
   transcript against a standardized Indonesian or English clinical test phrase.
2. Acoustic Fluency & Articulation DSP (Dysarthria indicators): Analyzes raw WAV PCM
   audio using NumPy + SciPy bandpass filtering, adaptive Voice Activity Detection,
   syllable-nuclei speaking rate, mid-utterance pause ratio, and envelope modulation.

CLINICAL SAFETY NOTE:
Accent, microphone quality, and background noise can affect acoustic and speech-to-text
metrics. Results are screening indicators only and NOT a clinical diagnosis.
"""

from __future__ import annotations

import base64
import difflib
import io
import math
import re
import wave
from typing import Any, Dict, List, Optional, Tuple

import numpy as np
from scipy.signal import butter, find_peaks, sosfiltfilt


REFERENCE_PHRASES: Dict[str, str] = {
    "id": "Hari ini langit biru dan angin bertiup pelan di taman",
    "en": "You can't teach an old dog new tricks",
}


def get_reference_phrase(language: str = "id") -> str:
    return REFERENCE_PHRASES.get(language.lower(), REFERENCE_PHRASES["id"])


def _normalize_words(text: str) -> List[str]:
    cleaned = re.sub(r"[^a-zA-Z0-9\s]", " ", text.lower())
    return [w for w in cleaned.split() if w]


def _levenshtein(a: str, b: str) -> int:
    if len(a) < len(b):
        a, b = b, a
    if not b:
        return len(a)
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a, start=1):
        curr = [i]
        for j, cb in enumerate(b, start=1):
            cost = 0 if ca == cb else 1
            curr.append(min(curr[-1] + 1, prev[j] + 1, prev[j - 1] + cost))
        prev = curr
    return prev[-1]


def compute_transcript_similarity(reference: str, transcript: str) -> Dict[str, Any]:
    """Compare spoken transcript against reference phrase (word recall + sequence similarity)."""
    ref_words = _normalize_words(reference)
    hyp_words = _normalize_words(transcript)
    if not ref_words:
        return {"provided": False, "similarity": None, "word_recall": None, "matched_words": 0, "total_words": 0}
    if not hyp_words:
        return {"provided": False, "similarity": None, "word_recall": 0.0, "matched_words": 0, "total_words": len(ref_words)}

    # Match each reference word against hypothesis words allowing minor 1-char ASR typo for words >= 4 chars
    matched = 0
    used_indices = set()
    for rw in ref_words:
        max_dist = 1 if len(rw) >= 4 else 0
        for idx, hw in enumerate(hyp_words):
            if idx in used_indices:
                continue
            if _levenshtein(rw, hw) <= max_dist:
                matched += 1
                used_indices.add(idx)
                break

    word_recall = matched / len(ref_words)
    seq_ratio = difflib.SequenceMatcher(None, " ".join(ref_words), " ".join(hyp_words)).ratio()
    combined = 0.6 * word_recall + 0.4 * seq_ratio

    return {
        "provided": True,
        "transcript": transcript.strip(),
        "word_recall": round(word_recall, 4),
        "sequence_ratio": round(seq_ratio, 4),
        "similarity": round(combined, 4),
        "matched_words": matched,
        "total_words": len(ref_words),
    }


def decode_wav_base64(wav_base64: str) -> Tuple[np.ndarray, int]:
    """Decode a base64 WAV audio payload into mono float32 samples in [-1, 1] and sample rate."""
    raw_b64 = wav_base64.split(",", 1)[1] if "," in wav_base64 else wav_base64
    wav_bytes = base64.b64decode(raw_b64)
    with wave.open(io.BytesIO(wav_bytes), "rb") as wf:
        n_channels = wf.getnchannels()
        sampwidth = wf.getsampwidth()
        sr = wf.getframerate()
        n_frames = wf.getnframes()
        raw = wf.readframes(n_frames)

    if sampwidth == 2:
        data = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
    elif sampwidth == 1:
        data = (np.frombuffer(raw, dtype=np.uint8).astype(np.float32) - 128.0) / 128.0
    elif sampwidth == 4:
        data = np.frombuffer(raw, dtype=np.int32).astype(np.float32) / 2147483648.0
    else:
        raise ValueError(f"Unsupported WAV sample width: {sampwidth} bytes")

    if n_channels > 1:
        data = data.reshape(-1, n_channels).mean(axis=1)

    return data, sr


def analyze_pcm_acoustics(samples: np.ndarray, sample_rate: int) -> Dict[str, Any]:
    """Compute speech fluency and articulation DSP metrics from mono float32 PCM audio."""
    total_sec = len(samples) / max(sample_rate, 1)
    if len(samples) < int(sample_rate * 0.25):
        return {
            "audio_available": False,
            "total_duration_sec": round(total_sec, 2),
            "message": "Rekaman audio terlalu pendek (< 0.25 detik).",
        }

    # Remove DC offset
    sig = samples.astype(np.float64) - float(np.mean(samples))
    peak_amp = float(np.max(np.abs(sig)))
    overall_rms = float(np.sqrt(np.mean(sig ** 2)))

    if peak_amp < 0.01:
        return {
            "audio_available": True,
            "total_duration_sec": round(total_sec, 2),
            "active_speech_sec": 0.0,
            "speech_span_sec": 0.0,
            "voice_activity_ratio": 0.0,
            "syllable_count": 0,
            "syllable_rate_sps": 0.0,
            "pause_ratio": 1.0,
            "long_pause_count": 0,
            "modulation_index": 0.0,
            "rms_level": round(overall_rms, 5),
            "signal_detected": False,
        }

    # Bandpass filter 300-3000 Hz (human speech vocal-tract band)
    nyq = sample_rate / 2.0
    low = min(300.0 / nyq, 0.45)
    high = min(3000.0 / nyq, 0.92)
    if low < high and len(sig) > 32:
        sos = butter(4, [low, high], btype="band", output="sos")
        filtered = sosfiltfilt(sos, sig)
    else:
        filtered = sig

    # Frame-level RMS energy (25 ms frame, 10 ms hop)
    hop_sec = 0.01
    win_len = max(16, int(sample_rate * 0.025))
    hop_len = max(8, int(sample_rate * hop_sec))
    n_frames = max(1, (len(filtered) - win_len) // hop_len + 1)

    rms_frames = np.empty(n_frames, dtype=np.float64)
    for i in range(n_frames):
        seg = filtered[i * hop_len : i * hop_len + win_len]
        rms_frames[i] = math.sqrt(float(np.mean(seg ** 2)) + 1e-12)

    p95 = float(np.percentile(rms_frames, 95))
    vad_thresh = max(0.012, 0.14 * p95)
    active_mask = rms_frames >= vad_thresh
    active_indices = np.where(active_mask)[0]

    active_speech_sec = float(np.sum(active_mask)) * hop_sec
    voice_activity_ratio = float(np.mean(active_mask))

    if len(active_indices) < 5:
        return {
            "audio_available": True,
            "total_duration_sec": round(total_sec, 2),
            "active_speech_sec": round(active_speech_sec, 2),
            "speech_span_sec": 0.0,
            "voice_activity_ratio": round(voice_activity_ratio, 4),
            "syllable_count": 0,
            "syllable_rate_sps": 0.0,
            "pause_ratio": 1.0,
            "long_pause_count": 0,
            "modulation_index": 0.0,
            "rms_level": round(overall_rms, 5),
            "signal_detected": False,
        }

    start_i, end_i = int(active_indices[0]), int(active_indices[-1])
    span_mask = active_mask[start_i : end_i + 1]
    speech_span_sec = len(span_mask) * hop_sec

    # Count mid-utterance abnormal hesitant pauses >= 450 ms (45 frames)
    long_pause_frames = 0
    long_pause_count = 0
    cur_silent = 0
    for is_act in span_mask:
        if not is_act:
            cur_silent += 1
        else:
            if cur_silent >= 45:
                long_pause_frames += cur_silent
                long_pause_count += 1
            cur_silent = 0
    pause_ratio = long_pause_frames / max(len(span_mask), 1)

    # Syllable-nuclei peak detection on smoothed RMS envelope (~70 ms moving average)
    kernel_size = min(7, len(rms_frames))
    smooth_env = np.convolve(rms_frames, np.ones(kernel_size) / kernel_size, mode="same")
    env_max = float(np.max(smooth_env)) + 1e-9
    norm_env = smooth_env / env_max

    peaks, _ = find_peaks(
        norm_env[start_i : end_i + 1],
        distance=max(1, int(0.13 / hop_sec)),  # >= 130 ms between syllable peaks
        prominence=0.10,
        height=0.16,
    )
    syllable_count = int(len(peaks))
    syllable_rate_sps = syllable_count / max(active_speech_sec, 0.5)

    # Envelope modulation index inside active speech (distinguishes flat/slurred vs crisp syllables)
    active_rms = rms_frames[active_mask]
    p90_act = float(np.percentile(active_rms, 90))
    p20_act = float(np.percentile(active_rms, 20))
    modulation_index = (p90_act - p20_act) / (p90_act + 1e-9)

    return {
        "audio_available": True,
        "signal_detected": True,
        "total_duration_sec": round(total_sec, 2),
        "active_speech_sec": round(active_speech_sec, 2),
        "speech_span_sec": round(speech_span_sec, 2),
        "voice_activity_ratio": round(voice_activity_ratio, 4),
        "syllable_count": syllable_count,
        "syllable_rate_sps": round(syllable_rate_sps, 2),
        "pause_ratio": round(pause_ratio, 4),
        "long_pause_count": long_pause_count,
        "modulation_index": round(modulation_index, 4),
        "rms_level": round(overall_rms, 5),
    }


def evaluate_speech_test(
    language: str = "id",
    wav_base64: Optional[str] = None,
    transcript: Optional[str] = None,
    companion_slurred: Optional[bool] = None,
    reference_phrase: Optional[str] = None,
) -> Dict[str, Any]:
    """Run full Speech screening combining WAV DSP, transcript matching, and optional companion check."""
    ref = reference_phrase or get_reference_phrase(language)

    transcript_res = (
        compute_transcript_similarity(ref, transcript)
        if transcript and transcript.strip()
        else {"provided": False, "similarity": None, "word_recall": None, "matched_words": 0, "total_words": len(_normalize_words(ref))}
    )

    acoustic_res: Dict[str, Any] = {"audio_available": False}
    if wav_base64:
        try:
            samples, sr = decode_wav_base64(wav_base64)
            acoustic_res = analyze_pcm_acoustics(samples, sr)
        except Exception as exc:
            acoustic_res = {"audio_available": False, "error": str(exc)}

    reasons: List[str] = []
    flag = False

    # 1. Companion / self clinical observation
    if companion_slurred is True:
        flag = True
        reasons.append("Dilaporkan adanya bicara pelo, tidak jelas, atau kesulitan merangkai kata.")

    # 2. Transcript accuracy check (Aphasia / Paraphasia indicator)
    if transcript_res.get("provided"):
        sim = float(transcript_res["similarity"])
        if sim < 0.55:
            flag = True
            reasons.append(
                f"Akurasi pengulangan kalimat rendah ({sim * 100:.0f}% — {transcript_res['matched_words']}/{transcript_res['total_words']} kata cocok)."
            )

    # 3. Acoustic DSP fluency check (Dysarthria indicator)
    if acoustic_res.get("audio_available"):
        if not acoustic_res.get("signal_detected", False) or acoustic_res.get("active_speech_sec", 0.0) < 0.85:
            flag = True
            reasons.append(
                f"Aktivitas suara sangat minim ({acoustic_res.get('active_speech_sec', 0.0):.1f} dtk) — indikasi kesulitan berbicara atau mikrofon tidak menangkap suara."
            )
        else:
            syl_rate = float(acoustic_res["syllable_rate_sps"])
            pause_ratio = float(acoustic_res["pause_ratio"])
            long_pauses = int(acoustic_res["long_pause_count"])
            mod_idx = float(acoustic_res["modulation_index"])

            if syl_rate < 1.35 and pause_ratio > 0.30:
                flag = True
                reasons.append(
                    f"Tempo bicara sangat lambat ({syl_rate:.2f} suku kata/dtk) disertai jeda panjang ({pause_ratio * 100:.0f}%)."
                )
            elif pause_ratio > 0.48 and long_pauses >= 2:
                flag = True
                reasons.append(
                    f"Terdeteksi {long_pauses} jeda ragu/terputus di tengah kalimat (rasio jeda {pause_ratio * 100:.0f}%)."
                )
            elif mod_idx < 0.16 and syl_rate < 1.8:
                flag = True
                reasons.append(
                    f"Artikulasi akustik tampak datar/kurang jelas (indeks modulasi {mod_idx:.2f})."
                )

    has_any_input = (
        acoustic_res.get("audio_available", False)
        or transcript_res.get("provided", False)
        or companion_slurred is not None
    )

    if not has_any_input:
        status = "TIDAK_TERUKUR"
        summary = "Tidak ada audio, transkrip, maupun observasi bicara yang masuk."
    elif flag:
        status = "PERLU_PEMERIKSAAN"
        summary = " ".join(reasons)
    else:
        status = "NORMAL_VISUAL_AKUSTIK"
        parts = []
        if transcript_res.get("provided"):
            parts.append(f"kecocokan kalimat {transcript_res['similarity'] * 100:.0f}%")
        if acoustic_res.get("audio_available") and acoustic_res.get("signal_detected"):
            parts.append(f"tempo {acoustic_res['syllable_rate_sps']:.1f} suku kata/dtk")
        detail = f" ({', '.join(parts)})" if parts else ""
        summary = f"Tidak terdeteksi gangguan bicara mencolok{detail}."

    return {
        "step": "S",
        "completed": has_any_input,
        "flag": flag,
        "status": status,
        "summary": summary,
        "reference_phrase": ref,
        "language": language,
        "reasons": reasons,
        "transcript_analysis": transcript_res,
        "acoustic_analysis": acoustic_res,
        "companion_slurred": companion_slurred,
    }
