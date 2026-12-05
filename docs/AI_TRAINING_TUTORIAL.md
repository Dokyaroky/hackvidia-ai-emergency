# Tutorial Lengkap: Cara Melatih Sendiri Dual-AI (Google Colab & Lokal) + Sumber Dataset

Panduan ini menjelaskan cara kerja arsitektur Vision AI & Dual-AI di proyek **Hackvidia 11.0**, di mana mendapatkan dataset gambar & medis yang legal, cara melatih model sendiri di **Google Colab (Gratis)**, hingga cara memasukkannya ke aplikasi mobile/backend dan hosting secara gratis.

---

## 1. Apakah Vision AI Sudah Bawaan MediaPipe atau Dibuat dari Nol?

Arsitektur Vision AI kita menggunakan pola **2-Stage Transfer Learning (Feature Extraction + Custom Clinical AI)** — standar terbaik untuk aplikasi medis yang ringan di HP dan sesuai privasi UU PDP:

| Tahap | Siapa yang Membuat? | Tugasnya |
| :--- | :--- | :--- |
| **Stage 1: Backbone Deteksi Landmark** | **Google MediaPipe (Pre-trained)** | `FaceLandmarker` mendeteksi **478 titik wajah + pusat iris (468–477) + 52 neural blendshapes** (`mouthSmileLeft/Right`, `eyeBlinkLeft/Right`). `PoseLandmarker` mendeteksi **33 titik tubuh** (bahu, siku, pergelangan). Anda **tidak** perlu melatih detektor wajah/tubuh dari nol. |
| **Stage 2: Custom Clinical AI & Classifier** | **Kita Bangun & Anda Latih Sendiri!** | Menghitung metrik neurologis (*head-roll-compensated mouth droop*, *Neutral → Smile delta*, *conjugate iris gaze*, *8-detik pronator arm drift*, *SciPy speech DSP*) **+ melatih model klasifikasi ML (`befast_classifier.joblib`)** dari fitur numerik tersebut! |

### Mengapa ini JAUH lebih baik daripada melatih CNN dari nol pada foto wajah mentah?
1. **Butuh data jauh lebih sedikit:** Ratusan sampel fitur sudah cukup (CNN dari nol butuh puluhan ribu foto klinis stroke).
2. **Bebas bias warna kulit / background / pencahayaan:** MediaPipe menormalisasi wajah menjadi koordinat geometri.
3. **Aman Privasi (UU No. 27/2022 UU PDP):** Saat melatih model, hanya angka koordinat/rasio (CSV) yang disimpan — bukan foto wajah pasien mentah.
4. **Explainable AI:** Juri dan dokter dapat melihat angka penyebab risiko secara transparan.

---

## 2. Di Mana Mendapatkan Dataset Gambar & Medis (Gratis & Legal)?

### A. Untuk Gambar Wajah / Asimetri (AI #1 — B.E.F.A.S.T. Vision)
> **Catatan Penting untuk Juri Hackvidia:** Dataset publik foto pasien *stroke akut* sangat terbatas karena privasi medis. Gunakan dataset **facial palsy / Bell's palsy** atau **relawan simulasi** sebagai *proxy* untuk melatih deteksi asimetri wajah, dan **jelaskan secara jujur di proposal** bahwa validasi klinis stroke membutuhkan kolaborasi rumah sakit.

