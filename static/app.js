// =========================================================================
// TAB NAVIGATION
// =========================================================================
const tabs = document.querySelectorAll(".tab");
const panels = document.querySelectorAll(".tab-panel");

function switchTab(tabId) {
  tabs.forEach((t) => t.classList.toggle("active", t.dataset.tab === tabId));
  panels.forEach((p) => p.classList.toggle("active", p.id === `tab-${tabId}`));
}

tabs.forEach((t) => t.addEventListener("click", () => switchTab(t.dataset.tab)));

// =========================================================================
// TAB 1: FULL SEQUENTIAL AI B.E.F.A.S.T. SCREENING (B -> E -> F -> A -> S -> T)
// =========================================================================
const seqIntroView = document.getElementById("seqIntroView");
const seqRunnerView = document.getElementById("seqRunnerView");
const seqResultView = document.getElementById("seqResultView");
const seqStepperPills = document.querySelectorAll("#seqStepper .step-pill");

const seqVideo = document.getElementById("seqVideo");
const seqCaptureCanvas = document.getElementById("seqCaptureCanvas");
const liveCameraStage = document.getElementById("liveCameraStage");
const noCamNotice = document.getElementById("noCamNotice");
const gazeTrackWrap = document.getElementById("gazeTrackWrap");
const gazeDot = document.getElementById("gazeDot");
const speechAudioStage = document.getElementById("speechAudioStage");
const speechWaveCanvas = document.getElementById("speechWaveCanvas");
const stageStatusPill = document.getElementById("stageStatusPill");
const stepProgressFill = document.getElementById("stepProgressFill");
const captureCounterText = document.getElementById("captureCounterText");
const stepProcessingBox = document.getElementById("stepProcessingBox");
const stepProcessingMsg = document.getElementById("stepProcessingMsg");

let sessionState = {
  sessionId: null,
  language: "id",
  armDurationSec: 8,
  referencePhrase: "",
  activeStep: null,
  completedSteps: new Set(),
  finalReport: null,
};

let videoStream = null;
let audioStream = null;
let isStepRunning = false;

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

function updateStepperUI(activeKey) {
  seqStepperPills.forEach((pill) => {
    const key = pill.dataset.step;
    pill.classList.remove("active", "completed-neutral", "done-ok", "done-alert");
    if (key === activeKey) {
      pill.classList.add("active");
    } else if (sessionState.completedSteps.has(key)) {
      pill.classList.add("completed-neutral");
    }
  });
}

function showRunnerStep(stepKey) {
  sessionState.activeStep = stepKey;
  document.querySelectorAll(".runner-panel").forEach((el) => el.classList.add("hidden"));
  const target = document.getElementById(`runnerStep-${stepKey}`);
  if (target) target.classList.remove("hidden");

  updateStepperUI(stepKey === "ONSET" ? "T" : stepKey);
  stepProgressFill.style.width = "0%";
  stageStatusPill.classList.add("hidden");
  stepProcessingBox.classList.add("hidden");

  // Configure sensor stage per step
  const isSpeech = stepKey === "S";
  const isEyes = stepKey === "E";
  const isOnset = stepKey === "ONSET";

  gazeTrackWrap.classList.toggle("hidden", !isEyes);
  liveCameraStage.classList.toggle("hidden", isSpeech || isOnset);
  speechAudioStage.classList.toggle("hidden", !isSpeech);

  const titles = {
    B: ["Step B · Kamera Postur & Keseimbangan", "Duduk tegak atau berdiri menghadap kamera selama 5 detik."],
    E: ["Step E · Pelacakan Lirikan Mata (Iris)", "Tahan kepala diam, ikuti titik biru: Kiri → Tengah → Kanan."],
    F: ["Step F · Kamera Simetri Wajah (2 Fase)", "Fase 1: Netral (2 dtk) → Fase 2: Tersenyum Lebar (3 dtk)."],
    A: ["Step A · Kamera Pronator Drift Lengan", `Angkat kedua lengan lurus setinggi bahu dan tahan ${sessionState.armDurationSec} detik.`],
    S: ["Step S · Rekaman Suara & Analisis DSP", "Bacakan kalimat standar di bawah dengan suara jelas."],
    ONSET: ["Step T · Konfirmasi Waktu Awal Gejala", "Pilih perkiraan waktu gejala muncul untuk menghitung Golden Window."],
  };

  if (titles[stepKey]) {
    document.getElementById("stageTitle").textContent = titles[stepKey][0];
    document.getElementById("stageSubtitle").textContent = titles[stepKey][1];
  }
  captureCounterText.textContent =
    stepKey === "ONSET"
      ? "Pilih perkiraan waktu awal gejala pada panel kanan untuk menyusun Laporan Akhir."
      : "Tekan tombol Mulai pada panel kanan untuk merekam langkah ini.";
}

