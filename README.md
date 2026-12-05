# Hackvidia Arkavidia 11.0 — AI Emergency Response Prototype

Prototype AI untuk tahap Preliminary Hackvidia 11.0 yang mengimplementasikan **rangkaian tes skrining B.E.F.A.S.T. berurutan (B → E → F → A → S → T)**, pemantauan anomali smartwatch, dan mesin keputusan keselamatan klinis (*Safety-by-Design*):

1. **Full Sequential AI B.E.F.A.S.T. Screening** (`ai_service/befast.py`, `ai_service/befast_session.py`, `ai_service/speech_analyzer.py`)
   - **B — Balance (5 dtk):** MediaPipe `PoseLandmarker` mengukur goyangan lateral (*sway*) dan kemiringan bahu persisten.
   - **E — Eyes (6 dtk):** MediaPipe `FaceLandmarker` (478 landmark termasuk iris 468–477) melacak lirikan mata (*Left → Center → Right*) untuk *conjugate gaze* & ptosis kelopak mata.
   - **F — Face (5 dtk):** Perbandingan 2 fase (**Netral → Senyum Lebar**) dengan kompensasi kemiringan kepala (*head-roll*) + **52 Neural Face Blendshapes** (`mouthSmileLeft/Right`).
   - **A — Arms (5–10 dtk):** Uji **Pronator Drift** berbasis regresi tren ketinggian lengan kiri vs kanan sepanjang waktu + grafik drift.
   - **S — Speech (6 dtk):** Rekaman WAV 16 kHz + analisis DSP Python (`numpy` + `scipy.signal`: laju suku kata, rasio jeda, indeks modulasi artikulasi) + akurasi pengulangan kalimat (ID/EN).
   - **T — Time & Final Report:** Laporan akhir lengkap (Scorecard B/E/F/A/S, kalkulator **Golden Window 4,5 jam**, bukti visual overlay, ringkasan siap salin untuk PSC 119 / IGD, ekspor JSON, dan eskalasi SOS 1-klik).
2. **Personalized Wearable Anomaly Detection** (`ai_service/wearable_anomaly.py`)
   - **Scikit-learn IsolationForest** + baseline personal + *context-aware false-alarm filter* (menekan alarm palsu saat olahraga intens & kualitas sinyal sensor rendah).
   - 5 skenario data sintetis + metrik evaluasi (Sensitivity/Recall, Specificity, Precision, FPR, FNR, F1-Score).
3. **Dual-AI Engines (Self-Trainable di Google Colab / Laptop)**
   - **AI #1 — Disease & Acute Symptom Analytics** (`ai_service/disease_analytics.py`, `POST /api/ai/disease-analytics`): Risiko Stroke, Kardiovaskular, Krisis Hipertensi, dan Classifier B.E.F.A.S.T. berbasis `.joblib` yang dapat dilatih sendiri.
   - **AI #2 — Overall Patient Condition & Medical-History Fusion** (`ai_service/holistic_condition.py`, `POST /api/ai/holistic-assessment`): Menggabungkan hasil AI #1 + vital sign + **riwayat medis, obat rutin (antikoagulan, beta-blocker, insulin), dan alergi** untuk menghasilkan triase holistik yang *explainable* dan peringatan klinis khusus IGD/PSC 119.
   - **Tutorial & Google Colab Gratis:** Lihat [docs/AI_TRAINING_TUTORIAL.md](docs/AI_TRAINING_TUTORIAL.md) atau buka langsung notebook Colab:
     `https://colab.research.google.com/github/Dokyaroky/hackvidia-ai-emergency/blob/main/notebooks/Hackvidia_Dual_AI_Training_Colab.ipynb`
4. **Clinical Safety & Hybrid Emergency Decision Engine** (`ai_service/decision_engine.py`)
   - Tidak pernah mengklaim diagnosis klinis atau "bebas stroke".
   - Tombol **Manual SOS** selalu tersedia kapan saja tanpa menunggu tes selesai, lengkap dengan simulasi dispatch responder terverifikasi (<1 km), SMS fallback, dan akses **PSC 119**.

## Cara Menjalankan (Lokal)

```powershell
# 1. Buat & aktifkan virtual environment
python -m venv .venv
.\.venv\Scripts\Activate.ps1

# 2. Install dependensi
pip install -r requirements.txt

# 3. Jalankan server FastAPI
uvicorn main:app --reload --port 8000
```

Buka browser di **http://127.0.0.1:8000** untuk demonstrasi interaktif (siap direkam untuk video Hackvidia ≤ 5 menit).

## Menjalankan dengan Docker

```bash
docker compose up --build
```

Atau tanpa Docker Compose:

```bash
docker build -t hackvidia-ai-emergency .
docker run -p 8000:8000 hackvidia-ai-emergency
```

Model MediaPipe otomatis diunduh saat proses `docker build` sehingga container siap digunakan secara instan.

## Menjalankan Pengujian Otomatis

```powershell
.\.venv\Scripts\python.exe -m pytest -v
```

## Disclaimer Klinis
Prototype ini menggunakan data sintetis dan relawan simulasi untuk pengujian teknis. Sistem AI berfungsi sebagai alat bantu skrining awal dan pemantauan risiko, **bukan alat diagnosis medis**.
