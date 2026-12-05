"""C.A.U.T.I.O.N. Cancer Warning Signs Screening & Interactive Knowledge Quiz Engine.

Implements the internationally recognized American Cancer Society (ACS) 7 Warning Signs
of Cancer acronym (C-A-U-T-I-O-N) in two complementary modes:
  1. Symptom Self-Screening Quiz (7 structured C.A.U.T.I.O.N. warning-sign questions)
  2. Cancer Awareness Knowledge Quiz (7 interactive multiple-choice questions + instant rationale)

CLINICAL SAFETY DISCLAIMER:
Educational & early-awareness screening ONLY — NOT a cancer diagnosis.
"""

from __future__ import annotations

from typing import Any, Dict, List, Optional

CAUTION_DISCLAIMER = (
    "DISCLAIMER: Kuis C.A.U.T.I.O.N. ini adalah alat edukasi dan skrining kewaspadaan dini, "
    "BUKAN alat diagnosis kanker. Gejala pada daftar ini sering disebabkan kondisi non-kanker, "
    "namun gejala yang menetap >2 minggu tetap perlu diperiksakan ke dokter."
)

CAUTION_SCREENING_ITEMS: List[Dict[str, Any]] = [
    {
        "code": "C",
        "acronym": "Change in bowel or bladder habits",
        "title": "Perubahan Pola BAB atau BAK",
        "question": "Apakah Anda mengalami sembelit, diare, perubahan bentuk feses, atau keluhan BAK yang menetap tanpa sebab jelas?",
        "specialist": "Dokter Penyakit Dalam / Gastroenterologi / Urologi",
        "red_flag_tip": "Perubahan pola BAB/BAK yang menetap lebih dari 2–3 minggu perlu evaluasi medis.",
    },
    {
        "code": "A",
        "acronym": "A sore that does not heal",
        "title": "Luka atau Sariawan Tidak Kunjung Sembuh",
        "question": "Apakah ada luka di kulit, mulut, atau sariawan yang tidak membaik setelah lebih dari 2–3 minggu?",
        "specialist": "Dokter Umum / Sp.DVE (Kulit) / Dokter Gigi Mulut",
        "red_flag_tip": "Luka kronis yang mudah berdarah atau tidak menutup memerlukan pemeriksaan langsung.",
    },
    {
        "code": "U",
        "acronym": "Unusual bleeding or discharge",
        "title": "Perdarahan atau Cairan Tidak Wajar",
        "question": "Apakah Anda mengalami batuk darah, darah pada feses/urin, atau perdarahan/cairan abnormal lainnya?",
        "specialist": "Dokter Penyakit Dalam / IGD (jika perdarahan banyak)",
        "red_flag_tip": "Perdarahan spontan tanpa cedera merupakan tanda prioritas untuk segera diperiksa dokter.",
    },
    {
        "code": "T",
        "acronym": "Thickening or lump",
        "title": "Penebalan atau Benjolan di Tubuh",
        "question": "Apakah Anda meraba benjolan baru atau penebalan di payudara, leher, ketiak, selangkangan, atau bagian tubuh lain?",
        "specialist": "Dokter Bedah Onkologi / Penyakit Dalam",
        "red_flag_tip": "Benjolan keras, membesar, atau menetap perlu pemeriksaan USG/klinis oleh dokter.",
    },
    {
        "code": "I",
        "acronym": "Indigestion or difficulty swallowing",
        "title": "Gangguan Pencernaan / Sulit Menelan",
        "question": "Apakah Anda sering merasa nyeri ulu hati menetap, cepat kenyang, atau sulit/nyeri saat menelan makanan?",
        "specialist": "Dokter Penyakit Dalam / Gastroenterologi",
        "red_flag_tip": "Kesulitan menelan (disfagia) atau gangguan lambung berkepanjangan perlu evaluasi endoskopi/dokter.",
    },
    {
        "code": "O",
        "acronym": "Obvious change in a wart or mole",
        "title": "Perubahan Jelas pada Tahi Lalat / Kutil",
        "question": "Apakah ada tahi lalat atau kutil yang berubah ukuran, warna, bentuk asimetris, gatal, atau mudah berdarah?",
        "specialist": "Dokter Spesialis Kulit (Sp.DVE/Sp.KK) + Skrining Kamera ABCDE",
        "red_flag_tip": "Gunakan fitur Kamera Melanoma ABCDE Medifirst dan periksakan ke dokter kulit.",
    },
    {
        "code": "N",
        "acronym": "Nagging cough or hoarseness",
        "title": "Batuk Menetap atau Suara Serak Lama",
        "question": "Apakah Anda mengalami batuk kronis lebih dari 3 minggu atau suara serak yang tidak kunjung pulih?",
        "specialist": "Dokter Paru (Sp.P) / THT-KL",
        "red_flag_tip": "Batuk menetap >3 minggu atau suara serak berkepanjangan perlu foto toraks/evaluasi dokter.",
    },
]