function captureVideoFrameBase64() {
  if (!videoStream || seqVideo.videoWidth === 0) return null;
  // Scale down to max 480px wide for snappy multi-frame transmission while preserving MediaPipe accuracy
  const targetW = Math.min(480, seqVideo.videoWidth);
  const scale = targetW / seqVideo.videoWidth;
  seqCaptureCanvas.width = targetW;
  seqCaptureCanvas.height = Math.round(seqVideo.videoHeight * scale);

  const ctx = seqCaptureCanvas.getContext("2d");
  // Mirror horizontally to match preview
  ctx.save();
  ctx.scale(-1, 1);
  ctx.drawImage(seqVideo, -seqCaptureCanvas.width, 0, seqCaptureCanvas.width, seqCaptureCanvas.height);
  ctx.restore();
  return seqCaptureCanvas.toDataURL("image/jpeg", 0.72);
}

async function initMediaDevices() {
  try {
    videoStream = await navigator.mediaDevices.getUserMedia({
      video: { width: 640, height: 480, facingMode: "user" },
      audio: false,
    });
    seqVideo.srcObject = videoStream;
    await seqVideo.play();
    seqVideo.classList.remove("hidden");
    noCamNotice.classList.add("hidden");
  } catch (err) {
    console.warn("Camera unavailable:", err);
    videoStream = null;
    seqVideo.classList.add("hidden");
    noCamNotice.classList.remove("hidden");
  }
}

function stopMediaDevices() {
  if (videoStream) {
    videoStream.getTracks().forEach((t) => t.stop());
    videoStream = null;
  }
  if (audioStream) {
    audioStream.getTracks().forEach((t) => t.stop());
    audioStream = null;
  }
}

function setProcessing(active, msg = "") {
  stepProcessingBox.classList.toggle("hidden", !active);
  if (msg) stepProcessingMsg.textContent = msg;
}

// Start full sequential session
document.getElementById("startSequenceBtn").addEventListener("click", async () => {
  const language = document.getElementById("seqLanguage").value;
  const armDurationSec = parseInt(document.getElementById("seqArmDuration").value, 10);

  const res = await fetch("/api/befast/session/start", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ language, arm_duration_sec: armDurationSec }),
  });
  const data = await res.json();

  sessionState = {
    sessionId: data.session_id,
    language: data.language,
    armDurationSec: data.arm_duration_sec,
    referencePhrase: data.speech_reference_phrase,
    activeStep: "B",
    completedSteps: new Set(),
    finalReport: null,
  };

  document.getElementById("sessionIdBadge").textContent = `Session: ${data.session_id}`;
  document.getElementById("armDurLabel").textContent = String(armDurationSec);
  document.getElementById("armDurBtnLabel").textContent = String(armDurationSec);
  document.getElementById("speechReferenceText").textContent = `"${data.speech_reference_phrase}"`;

  seqIntroView.classList.add("hidden");
  seqResultView.classList.add("hidden");
  seqRunnerView.classList.remove("hidden");

  await initMediaDevices();
  showRunnerStep("B");
});

// Abort back to intro
document.getElementById("abortToIntroBtn").addEventListener("click", () => {
  stopMediaDevices();
  seqRunnerView.classList.add("hidden");
  seqResultView.classList.add("hidden");
  seqIntroView.classList.remove("hidden");
  seqStepperPills.forEach((p) => p.classList.remove("active", "completed-neutral", "done-ok", "done-alert"));
});

// Skip buttons
document.querySelectorAll(".skip-step-btn").forEach((btn) => {
  btn.addEventListener("click", () => {
    if (isStepRunning) return;
    const order = { B: "E", E: "F", F: "A", A: "S", S: "ONSET" };
    const next = order[btn.dataset.skip];
    if (next) showRunnerStep(next);
  });
});

// --- STEP B: BALANCE (5s) ---
document.getElementById("runStepBBtn").addEventListener("click", async () => {
  if (isStepRunning) return;
  isStepRunning = true;
  const btn = document.getElementById("runStepBBtn");
  btn.disabled = true;

  try {
    const frames = [];
    const totalFrames = 10;
    const intervalMs = 500;
    stageStatusPill.classList.remove("hidden");

    for (let i = 0; i < totalFrames; i++) {
      const rem = Math.ceil(((totalFrames - i) * intervalMs) / 1000);
      stageStatusPill.textContent = `B · Tahan postur tegak... ${rem} dtk`;
      captureCounterText.textContent = `Merekam postur (${i + 1}/${totalFrames} frame)...`;
      stepProgressFill.style.width = `${((i + 1) / totalFrames) * 100}%`;
      const f = captureVideoFrameBase64();
      if (f) frames.push(f);
      await sleep(intervalMs);
    }

    const dizziness = document.querySelector('input[name="bDizziness"]:checked')?.value === "true";
    setProcessing(true, "Menganalisis goyangan postur (sway) & kemiringan bahu via MediaPipe Pose...");
    await fetch(`/api/befast/session/${sessionState.sessionId}/step/balance`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ frames_base64: frames, dizziness_reported: dizziness }),
    });

    sessionState.completedSteps.add("B");
    showRunnerStep("E");
  } finally {
    setProcessing(false);
    btn.disabled = false;
    isStepRunning = false;
  }
});

