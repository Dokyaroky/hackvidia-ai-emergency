// Tab navigation
const tabs = document.querySelectorAll(".tab");
const panels = document.querySelectorAll(".tab-panel");

function switchTab(tabId) {
  tabs.forEach((t) => t.classList.toggle("active", t.dataset.tab === tabId));
  panels.forEach((p) => p.classList.toggle("active", p.id === `tab-${tabId}`));
}

tabs.forEach((t) => t.addEventListener("click", () => switchTab(t.dataset.tab)));

// --- GUIDED B.E.F.A.S.T. STEPPER ---
const stepPills = document.querySelectorAll(".step-pill");
const stepPanels = document.querySelectorAll(".step-panel");
const cameraInstruction = document.getElementById("cameraInstruction");
const cameraOverlayBadge = document.getElementById("cameraOverlayBadge");
const befastModeEl = document.getElementById("befastMode");

let currentStep = "B";
const befastState = {
  B: null,
  E: null,
  F: null,
  A: null,
  S: null,
};

function goToStep(stepKey) {
  currentStep = stepKey;
  stepPills.forEach((p) => p.classList.toggle("active", p.dataset.step === stepKey));
  stepPanels.forEach((p) => p.classList.toggle("active", p.id === `stepPanel-${stepKey}`));

  if (stepKey === "F") {
    befastModeEl.value = "face";
    cameraInstruction.textContent = "Step F: Arahkan kamera ke wajah, lalu minta korban tersenyum lebar.";
  } else if (stepKey === "A") {
    befastModeEl.value = "arms";
    cameraInstruction.textContent = "Step A: Mundur sedikit agar bahu & lengan terlihat, lalu angkat kedua lengan 5 detik.";
  } else {
    befastModeEl.value = "both";
    cameraInstruction.textContent = "Aktifkan kamera untuk pemeriksaan F (Wajah) dan A (Lengan).";
  }
}

function markStep(stepKey, isAlert) {
  befastState[stepKey] = isAlert;
  const pill = document.querySelector(`.step-pill[data-step="${stepKey}"]`);
  if (!pill) return;
  pill.classList.remove("done-ok", "done-alert");
  pill.classList.add(isAlert ? "done-alert" : "done-ok");
  updateCombinedDecisionBox();
}

stepPills.forEach((p) => p.addEventListener("click", () => goToStep(p.dataset.step)));

document.querySelectorAll(".next-step-btn").forEach((btn) => {
  btn.addEventListener("click", () => goToStep(btn.dataset.next));
});

document.querySelectorAll(".choice-btn").forEach((btn) => {
  btn.addEventListener("click", () => {
    const sym = btn.dataset.sym;
    const isAlert = btn.dataset.val === "true";
    if (sym === "balance") {
      document.getElementById("symBalance").checked = isAlert;
      markStep("B", isAlert);
      goToStep("E");
    } else if (sym === "eyes") {
      document.getElementById("symEyes").checked = isAlert;
      markStep("E", isAlert);
      goToStep("F");
    } else if (sym === "speech") {
      document.getElementById("symSpeech").checked = isAlert;
      markStep("S", isAlert);
      goToStep("T");
    }
  });
});

function updateCombinedDecisionBox() {
  const triggered = [];
  if (befastState.B) triggered.push("B - Keseimbangan");
  if (befastState.E) triggered.push("E - Penglihatan");
  if (befastState.F) triggered.push("F - Asimetri Wajah (AI)");
  if (befastState.A) triggered.push("A - Penurunan Lengan (AI)");
  if (befastState.S) triggered.push("S - Gangguan Bicara");

  const box = document.getElementById("befastDecisionBox");
  if (triggered.length > 0) {
    box.className = "decision-box danger";
    box.innerHTML = `
      <h3>⚠️ Indikasi Perlu Evaluasi Medis Segera</h3>
      <p><strong>Indikator Terpicu:</strong> ${triggered.join(" · ")}</p>
      <p style="margin-top:4px;">Jangan menunda pertolongan. Aktifkan SOS atau hubungi PSC 119 sekarang.</p>
    `;
  } else if (Object.values(befastState).some((v) => v === false)) {
    box.className = "decision-box success";
    box.innerHTML = `
      <h3>Tidak Ada Indikasi Terdeteksi Sejauh Ini (Bukan Jaminan Bebas Stroke)</h3>
      <p>Pemeriksaan AI tidak dapat menyingkirkan kemungkinan stroke. Jika korban tetap merasa tidak normal, segera tekan SOS.</p>
    `;
  }
}

