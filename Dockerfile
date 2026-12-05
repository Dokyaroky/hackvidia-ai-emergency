FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PORT=7860 \
    HOME=/home/user

# System libraries required by OpenCV and MediaPipe
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1 \
    libglib2.0-0 \
    libsm6 \
    libxext6 \
    libxrender1 \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Non-root user required by Hugging Face Spaces Docker SDK (UID 1000)
RUN useradd -m -u 1000 user

WORKDIR /app

# Install Python dependencies first for layer caching
COPY requirements.txt .
RUN pip install --upgrade pip && pip install -r requirements.txt

# Copy FastAPI Dual-AI backend, ML training scripts, PWA fallback, and pre-built Flutter Web bundle
COPY main.py run_befast_webcam.py ./
COPY ai_service/ ./ai_service/
COPY ml_training/ ./ml_training/
COPY static/ ./static/
COPY flutter_web/ ./flutter_web/
COPY tests/ ./tests/

# Pre-download MediaPipe .task models AND bootstrap default trained models
RUN python -c "from ai_service.befast import ensure_models_downloaded; ensure_models_downloaded()" \
    && python -m ml_training.train_disease_ai --bootstrap \
    && python -m ml_training.train_holistic_ai --bootstrap \
    && chown -R user:user /app

USER user

# Works out-of-the-box on Hugging Face Spaces (7860), Google Cloud Run ($PORT), and local Docker (8000)
EXPOSE 7860 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD sh -c "curl -f http://localhost:${PORT:-7860}/api/health || exit 1"

CMD ["sh", "-c", "uvicorn main:app --host 0.0.0.0 --port ${PORT:-7860}"]