// --- STEP E: EYES (6s Left -> Center -> Right) ---
document.getElementById("runStepEBtn").addEventListener("click", async () => {
  if (isStepRunning) return;
  isStepRunning = true;
  const btn = document.getElementById("runStepEBtn");
  btn.disabled = true;

  const lbls = {
    left: document.getElementById("gazeLblLeft"),
    center: document.getElementById("gazeLblCenter"),
    right: document.getElementById("gazeLblRight"),
  };

  try {
    const phases = [
      { target: "left", label: "Lirik ke KIRI (kepala diam)...", count: 4 },
      { target: "center", label: "Lihat ke TENGAH...", count: 4 },
      { target: "right", label: "Lirik ke KANAN (kepala diam)...", count: 4 },
    ];

    const taggedFrames = [];
    const totalSteps = 12;
    let done = 0;
    stageStatusPill.classList.remove("hidden");

    for (const ph of phases) {
      gazeDot.className = `gaze-dot pos-${ph.target}`;
      Object.entries(lbls).forEach(([k, el]) => el.classList.toggle("active-target", k === ph.target));
      stageStatusPill.textContent = `E · ${ph.label}`;
      // Brief 350ms reaction time for eyes to saccade to the new dot
      await sleep(350);

      for (let i = 0; i < ph.count; i++) {
        done++;
        captureCounterText.textContent = `Melacak iris posisi ${ph.target.toUpperCase()} (${done}/${totalSteps})...`;
        stepProgressFill.style.width = `${(done / totalSteps) * 100}%`;
        const f = captureVideoFrameBase64();
        if (f) taggedFrames.push({ target: ph.target, image_base64: f });
        await sleep(420);
      }
    }

    const visionSym = document.querySelector('input[name="eVision"]:checked')?.value === "true";
    setProcessing(true, "Menganalisis keselarasan iris (conjugate gaze) & ptosis kelopak mata...");
    await fetch(`/api/befast/session/${sessionState.sessionId}/step/eyes`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ frames: taggedFrames, vision_symptom_reported: visionSym }),
    });

    sessionState.completedSteps.add("E");
    showRunnerStep("F");
  } finally {
    setProcessing(false);
    btn.disabled = false;
    isStepRunning = false;
  }
});

// --- STEP F: FACE (2s Neutral -> 3s Big Smile) ---
document.getElementById("runStepFBtn").addEventListener("click", async () => {
  if (isStepRunning) return;
  isStepRunning = true;
  const btn = document.getElementById("runStepFBtn");
  btn.disabled = true;

  try {
    const neutralFrames = [];
    const smileFrames = [];
    stageStatusPill.classList.remove("hidden");

    // Phase 1: Neutral (4 frames over 2s)
    for (let i = 0; i < 4; i++) {
      stageStatusPill.textContent = `F · Fase 1/2: Wajah NETRAL & rileks (${2 - Math.floor(i / 2)} dtk)`;
      captureCounterText.textContent = `Merekam baseline wajah netral (${i + 1}/4)...`;
      stepProgressFill.style.width = `${((i + 1) / 10) * 100}%`;
      const f = captureVideoFrameBase64();
      if (f) neutralFrames.push(f);
      await sleep(500);
    }

    // Phase 2: Big Smile (6 frames over 3s)
    for (let i = 0; i < 6; i++) {
      stageStatusPill.textContent = `F · Fase 2/2: TERSENYUM LEBAR sekarang! (${3 - Math.floor(i / 2)} dtk)`;
      captureCounterText.textContent = `Merekam simetri senyum (${i + 1}/6)...`;
      stepProgressFill.style.width = `${((4 + i + 1) / 10) * 100}%`;
      const f = captureVideoFrameBase64();
      if (f) smileFrames.push(f);
      await sleep(500);
    }

    setProcessing(true, "Menghitung delta Netral → Senyum & 52 Neural Face Blendshapes...");
    await fetch(`/api/befast/session/${sessionState.sessionId}/step/face`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        neutral_frames_base64: neutralFrames,
        smile_frames_base64: smileFrames,
      }),
    });

    sessionState.completedSteps.add("F");
    showRunnerStep("A");
  } finally {
    setProcessing(false);
    btn.disabled = false;
    isStepRunning = false;
  }
});

