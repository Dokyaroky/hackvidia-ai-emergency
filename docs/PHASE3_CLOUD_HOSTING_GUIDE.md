# Phase 3: \$0/Month Production Cloud Hosting & Database Deployment Guide

This guide deploys **Medifirst** (both the **16-screen Flutter Mobile App** AND the **FastAPI Dual-AI + MediaPipe + SciPy + IsolationForest Backend**) onto free-tier HTTPS infrastructure so **Camera B.E.F.A.S.T., 16 kHz WAV Microphone, Cross-Device Real-Time SOS Alarm, and OS Push Notifications** work on *any* phone or laptop worldwide.

---

## Monthly Cost Breakdown (`$0 / month`)

| Component | Recommended Free Tier | Why It Fits Medifirst |
| :--- | :--- | :--- |
| **Flutter Web + Dual-AI Backend** | **Hugging Face Spaces (Docker SDK)** — Free **2 vCPU / 16 GB RAM**, HTTPS | MediaPipe + OpenCV + Scikit-learn uses ~650–900 MB RAM (exceeds Render's 512 MB free tier). HF Spaces gives **16 GB RAM free** + automatic HTTPS! |
| **Database + 1 km Geo-Query + Auth** | **Supabase Free Tier** (500 MB PostgreSQL + PostGIS + Auth + RLS) | Native `ST_DWithin` 1 km responder matching + UU PDP Row-Level Security policies (`supabase/migrations/001_medifirst_core_schema.sql`). |
| **Push Notifications (Mobile APK)** | **Firebase Cloud Messaging (FCM)** — Free Unlimited | Wakes up nearby verified Android/iOS responders even when app is closed. |
| **Self-Training GPU/CPU** | **Google Colab Free Tier** | Retrain AI #1 & AI #2 `.joblib` models in `< 30s` and hot-swap via `/api/ai/models/reload`. |

---

## Step 1 — Deploy Live HTTPS App to Hugging Face Spaces (3 Minutes, Free 16 GB RAM)

Because FastAPI (`main.py`) now serves the compiled **Flutter Web bundle (`flutter_web/`) directly at `/`** and all Dual-AI + SOS endpoints at `/api/*` on the same origin (`PORT=7860`), **one single Docker Space runs the entire app with zero CORS issues!**

### Option A — Deploy Directly via Hugging Face Website (No CLI needed)
1. Go to [https://huggingface.co/new-space](https://huggingface.co/new-space).
2. Name the Space **`medifirst-ai-emergency`**, select **SDK: `Docker`** → **Template: `Blank`**, Hardware: **`CPU basic (2 vCPU · 16 GB RAM · Free)`**, Visibility: **Public**, and click **Create Space**.
3. Clone your GitHub repo (`https://github.com/Dokyaroky/hackvidia-ai-emergency`) and push it to your new Space:
   ```bash
   git clone https://github.com/Dokyaroky/hackvidia-ai-emergency.git
   cd hackvidia-ai-emergency
   cp deploy/README_HF_SPACES.md README.md
   git remote add hf https://huggingface.co/spaces/<YOUR_HF_USERNAME>/medifirst-ai-emergency
   git push hf main --force
   ```
   *(Use a Hugging Face Access Token with `write` permission as your password when prompted.)*
4. Wait ~2–3 minutes for Hugging Face to build `Dockerfile` (it automatically pre-downloads MediaPipe `.task` models, bootstraps the 4 `.joblib` AI models, and starts Uvicorn on port `7860`).
5. Open **`https://<YOUR_HF_USERNAME>-medifirst-ai-emergency.hf.space`**:
   - **`/`** → Real 16-screen **Medifirst Flutter Mobile App** over **HTTPS** (full Webcam B.E.F.A.S.T., 16 kHz WAV Mic, Cross-Device SOS Alarm & OS Push Notifications on ANY phone or laptop!)
   - **`/pwa`** → Lightweight HTML/JS 16-screen Medifirst PWA
   - **`/docs`** → Live Swagger OpenAPI documentation

### Option B — Deploy to Google Cloud Run (Jakarta `asia-southeast2`, Free Tier)
```bash
gcloud run deploy medifirst-api \
  --source . \
  --region asia-southeast2 \
  --memory 2Gi \
  --cpu 2 \
  --allow-unauthenticated
```

---

## Step 2 — Provision Supabase PostgreSQL + PostGIS 1 km + UU PDP RLS (2 Minutes, Free)

1. Create a free project at [https://supabase.com/dashboard](https://supabase.com/dashboard) (Region: **Singapore `ap-southeast-1`** for lowest Indonesian latency).
2. Open **SQL Editor** → paste and run **`supabase/migrations/001_medifirst_core_schema.sql`**.
3. Paste and run **`supabase/seed_demo.sql`** to seed the 3 verified Bandung campus responders.
4. Test the real spherical 1 km PostGIS geo-query right inside Supabase SQL Editor:
   ```sql
   SELECT responder_id, full_name, tier, distance_m, estimated_eta_min
   FROM public.find_nearby_responders(-6.8915, 107.6107, 1000);
   ```
   You will immediately see `dr. Nadia Putri`, `Bima Pratama`, and `Pos Keamanan Gerbang Utama` ranked by exact meter distance and ETA!

---

## Step 3 — Point Your Native Android / iOS Flutter App to the Live HTTPS Space

When building the native Android APK or running Flutter on a physical phone, pass your live Hugging Face Space URL via `--dart-define`:

```bash
cd mobile_app
flutter build apk --release --dart-define=API_BASE_URL=https://<YOUR_HF_USERNAME>-medifirst-ai-emergency.hf.space
```