1. **Kaggle Facial Palsy / Stroke Face Datasets:**
   - Cari di [kaggle.com/datasets](https://www.kaggle.com/datasets) dengan kata kunci: `"facial palsy"`, `"bell's palsy"`, atau `"stroke face"`.
   - Pisahkan menjadi 2 folder ZIP: `normal.zip` (wajah simetris) dan `asymmetric.zip` (wajah asimetris/droop).
2. **MEEI Facial Palsy Database (Massachusetts Eye & Ear):**
   - Standar riset akademik untuk ekspresi *facial palsy* (tersedia dengan permohonan riset/akademik gratis).
3. **YouTube Facial Palsy (YFP) Dataset:**
   - Dataset akademik klip video kelumpuhan saraf wajah.
4. **Rekaman Relawan Tim Sendiri (Dengan Persetujuan):**
   - Ambil foto/video anggota tim yang tersenyum normal (`normal/`) vs mensimulasikan senyum satu sisi atau menurunkan satu lengan (`asymmetric/`).
   - Jalankan `python -m ml_training.record_befast_dataset --normal-dir ... --asymmetric-dir ...` (atau Step 3 di Google Colab) agar MediaPipe langsung mengubah foto menjadi angka di `befast_features.csv`!

### B. Untuk Analitik Risiko Penyakit (AI #1) & Kondisi Keseluruhan (AI #2)
1. **Stroke Prediction Dataset (Kaggle):**
   - Cari `"Stroke Prediction Dataset"` (`healthcare-dataset-stroke-data.csv`, ~5.110 pasien: usia, hipertensi, penyakit jantung, glukosa rata-rata, BMI, status merokok).
   - Script kita (`ml_training/dataset_schemas.py`) **otomatis membaca format kolom asli Kaggle**!
2. **Heart Disease Dataset (UCI / Kaggle):**
   - Cari `"Heart Failure Prediction"` atau `"Heart Disease UCI"` (`heart.csv`).
   - Script kita juga **otomatis mengenali format kolom asli UCI/Kaggle**!
3. **CDC BRFSS (Public Domain):** [cdc.gov/brfss](https://www.cdc.gov/brfss/) (250.000+ responden faktor risiko hipertensi, diabetes, jantung, stroke).
4. **PhysioNet:** [physionet.org](https://physionet.org/) (sinyal ECG/PPG untuk pengembangan lanjutan AI wearable).

---

## 3. Cara Melatih Sendiri di Google Colab (Gratis — 5 Menit!)

### Cara Tercepat (1-Klik dari GitHub)
1. Buka link ini di browser:
   **https://colab.research.google.com/github/Dokyaroky/hackvidia-ai-emergency/blob/main/notebooks/Hackvidia_Dual_AI_Training_Colab.ipynb**
   *(Atau buka [colab.research.google.com](https://colab.research.google.com) → **File → Upload notebook** → pilih `notebooks/Hackvidia_Dual_AI_Training_Colab.ipynb`.)*
2. Jalankan **Step 1** untuk meng-clone repo dan menginstal pustaka (`mediapipe`, `scikit-learn`, `scipy`, dll.).
3. *(Opsional)* Di **Step 2**, ubah `UPLOAD_KAGGLE_CSVS = True` jika Anda ingin mengunggah `healthcare-dataset-stroke-data.csv` dan `heart.csv` dari Kaggle. Jika dibiarkan `False`, Colab akan memakai data bootstrap sintetis.
4. *(Opsional)* Di **Step 3**, ubah `EXTRACT_FROM_IMAGES = True` lalu unggah `normal.zip` dan `asymmetric.zip` untuk mengekstrak fitur landmark MediaPipe dari gambar Anda sendiri!
5. Jalankan **Step 4** (Melatih **AI #1**: Stroke, Cardiac, B.E.F.A.S.T. Classifier) dan **Step 5** (Melatih **AI #2**: Holistic Patient Condition + Medical History).
6. Jalankan **Step 6** untuk menampilkan grafik **Feature Importance** & **Confusion Matrix 4×4** (klik kanan → *Save Image* untuk dimasukkan ke Proposal Hackvidia!).
7. Jalankan **Step 8** untuk mengunduh **`hackvidia_trained_models.zip`**.

### Memasang Model Hasil Training ke Backend Anda
1. Ekstrak isi `hackvidia_trained_models.zip` ke dalam folder `models/trained/` di proyek Anda:
   - `models/trained/stroke_risk_model.joblib`
   - `models/trained/cardiac_risk_model.joblib`
   - `models/trained/befast_classifier.joblib`
   - `models/trained/holistic_condition_model.joblib`
   - `models/trained/metrics_disease_ai.json`
   - `models/trained/metrics_holistic_ai.json`
2. Panggil endpoint hot-reload (atau restart server):
   ```powershell
   Invoke-RestMethod -Method Post http://127.0.0.1:8000/api/ai/models/reload
   ```
3. Cek status model aktif & metriknya di `http://127.0.0.1:8000/api/ai/models`!

---

## 4. Cara Melatih Secara Lokal di Laptop (Tanpa Colab)

```powershell
# 1. Latih AI #1 (gunakan --bootstrap untuk demo cepat, atau --stroke-csv / --heart-csv / --befast-csv untuk data asli)
.\.venv\Scripts\python.exe -m ml_training.train_disease_ai --bootstrap

# 2. Latih AI #2 (Holistic Condition + Medical History Fusion)
.\.venv\Scripts\python.exe -m ml_training.train_holistic_ai --bootstrap

# 3. Verifikasi seluruh sistem AI
.\.venv\Scripts\python.exe -m pytest -v
```

---

## 5. Cara Hosting Gratis (\$0/Bulan) untuk Aplikasi Mobile Anda

1. **Backend FastAPI + Dual-AI → Hugging Face Spaces (Docker SDK — GRATIS 2 vCPU, 16 GB RAM!)**
   - Buat Space baru di [huggingface.co/new-space](https://huggingface.co/new-space) → pilih **SDK: Docker (Blank)**.
   - Hubungkan repo `Dokyaroky/hackvidia-ai-emergency` (Dockerfile kita sudah otomatis memakai `PORT=7860`, pre-download MediaPipe, dan melatih bootstrap model saat build!).
   - Anda langsung mendapat URL HTTPS publik (`https://<user>-<space>.hf.space`) yang siap dipanggil oleh aplikasi mobile!
   - *(Hindari Render Free 512 MB RAM karena MediaPipe + OpenCV membutuhkan ~600–900 MB RAM.)*
2. **Database Medis + PostGIS (Radius 1 km) + Auth → Supabase Free Tier (\$0/bulan)**
   - 500 MB PostgreSQL + PostGIS, 50.000 MAU Auth, Realtime WebSocket, Row-Level Security (enkripsi & kontrol akses UU PDP).
3. **Notifikasi Darurat SOS → Firebase Cloud Messaging / FCM (\$0/bulan selamanya)**
   - Push notification tak terbatas ke Android & iOS.
4. **Upgrade Murah untuk Pilot Kampus (\$0 – \$12/bulan):**
   - **Oracle Cloud Always Free ARM VM** (4 OCPU, 24 GB RAM = **\$0/bulan** tanpa cold-start), atau **Google Cloud Run** region Jakarta (`asia-southeast2`, **\$0–\$10/bulan**).