// --- STEP A: ARMS (Pronator Drift Hold) ---
document.getElementById("runStepABtn").addEventListener("click", async () => {
  if (isStepRunning) return;
  isStepRunning = true;
  const btn = document.getElementById("runStepABtn");
  btn.disabled = true;

  try {
    stageStatusPill.classList.remove("hidden");
    // 2-second prep countdown so user can raise both arms
    for (let p = 2; p >= 1; p--) {
      stageStatusPill.textContent = `Bersiap... Angkat kedua lengan lurus ke depan (${p})`;
      captureCounterText.textContent = "Angkat kedua lengan setinggi bahu...";
      await sleep(900);
    }

    const durationSec = sessionState.armDurationSec;
    const intervalMs = 500;
    const totalFrames = Math.round((durationSec * 1000) / intervalMs);
    const timedFrames = [];
    const tStart = performance.now();

    for (let i = 0; i < totalFrames; i++) {
      const elapsedSec = (performance.now() - tStart) / 1000;
      const rem = Math.max(1, Math.ceil(durationSec - elapsedSec));
      stageStatusPill.textContent = `A · Tahan kedua lengan stabil... ${rem} dtk`;
      captureCounterText.textContent = `Memantau Pronator Drift (${i + 1}/${totalFrames} sampel)...`;
      stepProgressFill.style.width = `${((i + 1) / totalFrames) * 100}%`;

      const f = captureVideoFrameBase64();
      if (f) timedFrames.push({ t_sec: Number(elapsedSec.toFixed(2)), image_base64: f });
      await sleep(intervalMs);
    }

    setProcessing(true, "Menghitung regresi tren penurunan lengan (Pronator Drift)...");
    await fetch(`/api/befast/session/${sessionState.sessionId}/step/arms`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ frames: timedFrames }),
    });

    sessionState.completedSteps.add("A");
    showRunnerStep("S");
  } finally {
    setProcessing(false);
    btn.disabled = false;
    isStepRunning = false;
  }
});

// --- STEP S: SPEECH (6s WAV Recording + Live Waveform + Web Speech API) ---
function encodeMonoWavBase64(float32Chunks, inputSampleRate, targetSampleRate = 16000) {
  let totalLen = 0;
  for (const c of float32Chunks) totalLen += c.length;
  const merged = new Float32Array(totalLen);
  let offset = 0;
  for (const c of float32Chunks) {
    merged.set(c, offset);
    offset += c.length;
  }

  // Downsample to 16 kHz mono
  const ratio = inputSampleRate / targetSampleRate;
  const newLen = Math.max(1, Math.floor(merged.length / ratio));
  const pcm16 = new Int16Array(newLen);
  for (let i = 0; i < newLen; i++) {
    const idx = Math.min(merged.length - 1, Math.floor(i * ratio));
    const s = Math.max(-1, Math.min(1, merged[idx]));
    pcm16[i] = s < 0 ? s * 0x8000 : s * 0x7fff;
  }

  const buffer = new ArrayBuffer(44 + pcm16.length * 2);
  const view = new DataView(buffer);
  const writeStr = (off, str) => {
    for (let i = 0; i < str.length; i++) view.setUint8(off + i, str.charCodeAt(i));
  };

  writeStr(0, "RIFF");
  view.setUint32(4, 36 + pcm16.length * 2, true);
  writeStr(8, "WAVE");
  writeStr(12, "fmt ");
  view.setUint32(16, 16, true);
  view.setUint16(20, 1, true); // PCM
  view.setUint16(22, 1, true); // Mono
  view.setUint32(24, targetSampleRate, true);
  view.setUint32(28, targetSampleRate * 2, true);
  view.setUint16(32, 2, true);
  view.setUint16(34, 16, true);
  writeStr(36, "data");
  view.setUint32(40, pcm16.length * 2, true);

  let pos = 44;
  for (let i = 0; i < pcm16.length; i++, pos += 2) {
    view.setInt16(pos, pcm16[i], true);
  }

  const bytes = new Uint8Array(buffer);
  let binary = "";
  const chunk = 0x8000;
  for (let i = 0; i < bytes.length; i += chunk) {
    binary += String.fromCharCode(...bytes.subarray(i, i + chunk));
  }
  return "data:audio/wav;base64," + btoa(binary);
}

function drawWaveform(floatSamples) {
  const ctx = speechWaveCanvas.getContext("2d");
  const W = speechWaveCanvas.width;
  const H = speechWaveCanvas.height;
  ctx.fillStyle = "#0b1120";
  ctx.fillRect(0, 0, W, H);
  ctx.strokeStyle = "#38bdf8";
  ctx.lineWidth = 2;
  ctx.beginPath();
  const step = Math.max(1, Math.floor(floatSamples.length / W));
  for (let x = 0; x < W; x++) {
    const val = floatSamples[x * step] || 0;
    const y = H / 2 + val * (H * 0.45);
    if (x === 0) ctx.moveTo(x, y);
    else ctx.lineTo(x, y);
  }
  ctx.stroke();
}

async function submitSpeechAndProceed(wavBase64, transcript) {
  const compVal = document.querySelector('input[name="sCompanion"]:checked')?.value;
  let companionSlurred = null;
  if (compVal === "true") companionSlurred = true;
  else if (compVal === "false") companionSlurred = false;

  setProcessing(true, "Menganalisis akustik WAV (laju suku kata, jeda, modulasi) & kecocokan kalimat...");
  await fetch(`/api/befast/session/${sessionState.sessionId}/step/speech`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      wav_base64: wavBase64,
      transcript: transcript || null,
      companion_slurred: companionSlurred,
    }),
  });
  sessionState.completedSteps.add("S");
  showRunnerStep("ONSET");
}