document.getElementById("resetBefastBtn").addEventListener("click", () => {
  ["B", "E", "F", "A", "S"].forEach((k) => (befastState[k] = null));
  document.getElementById("symBalance").checked = false;
  document.getElementById("symEyes").checked = false;
  document.getElementById("symSpeech").checked = false;
  stepPills.forEach((p) => p.classList.remove("done-ok", "done-alert"));
  const box = document.getElementById("befastDecisionBox");
  box.className = "decision-box neutral";
  box.innerHTML = `<h3>Status Skrining B.E.F.A.S.T.</h3><p>Ikuti langkah B → E → F → A → S → T di atas.</p>`;
  goToStep("B");
});

document.getElementById("befastSosBtn").addEventListener("click", () => {
  triggerSos("B.E.F.A.S.T. Screening Escalation");
});

// --- TAB 1: CAMERA & MEDIAPIPE API ---
const videoEl = document.getElementById("webcamVideo");
const canvasEl = document.getElementById("captureCanvas");
const previewImg = document.getElementById("annotatedPreview");
const placeholderEl = document.getElementById("cameraPlaceholder");
const startCamBtn = document.getElementById("startCamBtn");
const stopCamBtn = document.getElementById("stopCamBtn");
const analyzeOnceBtn = document.getElementById("analyzeOnceBtn");
const runTimedTestBtn = document.getElementById("runTimedTestBtn");
const liveLoopToggle = document.getElementById("liveLoopToggle");
const imageUploadEl = document.getElementById("imageUpload");
const lightingBadge = document.getElementById("lightingBadge");

let mediaStream = null;
let loopTimer = null;
let isBusy = false;

function getManualSymptoms() {
  return {
    balance: document.getElementById("symBalance").checked,
    eyes: document.getElementById("symEyes").checked,
    speech: document.getElementById("symSpeech").checked,
  };
}

async function startCamera() {
  if (mediaStream) return true;
  try {
    mediaStream = await navigator.mediaDevices.getUserMedia({
      video: { width: 640, height: 480, facingMode: "user" },
      audio: false,
    });
    videoEl.srcObject = mediaStream;
    await videoEl.play();

    placeholderEl.classList.add("hidden");
    previewImg.classList.add("visible");
    startCamBtn.disabled = true;
    stopCamBtn.disabled = false;
    analyzeOnceBtn.disabled = false;
    runTimedTestBtn.disabled = false;

    await captureAndAnalyze();
    return true;
  } catch (err) {
    alert("Gagal mengakses kamera: " + err.message + "\nAnda tetap dapat menggunakan tombol Unggah Foto Uji.");
    return false;
  }
}

function stopCamera() {
  if (loopTimer) {
    clearInterval(loopTimer);
    loopTimer = null;
  }
  liveLoopToggle.checked = false;
  if (mediaStream) {
    mediaStream.getTracks().forEach((t) => t.stop());
    mediaStream = null;
  }
  startCamBtn.disabled = false;
  stopCamBtn.disabled = true;
  analyzeOnceBtn.disabled = true;
  runTimedTestBtn.disabled = true;
}

async function sendImageToBefast(dataUrl, modeOverride = null) {
  if (isBusy) return null;
  isBusy = true;
  try {
    const res = await fetch("/api/befast/analyze-frame", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        image_base64: dataUrl,
        mode: modeOverride || befastModeEl.value,
        manual_symptoms: getManualSymptoms(),
        return_annotated: true,
      }),
    });
    if (!res.ok) throw new Error(await res.text());
    const data = await res.json();
    renderBefastResult(data);
    return data;
  } catch (err) {
    console.error("BEFAST API error:", err);
    return null;
  } finally {
    isBusy = false;
  }
}

async function captureAndAnalyze(modeOverride = null) {
  if (!mediaStream || videoEl.videoWidth === 0) return null;
  canvasEl.width = videoEl.videoWidth;
  canvasEl.height = videoEl.videoHeight;
  const ctx = canvasEl.getContext("2d");
  // Mirror horizontally for natural selfie experience
  ctx.save();
  ctx.scale(-1, 1);
  ctx.drawImage(videoEl, -canvasEl.width, 0, canvasEl.width, canvasEl.height);
  ctx.restore();
  const dataUrl = canvasEl.toDataURL("image/jpeg", 0.8);
  return await sendImageToBefast(dataUrl, modeOverride);
}