CAUTION_KNOWLEDGE_QUIZ: List[Dict[str, Any]] = [
    {
        "id": "q_c",
        "code": "C",
        "question": "Huruf 'C' pada akronim C.A.U.T.I.O.N. tanda bahaya kanker merujuk pada apa?",
        "options": [
            "Change in bowel or bladder habits (Perubahan pola BAB/BAK yang menetap)",
            "Cold hands and feet (Tangan dan kaki dingin sementara)",
            "Chronic craving for sweets (Keinginan makan manis)",
        ],
        "correct_index": 0,
        "explanation": "C berarti 'Change in bowel or bladder habits' — perubahan pola BAB/BAK yang menetap >2 minggu perlu diperiksakan ke dokter.",
    },
    {
        "id": "q_a",
        "code": "A",
        "question": "Kapan sebuah luka kulit atau sariawan (huruf 'A') perlu dicurigai dan diperiksakan ke dokter?",
        "options": [
            "Jika baru muncul 2 hari setelah tergigit",
            "Jika tidak kunjung sembuh setelah lebih dari 2–3 minggu",
            "Hanya jika warnanya merah muda terang",
        ],
        "correct_index": 1,
        "explanation": "A berarti 'A sore that does not heal'. Luka atau sariawan yang tidak sembuh >2–3 minggu membutuhkan evaluasi medis.",
    },
    {
        "id": "q_u",
        "code": "U",
        "question": "Manakah contoh gejala yang termasuk huruf 'U' (Unusual bleeding or discharge)?",
        "options": [
            "Mimisan ringan sekali akibat udara kering",
            "Darah pada feses/urin, batuk darah, atau perdarahan tidak wajar di luar siklus normal",
            "Keringat berlebih setelah berlari 5 km",
        ],
        "correct_index": 1,
        "explanation": "U berarti perdarahan atau cairan abnormal yang keluar spontan tanpa penyebab jelas dan harus segera dievaluasi dokter.",
    },
    {
        "id": "q_t",
        "code": "T",
        "question": "Apa langkah paling tepat jika menemukan benjolan atau penebalan baru (huruf 'T') di payudara, leher, atau ketiak?",
        "options": [
            "Dipijat keras setiap hari agar mengecil sendiri",
            "Diabaikan selama tidak terasa nyeri",
            "Dicatat ukuran/lokasinya dan segera diperiksakan ke dokter meski tidak nyeri",
        ],
        "correct_index": 2,
        "explanation": "Banyak benjolan tahap awal tidak menimbulkan nyeri. Pemeriksaan klinis dini (SADARI/dokter) sangat menentukan keberhasilan terapi.",
    },
    {
        "id": "q_i",
        "code": "I",
        "question": "Huruf 'I' pada C.A.U.T.I.O.N. mengingatkan kita untuk mewaspadai gejala apa?",
        "options": [
            "Indigestion or difficulty swallowing (Gangguan cerna menetap atau sulit menelan)",
            "Insomnia satu malam sebelum ujian",
            "Iritasi ringan akibat debu ruangan",
        ],
        "correct_index": 0,
        "explanation": "I adalah 'Indigestion or difficulty swallowing' — kesulitan menelan atau keluhan lambung menetap memerlukan pemeriksaan dokter.",
    },
    {
        "id": "q_o",
        "code": "O",
        "question": "Kriteria visual apa yang digunakan untuk memeriksa huruf 'O' (Obvious change in a wart or mole)?",
        "options": [
            "Metode R.I.C.E. (Rest, Ice, Compression, Elevation)",
            "Kriteria Melanoma A-B-C-D-E (Asymmetry, Border, Color, Diameter ≥6mm, Evolving)",
            "Skor Glasgow Coma Scale",
        ],
        "correct_index": 1,
        "explanation": "Perubahan tahi lalat dievaluasi dengan kriteria ABCDE (Asimetri, Tepi, Warna, Diameter ≥6 mm, dan Perubahan/Evolving).",
    },
    {
        "id": "q_n",
        "code": "N",
        "question": "Apa arti huruf 'N' (Nagging cough or hoarseness) pada deteksi dini kanker?",
        "options": [
            "Batuk kronis menetap >3 minggu atau suara serak berkepanjangan",
            "Bersin 2 kali saat terkena debu pagi hari",
            "Mengantuk setelah makan siang",
        ],
        "correct_index": 0,
        "explanation": "N berarti batuk membandel (>3 minggu) atau suara serak yang tidak membaik — perlu diperiksakan ke dokter paru/THT.",
    },
]


def get_caution_quiz_catalog() -> Dict[str, Any]:
    """Return both the 7 C.A.U.T.I.O.N. screening prompts and 7 knowledge quiz questions."""
    public_knowledge = [
        {
            "id": q["id"],
            "code": q["code"],
            "question": q["question"],
            "options": q["options"],
        }
        for q in CAUTION_KNOWLEDGE_QUIZ
    ]
    return {
        "screening_items": CAUTION_SCREENING_ITEMS,
        "knowledge_questions": public_knowledge,
        "disclaimer": CAUTION_DISCLAIMER,
    }