document.getElementById("runStepSBtn").addEventListener("click", async () => {
  if (isStepRunning) return;
  isStepRunning = true;
  const btn = document.getElementById("runStepSBtn");
  btn.disabled = true;

  let recognition = null;
  let capturedTranscript = "";
  let audioCtx = null;
  let processor = null;
  let source = null;

  try {
    audioStream = await navigator.mediaDevices.getUserMedia({ audio: true, video: false });
    audioCtx = new (window.AudioContext || window.webkitAudioContext)();
    source = audioCtx.createMediaStreamSource(audioStream);
    processor = audioCtx.createScriptProcessor(4096, 1, 1);

    const chunks = [];
    processor.onaudioprocess = (e) => {
      const ch = e.inputBuffer.getChannelData(0);
      const copy = new Float32Array(ch.length);
      copy.set(ch);
      chunks.push(copy);
      drawWaveform(copy);
    };
    source.connect(processor);
    processor.connect(audioCtx.destination);

    // Optional live Web Speech API transcript
    const SpeechRec = window.SpeechRecognition || window.webkitSpeechRecognition;
    const liveEl = document.getElementById("liveTranscriptText");
    liveEl.textContent = "🎙 Merekam... silakan bacakan kalimat di atas.";

    if (SpeechRec) {
      recognition = new SpeechRec();
      recognition.lang = sessionState.language === "en" ? "en-US" : "id-ID";
      recognition.continuous = true;
      recognition.interimResults = true;
      recognition.onresult = (event) => {
        let txt = "";
        for (let i = 0; i < event.results.length; i++) {
          txt += event.results[i][0].transcript + " ";
        }
        capturedTranscript = txt.trim();
        liveEl.textContent = capturedTranscript || "Mendengarkan...";
      };
      try {
        recognition.start();
      } catch (_) {}
    }

    const durationMs = 6000;
    const tickMs = 200;
    const ticks = durationMs / tickMs;
    for (let i = 0; i < ticks; i++) {
      const rem = Math.ceil(((ticks - i) * tickMs) / 1000);
      captureCounterText.textContent = `🎙 Merekam suara... ${rem} detik tersisa`;
      stepProgressFill.style.width = `${((i + 1) / ticks) * 100}%`;
      await sleep(tickMs);
    }

    if (recognition) {
      try { recognition.stop(); } catch (_) {}
    }
    processor.disconnect();
    source.disconnect();
    const sr = audioCtx.sampleRate;
    await audioCtx.close();
    audioStream.getTracks().forEach((t) => t.stop());
    audioStream = null;

    const wavB64 = encodeMonoWavBase64(chunks, sr, 16000);
    await submitSpeechAndProceed(wavB64, capturedTranscript);
  } catch (err) {
    alert("Mikrofon tidak dapat diakses (" + err.message + "). Gunakan opsi observasi pendamping lalu klik 'Lanjut Tanpa Mikrofon'.");
  } finally {
    setProcessing(false);
    btn.disabled = false;
    isStepRunning = false;
  }
});

document.getElementById("manualFinishSpeechBtn").addEventListener("click", async () => {
  if (isStepRunning) return;
  isStepRunning = true;
  try {
    await submitSpeechAndProceed(null, null);
  } finally {
    setProcessing(false);
    isStepRunning = false;
  }
});

// --- STEP T: ONSET SELECTION -> FINALIZE & DISPLAY FULL REPORT ---
document.querySelectorAll(".onset-choice").forEach((btn) => {
  btn.addEventListener("click", async () => {
    const minsRaw = btn.dataset.mins;
    const onsetMinutesAgo = minsRaw === "" ? null : parseInt(minsRaw, 10);

    setProcessing(true, "Menyusun Laporan Akhir Skrining B.E.F.A.S.T....");
    try {
      const res = await fetch(`/api/befast/session/${sessionState.sessionId}/finalize`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ onset_minutes_ago: onsetMinutesAgo }),
      });
      const report = await res.json();
      sessionState.finalReport = report;
      stopMediaDevices();
      renderFinalReport(report);
    } finally {
      setProcessing(false);
    }
  });
});