async function runTimedCheck(targetMode, durationSec = 5) {
  const ok = await startCamera();
  if (!ok) return;

  befastModeEl.value = targetMode;
  cameraOverlayBadge.classList.remove("hidden");

  let flaggedCount = 0;
  let validCount = 0;

  for (let sec = durationSec; sec >= 1; sec--) {
    cameraOverlayBadge.textContent =
      targetMode === "face"
        ? `Tersenyum lebar... ${sec} detik`
        : `Tahan kedua lengan sejajar... ${sec} detik`;
    const res = await captureAndAnalyze(targetMode);
    if (res) {
      if (targetMode === "face" && res.face_analysis.detected) {
        validCount++;
        if (res.face_analysis.flag) flaggedCount++;
      } else if (targetMode === "arms" && res.arm_analysis.detected) {
        validCount++;
        if (res.arm_analysis.flag) flaggedCount++;
      }
    }
    await new Promise((r) => setTimeout(r, 850));
  }

  cameraOverlayBadge.classList.add("hidden");
  if (validCount > 0) {
    const isFlagged = flaggedCount >= Math.ceil(validCount * 0.4);
    markStep(targetMode === "face" ? "F" : "A", isFlagged);
  }
}

function renderBefastResult(data) {
  if (data.annotated_image) {
    placeholderEl.classList.add("hidden");
    previewImg.src = data.annotated_image;
    previewImg.classList.add("visible");
  }

  lightingBadge.textContent = `Pencahayaan: ${data.quality.lighting_note} (${data.quality.brightness})`;

  // Face card
  const face = data.face_analysis;
  document.getElementById("faceStatus").textContent = face.status.replaceAll("_", " ");
  if (face.metrics) {
    document.getElementById("faceDetail").textContent =
      `Mouth diff: ${face.metrics.mouth_corner_asymmetry} (th ${face.metrics.mouth_threshold}) · ` +
      `Eye diff: ${face.metrics.eye_aperture_asymmetry} · Roll: ${face.metrics.head_roll_deg}°`;
  } else {
    document.getElementById("faceDetail").textContent = face.message;
  }

  // Arm card
  const arm = data.arm_analysis;
  document.getElementById("armStatus").textContent = arm.status.replaceAll("_", " ");
  if (arm.metrics) {
    document.getElementById("armDetail").textContent =
      `Wrist diff: ${arm.metrics.wrist_height_diff_norm} (th ${arm.metrics.threshold}) · ` +
      `L: ${arm.metrics.left_wrist_rel} | R: ${arm.metrics.right_wrist_rel}`;
  } else {
    document.getElementById("armDetail").textContent = arm.message;
  }

  // Decision box
  const dec = data.decision;
  const box = document.getElementById("befastDecisionBox");
  box.className = "decision-box " + (dec.suggest_sos ? "danger" : "success");
  const triggersHtml = dec.triggered_indicators.length
    ? `<p style="margin-top:6px;"><strong>Indikator Terpicu:</strong> ${dec.triggered_indicators.join(" · ")}</p>`
    : "";
  box.innerHTML = `<h3>${dec.title}</h3><p>${dec.recommended_action}</p>${triggersHtml}`;

  // First aid steps
  const ul = document.getElementById("befastFirstAid");
  ul.innerHTML = dec.first_aid_steps.map((s) => `<li>${s}</li>`).join("");
}

startCamBtn.addEventListener("click", startCamera);
stopCamBtn.addEventListener("click", stopCamera);
analyzeOnceBtn.addEventListener("click", () => captureAndAnalyze());
runTimedTestBtn.addEventListener("click", () => {
  const target = befastModeEl.value === "arms" ? "arms" : "face";
  runTimedCheck(target, 5);
});
document.getElementById("startFaceCheckBtn").addEventListener("click", () => runTimedCheck("face", 3));
document.getElementById("startArmCheckBtn").addEventListener("click", () => runTimedCheck("arms", 5));

liveLoopToggle.addEventListener("change", () => {
  if (liveLoopToggle.checked && mediaStream) {
    loopTimer = setInterval(() => captureAndAnalyze(), 500);
  } else if (loopTimer) {
    clearInterval(loopTimer);
    loopTimer = null;
  }
});

imageUploadEl.addEventListener("change", (e) => {
  const file = e.target.files?.[0];
  if (!file) return;
  const reader = new FileReader();
  reader.onload = () => sendImageToBefast(reader.result);
  reader.readAsDataURL(file);
});

// --- TAB 2: WEARABLE ANOMALY DETECTION ---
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

// --- TAB 3: HYBRID SOS ---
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
