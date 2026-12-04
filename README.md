# Hackvidia Arkavidia 11.0 — AI Emergency Response Prototype

Prototype AI untuk tahap Preliminary Hackvidia 11.0 yang mengimplementasikan dua modul AI utama + mesin keputusan keselamatan klinis (*Safety-by-Design*):

1. **AI-Assisted B.E.F.A.S.T. Visual Screening** (`ai_service/befast.py`)
   - **MediaPipe FaceLandmarker + PoseLandmarker** + **OpenCV**
   - Mengukur asimetri wajah (*head-roll compensated* pada sudut mulut & bukaan mata) serta perbedaan ketinggian lengan (*arm drift*).
   - Pemeriksaan kualitas pencahayaan & posisi kepala.
2. **Personalized Wearable Anomaly Detection** (`ai_service/wearable_anomaly.py`)
   - **Scikit-learn IsolationForest** + baseline personal + *context-aware false-alarm filter* (menekan alarm palsu saat olahraga intens & kualitas sinyal sensor rendah).
   - Dilengkapi 5 skenario data sintetis + metrik evaluasi (Sensitivity/Recall, Specificity, Precision, FPR, FNR, F1-Score).
3. **Clinical Safety & Hybrid Emergency Decision Engine** (`ai_service/decision_engine.py`)
   - Tidak pernah mengklaim diagnosis klinis atau "bebas stroke".
   - Tombol **Manual SOS** selalu tersedia tanpa menunggu hasil AI, lengkap dengan simulasi dispatch responder terverifikasi (<1 km), SMS fallback, dan akses **PSC 119**.

## Cara Menjalankan

```powershell
# 1. Aktifkan virtual environment
.\.venv\Scripts\Activate.ps1

# 2. Jalankan server lokal FastAPI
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