function renderFinalReport(report) {
  seqRunnerView.classList.add("hidden");
  seqIntroView.classList.add("hidden");
  seqResultView.classList.remove("hidden");

  // Color stepper pills based on final scorecard
  seqStepperPills.forEach((pill) => {
    const key = pill.dataset.step;
    pill.classList.remove("active", "completed-neutral", "done-ok", "done-alert");
    if (key === "T") {
      pill.classList.add(report.suggest_sos ? "done-alert" : "done-ok");
      return;
    }
    const item = report.scorecard.find((s) => s.code === key);
    if (item && item.completed) {
      pill.classList.add(item.flag ? "done-alert" : "done-ok");
    }
  });

  // Verdict Banner
  const banner = document.getElementById("finalVerdictBanner");
  let bannerCls = "success";
  if (report.overall_risk === "HIGH_RISK_IMMEDIATE_EVALUATION") bannerCls = "danger";
  else if (report.overall_risk === "INCOMPLETE_SCREENING") bannerCls = "warning";
  banner.className = `decision-box ${bannerCls}`;
  document.getElementById("finalVerdictTitle").textContent = report.verdict_title;
  document.getElementById("finalVerdictAction").textContent = report.recommended_action;

  // Golden Window & First Aid
  document.getElementById("goldenWindowText").textContent = report.golden_window.message;
  document.getElementById("finalFirstAidList").innerHTML = report.first_aid_steps
    .map((s) => `<li>${s}</li>`)
    .join("");

  // 5-Letter Scorecard Grid
  const grid = document.getElementById("finalScorecardGrid");
  grid.innerHTML = report.scorecard
    .map((item) => {
      const cardCls = !item.completed ? "" : item.flag ? "flagged" : "passed";
      const tagCls = !item.completed ? "skip" : item.flag ? "flag" : "ok";
      const tagTxt = !item.completed ? "DILEWATI" : item.flag ? "PERLU EVALUASI" : "NORMAL";

      // Format key numeric metrics concisely
      const mLines = [];
      if (item.code === "B" && item.metrics?.valid_frames) {
        mLines.push(`Tilt rata-rata: ${item.metrics.mean_trunk_tilt_deg}°`);
        mLines.push(`Sway std: ${item.metrics.lateral_sway_std} · p2p: ${item.metrics.sway_peak_to_peak}`);
      } else if (item.code === "E" && item.metrics?.valid_frames) {
        mLines.push(`Ptosis asym: ${item.metrics.ptosis_asymmetry}`);
        mLines.push(`Conjugacy err: ${item.metrics.gaze_conjugacy_error}`);
        if (item.metrics.gaze_pursuit_range !== null && item.metrics.gaze_pursuit_range !== undefined) {
          mLines.push(`Pursuit range: ${item.metrics.gaze_pursuit_range}`);
        }
      } else if (item.code === "F" && item.metrics?.smile_frames) {
        mLines.push(`Mouth droop (adj): ${item.metrics.baseline_adjusted_droop}`);
        mLines.push(`Blendshape diff: ${item.metrics.blendshape_smile_asymmetry}`);
      } else if (item.code === "A" && item.metrics?.valid_frames) {
        mLines.push(`Median diff: ${item.metrics.median_height_diff}`);
        mLines.push(`Drift drop L/R: ${item.metrics.left_drift_drop} / ${item.metrics.right_drift_drop}`);
      } else if (item.code === "S") {
        if (item.transcript_analysis?.provided) {
          mLines.push(`Transkrip: "${item.transcript_analysis.transcript}" (${Math.round(item.transcript_analysis.similarity * 100)}%)`);
        }
        if (item.acoustic_analysis?.audio_available) {
          mLines.push(`Tempo: ${item.acoustic_analysis.syllable_rate_sps} syl/s · Jeda: ${Math.round(item.acoustic_analysis.pause_ratio * 100)}%`);
        }
      }

      return `
        <div class="score-card ${cardCls}">
          <div class="score-card-top">
            <strong>${item.code} · ${item.label.split(" ")[0]}</strong>
            <span class="status-tag ${tagCls}">${tagTxt}</span>
          </div>
          <p style="font-size: 0.84rem;">${item.summary}</p>
          ${mLines.length ? `<div class="score-metrics-list">${mLines.join("<br/>")}</div>` : ""}
        </div>`;
    })
    .join("");

  // Arm Pronator Drift Chart
  const armItem = report.scorecard.find((s) => s.code === "A");
  drawArmDriftChart(armItem?.timeseries || []);

  // Annotated Snapshots
  const snaps = report.scorecard.filter((s) => s.snapshot);
  const snapSection = document.getElementById("snapshotsSection");
  if (snaps.length > 0) {
    snapSection.classList.remove("hidden");
    document.getElementById("snapshotsGrid").innerHTML = snaps
      .map(
        (s) => `
        <figure class="snapshot-card">
          <img src="${s.snapshot}" alt="Overlay ${s.code}" />
          <figcaption><strong>${s.code} — ${s.label}</strong> (${s.status.replaceAll("_", " ")})</figcaption>
        </figure>`
      )
      .join("");
  } else {
    snapSection.classList.add("hidden");
  }
}