def evaluate_caution_screening(
    responses: Dict[str, int],
    age: Optional[float] = None,
    family_cancer_history: bool = False,
) -> Dict[str, Any]:
    """Evaluate 7 C.A.U.T.I.O.N. symptom responses (0=none, 1=mild/recent, 2=persistent >2w)."""
    item_by_code = {item["code"]: item for item in CAUTION_SCREENING_ITEMS}
    flagged_items: List[Dict[str, Any]] = []
    persistent_letters: List[str] = []
    mild_letters: List[str] = []
    raw_points = 0

    for code in ["C", "A", "U", "T", "I", "O", "N"]:
        level = int(responses.get(code, 0))
        level = max(0, min(2, level))
        if level == 0:
            continue
        item = item_by_code[code]
        weight = 22 if level == 2 else 10
        # Unusual bleeding (U) and lump (T) carry extra priority weight
        if code in ("U", "T") and level == 2:
            weight += 8
        raw_points += weight
        if level == 2:
            persistent_letters.append(code)
        else:
            mild_letters.append(code)
        flagged_items.append(
            {
                "code": code,
                "title": item["title"],
                "severity": "PERSISTENT" if level == 2 else "MILD_RECENT",
                "specialist": item["specialist"],
                "guidance": item["red_flag_tip"],
            }
        )

    if family_cancer_history and flagged_items:
        raw_points += 10
    if age is not None and age >= 50 and flagged_items:
        raw_points += 6

    symptom_score = min(100, raw_points)
    all_flagged = persistent_letters + mild_letters
    recommend_melanoma = "O" in all_flagged

    if len(persistent_letters) >= 2 or ("U" in persistent_letters) or ("T" in persistent_letters) or symptom_score >= 45:
        triage_level = "HIGH_PRIORITY_ONCOLOGY_SCREENING"
        headline = "PRIORITAS EVALUASI MEDIS SEGERA (Tanda C.A.U.T.I.O.N. Menetap)"
        recommended_action = (
            "Anda melaporkan tanda peringatan C.A.U.T.I.O.N. yang menetap atau berprioritas tinggi. "
            "Segera jadwalkan konsultasi dokter/spesialis untuk pemeriksaan penunjang yang tepat."
        )
    elif len(all_flagged) >= 1:
        triage_level = "MODERATE_DOCTOR_CHECK"
        headline = "DISARANKAN KONSULTASI DOKTER & PEMANTAUAN GEJALA"
        recommended_action = (
            "Terdapat gejala ringan/baru pada skrining C.A.U.T.I.O.N. Pantau selama 1–2 minggu; "
            "jika tidak membaik atau memburuk, segera periksakan ke dokter."
        )
    else:
        triage_level = "LOW_ROUTINE_AWARENESS"
        headline = "TIDAK ADA TANDA C.A.U.T.I.O.N. DILAPORKAN SAAT INI"
        recommended_action = (
            "Pertahankan pola hidup sehat, hindari rokok, lindungi kulit dari paparan UV berlebih, "
            "dan lakukan skrining kesehatan berkala sesuai usia."
        )

    return {
        "mode": "screening",
        "symptom_score": symptom_score,
        "triage_level": triage_level,
        "headline": headline,
        "recommended_action": recommended_action,
        "flagged_count": len(all_flagged),
        "flagged_letters": all_flagged,
        "persistent_letters": persistent_letters,
        "recommend_melanoma_scan": recommend_melanoma,
        "flagged_details": flagged_items,
        "disclaimer": CAUTION_DISCLAIMER,
    }


def evaluate_caution_knowledge_quiz(answers: Dict[str, int]) -> Dict[str, Any]:
    """Grade the 7-question C.A.U.T.I.O.N. awareness knowledge quiz."""
    correct_count = 0
    breakdown: List[Dict[str, Any]] = []

    for q in CAUTION_KNOWLEDGE_QUIZ:
        qid = q["id"]
        chosen = answers.get(qid)
        is_correct = chosen is not None and int(chosen) == int(q["correct_index"])
        if is_correct:
            correct_count += 1
        breakdown.append(
            {
                "id": qid,
                "code": q["code"],
                "question": q["question"],
                "chosen_index": chosen,
                "correct_index": q["correct_index"],
                "correct_option": q["options"][q["correct_index"]],
                "is_correct": is_correct,
                "explanation": q["explanation"],
            }
        )

    total = len(CAUTION_KNOWLEDGE_QUIZ)
    score_pct = int(round((correct_count / max(1, total)) * 100))
    if score_pct >= 85:
        badge = "Juara Kewaspadaan Kanker C.A.U.T.I.O.N. ⭐"
    elif score_pct >= 60:
        badge = "Pemahaman Cukup Baik — Terus Tingkatkan"
    else:
        badge = "Perlu Review Tanda Bahaya C.A.U.T.I.O.N."

    return {
        "mode": "knowledge",
        "correct_count": correct_count,
        "total_questions": total,
        "score_pct": score_pct,
        "badge": badge,
        "breakdown": breakdown,
        "disclaimer": CAUTION_DISCLAIMER,
    }