function drawArmDriftChart(series) {
  const canvas = document.getElementById("armDriftChart");
  const ctx = canvas.getContext("2d");
  const W = canvas.width;
  const H = canvas.height;
  ctx.fillStyle = "#020617";
  ctx.fillRect(0, 0, W, H);

  if (!series || series.length < 2) {
    ctx.fillStyle = "#94a3b8";
    ctx.font = "13px Segoe UI";
    ctx.fillText("Data time-series lengan belum tersedia untuk sesi ini.", 24, H / 2);
    return;
  }

  const pad = { l: 42, r: 16, t: 18, b: 26 };
  const plotW = W - pad.l - pad.r;
  const plotH = H - pad.t - pad.b;

  const allVals = series.flatMap((p) => [p.left, p.right]);
  const yMin = Math.min(-0.6, Math.min(...allVals) - 0.1);
  const yMax = Math.max(0.6, Math.max(...allVals) + 0.1);
  const tMax = Math.max(1, series[series.length - 1].t);

  const xOf = (t) => pad.l + (t / tMax) * plotW;
  const yOf = (v) => pad.t + plotH - ((v - yMin) / (yMax - yMin)) * plotH;

  // Zero reference line (shoulder level)
  ctx.strokeStyle = "#334155";
  ctx.setLineDash([4, 4]);
  const yZero = yOf(0);
  ctx.beginPath();
  ctx.moveTo(pad.l, yZero);
  ctx.lineTo(W - pad.r, yZero);
  ctx.stroke();
  ctx.setLineDash([]);

  ctx.fillStyle = "#94a3b8";
  ctx.font = "11px Segoe UI";
  ctx.fillText("Bahu", 6, yZero + 4);
  ctx.fillText("0s", pad.l, H - 6);
  ctx.fillText(`${tMax.toFixed(1)}s`, W - pad.r - 24, H - 6);

  function plotSeries(key, color) {
    ctx.strokeStyle = color;
    ctx.lineWidth = 2.5;
    ctx.beginPath();
    series.forEach((p, idx) => {
      const x = xOf(p.t);
      const y = yOf(p[key]);
      if (idx === 0) ctx.moveTo(x, y);
      else ctx.lineTo(x, y);
    });
    ctx.stroke();
  }

  plotSeries("left", "#38bdf8");
  plotSeries("right", "#f59e0b");
}

// Final Report Action Buttons
document.getElementById("finalSosBtn").addEventListener("click", () => {
  const r = sessionState.finalReport;
  if (r) {
    document.getElementById("sosNotes").value =
      `[${r.session_id}] Indikator B.E.F.A.S.T.: ${r.flagged_letters.join(", ") || "Manual"} — ${r.golden_window.message}`;
  }
  triggerSos("Sequential B.E.F.A.S.T. AI Report Escalation");
});

document.getElementById("copyHandoffBtn").addEventListener("click", async () => {
  if (!sessionState.finalReport) return;
  await navigator.clipboard.writeText(sessionState.finalReport.handoff_summary_text);
  const btn = document.getElementById("copyHandoffBtn");
  btn.textContent = "✓ Tersalin ke Clipboard!";
  setTimeout(() => (btn.textContent = "📋 Salin Ringkasan PSC 119"), 2000);
});

document.getElementById("downloadReportBtn").addEventListener("click", () => {
  if (!sessionState.finalReport) return;
  const blob = new Blob([JSON.stringify(sessionState.finalReport, null, 2)], { type: "application/json" });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = `${sessionState.finalReport.session_id}_BEFAST_Report.json`;
  a.click();
  URL.revokeObjectURL(url);
});

document.getElementById("restartSequenceBtn").addEventListener("click", () => {
  seqResultView.classList.add("hidden");
  seqRunnerView.classList.add("hidden");
  seqIntroView.classList.remove("hidden");
  seqStepperPills.forEach((p) => p.classList.remove("active", "completed-neutral", "done-ok", "done-alert"));
});

// =========================================================================
// TAB 2: WEARABLE ANOMALY DETECTION
// =========================================================================
const scenarioSelect = document.getElementById("scenarioSelect");
const runScenarioBtn = document.getElementById("runScenarioBtn");

async function runWearableScenario() {
  const scenarioId = scenarioSelect.value;
  const res = await fetch(`/api/wearable/scenario/${scenarioId}`);
  const data = await res.json();
  renderWearableResult(data);
}

function renderWearableResult(data) {
  const esc = data.escalation;
  const box = document.getElementById("wearableEscalationBox");
  let cls = "success";
  if (esc.level === "CONFIRMATION_REQUIRED") cls = "danger";
  else if (esc.level === "MONITOR_CLOSELY") cls = "warning";
  box.className = `decision-box mt-12 ${cls}`;
  box.innerHTML = `
    <h3>${data.scenario.title} — ${esc.title}</h3>
    <p>${data.scenario.description}</p>
    <p style="margin-top:6px;"><strong>Keputusan AI:</strong> ${esc.message}</p>
  `;

  document.getElementById("mRecall").textContent = `${(data.metrics.sensitivity_recall * 100).toFixed(1)}%`;
  document.getElementById("mSpec").textContent = `${(data.metrics.specificity * 100).toFixed(1)}%`;
  document.getElementById("mFpr").textContent = `${(data.metrics.false_positive_rate * 100).toFixed(1)}%`;
  document.getElementById("mF1").textContent = `${(data.metrics.f1_score * 100).toFixed(1)}%`;

  drawWearableChart(data.points);
}

function drawWearableChart(points) {
  const canvas = document.getElementById("wearableChart");
  const ctx = canvas.getContext("2d");
  const W = canvas.width;
  const H = canvas.height;
  const pad = { l: 46, r: 20, t: 20, b: 30 };
  const plotW = W - pad.l - pad.r;
  const plotH = H - pad.t - pad.b;

  ctx.clearRect(0, 0, W, H);
  ctx.fillStyle = "#020617";
  ctx.fillRect(0, 0, W, H);

  ctx.strokeStyle = "#1e293b";
  ctx.lineWidth = 1;
  ctx.fillStyle = "#94a3b8";
  ctx.font = "11px Segoe UI";
  for (let v = 40; v <= 180; v += 20) {
    const y = pad.t + plotH - ((v - 40) / 140) * plotH;
    ctx.beginPath();
    ctx.moveTo(pad.l, y);
    ctx.lineTo(W - pad.r, y);
    ctx.stroke();
    ctx.fillText(`${v}`, 10, y + 4);
  }

  const xOf = (i) => pad.l + (i / (points.length - 1)) * plotW;
  const yOf = (val) => pad.t + plotH - ((Math.max(40, Math.min(180, val)) - 40) / 140) * plotH;

  points.forEach((p, i) => {
    const x = xOf(i);
    const barW = plotW / points.length + 1;
    if (p.status === "ANOMALY_ALERT") {
      ctx.fillStyle = "rgba(239, 68, 68, 0.25)";
      ctx.fillRect(x - barW / 2, pad.t, barW, plotH);
    } else if (p.status === "EXERCISE_NORMAL") {
      ctx.fillStyle = "rgba(245, 158, 11, 0.16)";
      ctx.fillRect(x - barW / 2, pad.t, barW, plotH);
    } else if (p.status === "POOR_SIGNAL") {
      ctx.fillStyle = "rgba(100, 116, 139, 0.22)";
      ctx.fillRect(x - barW / 2, pad.t, barW, plotH);
    }
  });

  function drawLine(getter, color, width = 2) {
    ctx.strokeStyle = color;
    ctx.lineWidth = width;
    ctx.beginPath();
    points.forEach((p, i) => {
      const x = xOf(i);
      const y = yOf(getter(p));
      if (i === 0) ctx.moveTo(x, y);
      else ctx.lineTo(x, y);
    });
    ctx.stroke();
  }

  drawLine((p) => p.activity_spm, "#a855f7", 1.5);
  drawLine((p) => p.spo2_pct, "#22c55e", 2);
  drawLine((p) => p.heart_rate_bpm, "#38bdf8", 2.5);

  points.forEach((p, i) => {
    if (p.status === "ANOMALY_ALERT") {
      ctx.fillStyle = "#ef4444";
      ctx.beginPath();
      ctx.arc(xOf(i), yOf(p.heart_rate_bpm), 4, 0, Math.PI * 2);
      ctx.fill();
    }
  });

  ctx.fillStyle = "#94a3b8";
  for (let i = 0; i < points.length; i += 10) {
    ctx.fillText(points[i].timestamp, xOf(i) - 14, H - 8);
  }
}

runScenarioBtn.addEventListener("click", runWearableScenario);

// =========================================================================
// TAB 3: HYBRID SOS
// =========================================================================
async function triggerSos(source) {
  switchTab("sos");
  const locationLabel = document.getElementById("sosLocation").value;
  const notes = document.getElementById("sosNotes").value;
  const res = await fetch("/api/emergency/sos", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      trigger_source: source,
      location_label: locationLabel,
      notes,
    }),
  });
  const data = await res.json();

  const summary = document.getElementById("sosStatusSummary");
  summary.className = "decision-box danger";
  summary.innerHTML = `
    <h3>🚨 Event Aktif: ${data.event_id}</h3>
    <p><strong>Lokasi:</strong> ${data.location.label} (Radius ${data.location.radius_m}m) · <strong>Sumber:</strong> ${data.trigger_source}</p>
    <p style="margin-top:4px;"><strong>Primary:</strong> ${data.channels.primary.status} · <strong>SMS Fallback:</strong> ${data.channels.fallback_sms.status} · <strong>PSC 119:</strong> Siap dihubungi</p>
  `;

  const list = document.getElementById("respondersList");
  list.innerHTML = data.nearby_responders
    .map(
      (r) => `
      <div class="responder-item">
        <div>
          <strong>${r.name}</strong>
          <div class="muted">${r.tier} · ${r.certification}</div>
        </div>
        <div style="text-align:right;">
          <div class="badge">${r.distance_m}m · ETA ${r.eta_min} mnt</div>
          <div class="muted" style="margin-top:4px;text-transform:uppercase;">${r.status}</div>
        </div>
      </div>`
    )
    .join("");

  const tlBox = document.getElementById("sosTimelineBox");
  tlBox.classList.remove("hidden");
  document.getElementById("sosTimelineList").innerHTML = data.timeline
    .map((t) => `<li><strong>${t.time}</strong> — ${t.event}</li>`)
    .join("");
}

document.getElementById("globalSosBtn").addEventListener("click", () => triggerSos("Global Manual SOS Button"));
document.getElementById("triggerSosTabBtn").addEventListener("click", () => triggerSos("Emergency Panel Manual SOS"));

// Load default wearable scenario on page load
runWearableScenario();
