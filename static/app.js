// =========================================================================
// MEDIFIRST 16-SCREEN LIVE MOBILE PROTOTYPE CONTROLLER
// Wired end-to-end to FastAPI:
//   - Sequential B.E.F.A.S.T. AI (/api/befast/session/*)
//   - AI #1 Disease Analytics (/api/ai/disease-analytics)
//   - AI #2 Holistic Condition + Medical History (/api/ai/holistic-assessment)
//   - Wearable IsolationForest (/api/wearable/scenario/*)
//   - Model Registry & Hot-Reload (/api/ai/models, /api/ai/models/reload)
//   - Hybrid SOS Dispatch (/api/emergency/sos)
// =========================================================================

const STORAGE_KEY = "medifirst_demo_store_v1";

const DEFAULT_STORE = {
  userName: "Budi Santoso",
  bloodType: "O+",
  emergencyContact: "Ibu Sari (Istri) · 0812-XXXX-9012",
  membershipPlan: "member", // "member" | "basic"
  paymentMethod: "GoPay / QRIS Otomatis",
  profile: {
    age: 68,
    sex: "male",
    bmi: 27.2,
    baseline_systolic_bp: 146,
    baseline_diastolic_bp: 90,
    smoking_status: "former",
    hypertension: true,
    diabetes: true,
    prior_stroke_or_tia: true,
    atrial_fibrillation: false,
    coronary_heart_disease: false,
    asthma_copd: false,
    anticoagulants: true,
    insulin_or_sulfonylurea: true,
    beta_blockers: false,
    drug_allergies: ["Penicillin", "Aspirin"],
  },
  activityLog: [
    { time: "Hari ini", text: "Edukasi selesai: Pertolongan Stroke · Skor 100%" },
    { time: "Kemarin", text: "Smartwatch terhubung · Baseline istirahat 72 ± 4 bpm" },
  ],
  communityPosts: [
    {
      id: 1,
      author: "dr. Rina Wijaya, Sp.N",
      verified: true,
      body: "Tips keluarga lansia: latih cek B.E.F.A.S.T. seminggu sekali dan simpan daftar obat antikoagulan di Profil Medis Darurat.",
      likes: 128,
      liked: false,
    },
    {
      id: 2,
      author: "Bima Pratama (KSR PMI)",
      verified: true,
      body: "Pelatihan P3K & simulasi responder kampus minggu ini terbuka untuk semua relawan baru Medifirst!",
      likes: 64,
      liked: false,
    },
  ],
};

function loadStore() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) return { ...DEFAULT_STORE, ...JSON.parse(raw), profile: { ...DEFAULT_STORE.profile, ...(JSON.parse(raw).profile || {}) } };
  } catch (_) {}
  return JSON.parse(JSON.stringify(DEFAULT_STORE));
}

let store = loadStore();
function saveStore() {
  try { localStorage.setItem(STORAGE_KEY, JSON.stringify(store)); } catch (_) {}
}

let currentScreen = "s01";
let previousScreen = "s02";
let latestWatchData = null;
let activeSosEvent = null;
let lastBefastReport = null;
let lastHolisticReport = null;
let selectedTopicKey = "cpr";

// =========================================================================
// NAVIGATION ROUTER (16 SCREENS + 4-TAB BOTTOM BAR)
// =========================================================================
const TAB_SCREENS = new Set(["s04", "s09", "s13", "s15"]);
const statusBarEl = document.getElementById("mobileStatusBar");
const bottomNavEl = document.getElementById("bottomTabBar");
const viewportEl = document.getElementById("screenViewport");

function navigateTo(screenId) {
  if (currentScreen === "s11" && screenId !== "s11") {
    stopBefastMedia();
  }
  previousScreen = currentScreen;
  currentScreen = screenId;

  document.querySelectorAll(".screen").forEach((el) => el.classList.toggle("active", el.id === `screen-${screenId}`));
  statusBarEl.classList.toggle("hidden", screenId === "s01");
  bottomNavEl.classList.toggle("hidden", !TAB_SCREENS.has(screenId));

  document.querySelectorAll(".nav-tab").forEach((t) => {
    t.classList.toggle("active", t.dataset.tabScreen === screenId);
  });

  viewportEl.scrollTop = 0;

  // Screen-enter lifecycle hooks
  if (screenId === "s03") populateProfileForm();
  if (screenId === "s04") refreshHomeScreen();
  if (screenId === "s05") runWearableScenario();
  if (screenId === "s06") ensureActiveSosAndRender();
  if (screenId === "s07") renderNakesIncomingScreen();
  if (screenId === "s08") renderP3KScreen();
  if (screenId === "s10") renderTopicScreen(selectedTopicKey);
  if (screenId === "s13") renderCommunityPosts();
  if (screenId === "s14") renderDoctorsList("all");
  if (screenId === "s15") renderProfileScreen();
  if (screenId === "s16") renderMembershipScreen();
}

// Generic [data-nav] and [data-tab-screen] and [data-jump] bindings
document.querySelectorAll("[data-nav]").forEach((el) => {
  el.addEventListener("click", () => navigateTo(el.dataset.nav));
});
document.querySelectorAll(".nav-tab").forEach((el) => {
  el.addEventListener("click", () => navigateTo(el.dataset.tabScreen));
});
document.querySelectorAll("[data-jump]").forEach((el) => {
  el.addEventListener("click", () => {
    const tgt = el.dataset.jump;
    if (tgt === "s12") {
      runHolisticAndShowResult(lastBefastReport ? lastBefastReport.session_id : null);
    } else {
      navigateTo(tgt);
    }
  });
});

// Presenter bar toggles
document.getElementById("hidePresenterBtn").addEventListener("click", () => {
  document.getElementById("presenterBar").classList.add("hidden");
  document.getElementById("showPresenterFab").classList.remove("hidden");
});
document.getElementById("showPresenterFab").addEventListener("click", () => {
  document.getElementById("presenterBar").classList.remove("hidden");
  document.getElementById("showPresenterFab").classList.add("hidden");
});

const toggleMemberQuickBtn = document.getElementById("toggleMemberQuickBtn");
function syncMemberQuickBtn() {
  toggleMemberQuickBtn.textContent = store.membershipPlan === "member" ? "Plan: Member" : "Plan: Basic";
}
toggleMemberQuickBtn.addEventListener("click", () => {
  store.membershipPlan = store.membershipPlan === "member" ? "basic" : "member";
  saveStore();
  syncMemberQuickBtn();
  if (currentScreen === "s10") renderTopicScreen(selectedTopicKey);
  if (currentScreen === "s15") renderProfileScreen();
  if (currentScreen === "s16") renderMembershipScreen();
});
syncMemberQuickBtn();

// =========================================================================
// IN-PHONE MODAL SHEET HELPER
// =========================================================================
const phoneModal = document.getElementById("phoneModal");
const modalTitle = document.getElementById("modalTitle");
const modalContent = document.getElementById("modalContent");

function openModal(title, html) {
  modalTitle.textContent = title;
  modalContent.innerHTML = html;
  phoneModal.classList.remove("hidden");
}
function closeModal() {
  phoneModal.classList.add("hidden");
}
document.getElementById("modalCloseBtn").addEventListener("click", closeModal);
phoneModal.addEventListener("click", (e) => {
  if (e.target === phoneModal) closeModal();
});

function logActivity(text) {
  const now = new Date();
  const hh = String(now.getHours()).padStart(2, "0");
  const mm = String(now.getMinutes()).padStart(2, "0");
  store.activityLog.unshift({ time: `${hh}:${mm}`, text });
  store.activityLog = store.activityLog.slice(0, 12);
  saveStore();
}

// =========================================================================
// 01 SPLASH & 02 LOGIN & 03 PROFILE FORM
// =========================================================================
let splashTimer = null;
window.addEventListener("DOMContentLoaded", () => {
  requestAnimationFrame(() => {
    document.getElementById("splashBarFill").style.width = "100%";
  });
  splashTimer = setTimeout(() => {
    if (currentScreen === "s01") navigateTo("s02");
  }, 1400);
});

document.getElementById("skipSplashBtn").addEventListener("click", () => {
  if (splashTimer) clearTimeout(splashTimer);
  navigateTo("s02");
});

document.getElementById("loginSubmitBtn").addEventListener("click", () => navigateTo("s04"));
document.getElementById("googleLoginBtn").addEventListener("click", () => navigateTo("s04"));
document.getElementById("forgotHint").addEventListener("click", () => {
  openModal("Reset Kata Sandi", "<p>Tautan pemulihan kata sandi akan dikirim ke email/nomor HP terdaftar Anda (mode simulasi).</p>");
});

document.getElementById("s03BackBtn").addEventListener("click", () => {
  navigateTo(previousScreen === "s15" ? "s15" : "s02");
});

function populateProfileForm() {
  const p = store.profile;
  document.getElementById("profName").value = store.userName;
  document.getElementById("profAge").value = p.age;
  document.getElementById("profBlood").value = store.bloodType;
  document.getElementById("profSystolic").value = p.baseline_systolic_bp || 120;
  document.getElementById("profContact").value = store.emergencyContact;
  document.getElementById("cHypertension").checked = !!p.hypertension;
  document.getElementById("cDiabetes").checked = !!p.diabetes;
  document.getElementById("cPriorStroke").checked = !!p.prior_stroke_or_tia;
  document.getElementById("cAfib").checked = !!p.atrial_fibrillation;
  document.getElementById("cChd").checked = !!p.coronary_heart_disease;
  document.getElementById("cAsthma").checked = !!p.asthma_copd;
  document.getElementById("mAnticoag").checked = !!p.anticoagulants;
  document.getElementById("mInsulin").checked = !!p.insulin_or_sulfonylurea;
  document.getElementById("mBetaBlocker").checked = !!p.beta_blockers;
  document.getElementById("profAllergies").value = (p.drug_allergies || []).join(", ");
}

document.getElementById("saveProfileBtn").addEventListener("click", () => {
  store.userName = document.getElementById("profName").value.trim() || "Pengguna Medifirst";
  store.bloodType = document.getElementById("profBlood").value;
  store.emergencyContact = document.getElementById("profContact").value.trim() || "Kontak Darurat";
  const allergiesRaw = document.getElementById("profAllergies").value;
  store.profile = {
    ...store.profile,
    age: Number(document.getElementById("profAge").value) || 35,
    baseline_systolic_bp: Number(document.getElementById("profSystolic").value) || 120,
    hypertension: document.getElementById("cHypertension").checked,
    diabetes: document.getElementById("cDiabetes").checked,
    prior_stroke_or_tia: document.getElementById("cPriorStroke").checked,
    atrial_fibrillation: document.getElementById("cAfib").checked,
    coronary_heart_disease: document.getElementById("cChd").checked,
    asthma_copd: document.getElementById("cAsthma").checked,
    anticoagulants: document.getElementById("mAnticoag").checked,
    insulin_or_sulfonylurea: document.getElementById("mInsulin").checked,
    beta_blockers: document.getElementById("mBetaBlocker").checked,
    drug_allergies: allergiesRaw.split(",").map((s) => s.trim()).filter(Boolean),
  };
  saveStore();
  logActivity("Profil Medis Darurat diperbarui (sinkron ke AI #2)");
  navigateTo("s04");
});

// =========================================================================
// 04 BERANDA (LIVE AI #2 STATUS + NEWS + QR + GIANT SOS)
// =========================================================================
async function refreshHomeScreen() {
  document.getElementById("homeGreeting").textContent = `Halo, ${store.userName}`;
  const pill = document.getElementById("homeAi2StatusPill");
  try {
    const res = await fetch("/api/ai/holistic-assessment", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        medical_profile: store.profile,
        live_vitals: { heart_rate_bpm: 74, spo2_pct: 98.0, wearable_anomaly_score: 0.06 },
      }),
    });
    const data = await res.json();
    lastHolisticReport = data;
    const tags = data.context_summary.history_tags.slice(0, 2).join(", ") || "Profil Sehat";
    const lvl = data.triage_level;
    pill.className = "ai2-inline-pill mt-8 " + (lvl.startsWith("LOW") ? "safe" : lvl.startsWith("MOD") ? "warn" : "danger");
    pill.textContent = `AI #2: ${lvl.replaceAll("_", " ")} · SpO₂ 98% · ${tags}`;
  } catch (err) {
    pill.textContent = "AI #2 siap digunakan saat pemeriksaan.";
  }
}

document.getElementById("homeGiantSosBtn").addEventListener("click", () => {
  dispatchEmergencySos("Tombol SOS Darurat (Beranda)");
});

document.getElementById("homeQuickHolisticBtn").addEventListener("click", () => {
  runHolisticAndShowResult(null);
});

const NEWS_ITEMS = [
  {
    title: "Kenali Golden Window 4,5 Jam pada Stroke Akut",
    body: "Penanganan trombolisis intravena (IV) paling efektif diberikan dalam rentang waktu 4,5 jam (270 menit) sejak gejala pertama kali muncul. Catat waktu awal gejala dan gunakan B.E.F.A.S.T. untuk pengenalan cepat sebelum menghubungi PSC 119.",
  },
  {
    title: "Cara Kerja PSC 119 & Pertolongan Pertama Komunitas",
    body: "PSC 119 adalah layanan kegawatdaruratan medis resmi Kementerian Kesehatan RI. Medifirst memperpendek waktu respons dengan menghubungkan korban ke responder terlatih terdekat (<1 km) sambil menunggu ambulans tiba.",
  },
];

document.querySelectorAll(".news-card").forEach((btn) => {
  btn.addEventListener("click", () => {
    const item = NEWS_ITEMS[Number(btn.dataset.news)];
    openModal(item.title, `<p>${item.body}</p><p class="caption mt-10">Sumber: Edukasi Medifirst · Pedoman Kemenkes/WHO</p>`);
  });
});

function showQrMedicalIdModal() {
  const p = store.profile;
  const flags = [];
  if (p.hypertension) flags.push("Hipertensi");
  if (p.diabetes) flags.push("Diabetes");
  if (p.prior_stroke_or_tia) flags.push("Riwayat Stroke/TIA");
  if (p.anticoagulants) flags.push("OBAT KRITIS: Antikoagulan");
  if (p.insulin_or_sulfonylurea) flags.push("OBAT: Insulin");
  if (p.beta_blockers) flags.push("OBAT: Beta-Blocker");

  openModal(
    "QR Emergency Medical ID (Offline)",
    `
      <div style="text-align:center;">
        <svg width="144" height="144" viewBox="0 0 120 120" style="background:#FFF;border:1px solid #E2E8F0;border-radius:12px;padding:8px;">
          <rect x="6" y="6" width="28" height="28" fill="#0F172A"/><rect x="11" y="11" width="18" height="18" fill="#FFF"/><rect x="15" y="15" width="10" height="10" fill="#0F172A"/>
          <rect x="86" y="6" width="28" height="28" fill="#0F172A"/><rect x="91" y="11" width="18" height="18" fill="#FFF"/><rect x="95" y="15" width="10" height="10" fill="#0F172A"/>
          <rect x="6" y="86" width="28" height="28" fill="#0F172A"/><rect x="11" y="91" width="18" height="18" fill="#FFF"/><rect x="15" y="95" width="10" height="10" fill="#0F172A"/>
          <rect x="44" y="12" width="10" height="10" fill="#0369A1"/><rect x="62" y="12" width="14" height="10" fill="#0F172A"/>
          <rect x="44" y="34" width="22" height="10" fill="#0F172A"/><rect x="12" y="48" width="16" height="16" fill="#0369A1"/>
          <rect x="48" y="54" width="24" height="24" fill="#DC2626"/><rect x="82" y="48" width="26" height="12" fill="#0F172A"/>
          <rect x="46" y="88" width="18" height="22" fill="#0F172A"/><rect x="74" y="84" width="34" height="12" fill="#0369A1"/>
          <rect x="84" y="102" width="24" height="10" fill="#0F172A"/>
        </svg>
        <p class="mt-8"><strong>${store.userName}</strong> (${p.age} thn · Gol. ${store.bloodType})</p>
        <p class="caption">${flags.join(" · ") || "Tidak ada catatan kronis"}</p>
        <p class="caption" style="color:#991B1B;font-weight:700;margin-top:4px;">Alergi: ${(p.drug_allergies || []).join(", ") || "Tidak ada"}</p>
        <p class="caption mt-4">Kontak Darurat: ${store.emergencyContact}</p>
      </div>
    `
  );
}
document.getElementById("openQrFromHomeBtn").addEventListener("click", showQrMedicalIdModal);
document.getElementById("profOpenQrBtn").addEventListener("click", showQrMedicalIdModal);

// =========================================================================
// 05 SMARTWATCH & ISOLATIONFOREST ANOMALY
// =========================================================================
async function runWearableScenario() {
  const sid = document.getElementById("watchScenarioSelect").value;
  const res = await fetch(`/api/wearable/scenario/${sid}`);
  const data = await res.json();
  latestWatchData = data;

  // Show peak/interesting reading from scenario
  const pts = data.points;
  const alertPt = pts.find((p) => p.status === "ANOMALY_ALERT") || pts[Math.floor(pts.length * 0.6)];

  document.getElementById("wHrVal").textContent = `${Math.round(alertPt.heart_rate_bpm)} bpm`;
  document.getElementById("homeHrVal").textContent = `${Math.round(alertPt.heart_rate_bpm)} bpm`;
  document.getElementById("wSpo2Val").textContent = `${alertPt.spo2_pct.toFixed(0)}%`;

  const hrSub = document.getElementById("wHrSub");
  const isDanger = data.escalation.suggest_sos;
  hrSub.textContent = isDanger ? "Anomali saat diam!" : (alertPt.status === "EXERCISE_NORMAL" ? "Olahraga (Normal)" : "Baseline Normal");
  hrSub.className = "v-sub" + (isDanger ? " danger" : "");

  const spo2Sub = document.getElementById("wSpo2Sub");
  spo2Sub.textContent = alertPt.spo2_pct < 92 ? "Saturasi Rendah!" : "Normal (>95%)";
  spo2Sub.className = "v-sub" + (alertPt.spo2_pct < 92 ? " danger" : "");

  document.getElementById("wActSub").textContent = alertPt.activity_spm > 80 ? `Berlari (${Math.round(alertPt.activity_spm)} spm)` : `Istirahat (${Math.round(alertPt.activity_spm)} spm)`;

  const m = data.metrics;
  document.getElementById("wMetricsStrip").textContent =
    `Recall: ${(m.sensitivity_recall * 100).toFixed(0)}% · Spec: ${(m.specificity * 100).toFixed(0)}% · FPR: ${(m.false_positive_rate * 100).toFixed(0)}% · F1: ${(m.f1_score * 100).toFixed(0)}%`;

  const box = document.getElementById("watchConfirmBox");
  box.className = "alert-card mt-10 " + (isDanger ? "danger" : "safe");
  document.getElementById("wAlertTitle").textContent = data.escalation.title;
  document.getElementById("wAlertDesc").textContent = data.escalation.message;

  drawMobileWatchChart(pts);
}

function drawMobileWatchChart(points) {
  const c = document.getElementById("watchMobileCanvas");
  const ctx = c.getContext("2d");
  const W = c.width, H = c.height;
  ctx.fillStyle = "#F8FAFC";
  ctx.fillRect(0, 0, W, H);

  const pad = { l: 26, r: 10, t: 10, b: 18 };
  const pw = W - pad.l - pad.r, ph = H - pad.t - pad.b;
  const xOf = (i) => pad.l + (i / (points.length - 1)) * pw;
  const yOf = (v) => pad.t + ph - ((Math.max(45, Math.min(175, v)) - 45) / 130) * ph;

  // Highlight bands
  points.forEach((p, i) => {
    const x = xOf(i), bw = pw / points.length + 1;
    if (p.status === "ANOMALY_ALERT") { ctx.fillStyle = "rgba(220,38,38,0.22)"; ctx.fillRect(x - bw / 2, pad.t, bw, ph); }
    else if (p.status === "EXERCISE_NORMAL") { ctx.fillStyle = "rgba(217,119,6,0.16)"; ctx.fillRect(x - bw / 2, pad.t, bw, ph); }
    else if (p.status === "POOR_SIGNAL") { ctx.fillStyle = "rgba(100,116,139,0.20)"; ctx.fillRect(x - bw / 2, pad.t, bw, ph); }
  });

  const drawCurve = (fn, color, lw) => {
    ctx.strokeStyle = color; ctx.lineWidth = lw; ctx.beginPath();
    points.forEach((p, i) => { const x = xOf(i), y = yOf(fn(p)); i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y); });
    ctx.stroke();
  };
  drawCurve((p) => p.spo2_pct, "#15803D", 1.8);
  drawCurve((p) => p.heart_rate_bpm, "#0369A1", 2.4);

  ctx.fillStyle = "#64748B";
  ctx.font = "10px Inter, sans-serif";
  ctx.fillText("160", 2, yOf(160) + 3);
  ctx.fillText("100", 2, yOf(100) + 3);
  ctx.fillText("60", 6, yOf(60) + 3);
}

document.getElementById("watchScenarioSelect").addEventListener("change", runWearableScenario);
document.getElementById("watchSafeBtn").addEventListener("click", () => {
  openModal("Alarm Dibatalkan", "<p>Terima kasih atas konfirmasinya. Pemantauan wearable dilanjutkan secara normal.</p>");
});
document.getElementById("watchTriggerSosBtn").addEventListener("click", () => {
  dispatchEmergencySos("Konfirmasi Anomali Smartwatch AI");
});

// =========================================================================
// 06 PASIEN SOS · 07 NAKES ALERT · 08 AKSI P3K
// =========================================================================
async function dispatchEmergencySos(source, customNotes = "") {
  const notes = customNotes || `Profil: ${store.userName} (${store.profile.age} thn) · ${store.profile.anticoagulants ? "ANTIKOAGULAN" : "Standard"}`;
  const res = await fetch("/api/emergency/sos", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ trigger_source: source, location_label: "Gerbang Utama Kampus Pilot (Bandung)", notes }),
  });
  activeSosEvent = await res.json();
  logActivity(`SOS Dikirim (${activeSosEvent.event_id}) · ${source}`);
  navigateTo("s06");
}

function ensureActiveSosAndRender() {
  if (!activeSosEvent) {
    dispatchEmergencySos("Simulasi Cepat SOS");
    return;
  }
  document.getElementById("sosEventTitle").textContent = `SOS TERAKTIVASI · #${activeSosEvent.event_id}`;
  document.getElementById("sosRespondersList").innerHTML = activeSosEvent.nearby_responders
    .slice(0, 2)
    .map(
      (r) => `
      <div class="resp-item">
        <div>
          <strong style="font-size:13px;">${r.name}</strong>
          <div class="caption">${r.tier} · ${r.certification}</div>
        </div>
        <span class="eta-pill">${r.distance_m}m · ${r.eta_min} mnt</span>
      </div>`
    )
    .join("");
}

function renderNakesIncomingScreen() {
  const p = store.profile;
  document.getElementById("nakesPatientHeader").textContent = `${store.userName} · ${p.age} Tahun · Gol. ${store.bloodType}`;
  if (activeSosEvent) {
    document.getElementById("nakesIndikasi").textContent = `SUMBER: ${activeSosEvent.trigger_source.toUpperCase()}`;
    document.getElementById("nakesNotes").textContent = activeSosEvent.notes || "Segera menuju lokasi untuk pertolongan pertama.";
  }

  const bullets = [];
  if (p.anticoagulants) bullets.push(`<li style="color:#991B1B;font-weight:700;">OBAT KRITIS: Antikoagulan (Evaluasi Trombolisis IGD!)</li>`);
  if (p.insulin_or_sulfonylurea) bullets.push(`<li>Obat Diabetes: Insulin (Cek GDS — waspada hipoglikemia)</li>`);
  if (p.beta_blockers) bullets.push(`<li>Obat Jantung: Beta-Blocker (Baseline HR lebih rendah)</li>`);
  const conds = [
    p.hypertension && "Hipertensi",
    p.diabetes && "Diabetes",
    p.prior_stroke_or_tia && "Riwayat Stroke/TIA",
    p.atrial_fibrillation && "Fibrilasi Atrium",
    p.coronary_heart_disease && "Jantung Koroner",
    p.asthma_copd && "Asma/PPOK",
  ].filter(Boolean);
  bullets.push(`<li>Riwayat Penyakit: ${conds.join(", ") || "Tidak ada catatan kronis"}</li>`);
  bullets.push(`<li style="color:#991B1B;font-weight:700;">Alergi Obat: ${(p.drug_allergies || []).join(", ") || "Tidak ada"}</li>`);
  document.getElementById("nakesMedicalBullets").innerHTML = bullets.join("");
}

document.getElementById("nakesConfirmBtn").addEventListener("click", () => {
  if (activeSosEvent) {
    activeSosEvent.timeline.push({ time: "Baru saja", event: "Nakes/Penolong mengonfirmasi respons & menuju lokasi" });
  }
  logActivity("Mode Nakes: Respons dikonfirmasi & panduan P3K dibuka");
  navigateTo("s08");
});

function renderP3KScreen() {
  const items = activeSosEvent?.timeline || [
    { time: "09:41", event: "SOS diaktifkan (radius 1 km + Puskesmas/PSC 119)" },
    { time: "09:41", event: "dr. Nadia Putri menerima tugas (180m)" },
    { time: "09:42", event: "Menuju lokasi & panduan Aksi P3K aktif" },
  ];
  document.getElementById("p3kTimelineList").innerHTML = items.map((t) => `<li><strong>${t.time}</strong> · ${t.event}</li>`).join("");
}

document.getElementById("p3kFinishBtn").addEventListener("click", () => {
  logActivity("Aksi P3K selesai & serah terima ke PSC 119 dicatat");
  openModal("Serah Terima Tercatat", "<p>Kronologi Emergency Timeline telah disimpan ke Aktivitas Pengguna di halaman Profil Anda.</p>");
  navigateTo("s04");
});

// =========================================================================
// 09 EDUKASI HUB & 10 TOPIK DARURAT (CPR + MEMBER QUIZ GATE)
// =========================================================================
document.getElementById("segTesBtn").addEventListener("click", () => {
  document.getElementById("segTesBtn").classList.add("active");
  document.getElementById("segEduBtn").classList.remove("active");
  document.getElementById("eduTabTes").classList.remove("hidden");
  document.getElementById("eduTabTopik").classList.add("hidden");
});
document.getElementById("segEduBtn").addEventListener("click", () => {
  document.getElementById("segEduBtn").classList.add("active");
  document.getElementById("segTesBtn").classList.remove("active");
  document.getElementById("eduTabTopik").classList.remove("hidden");
  document.getElementById("eduTabTes").classList.add("hidden");
});

document.getElementById("eduRunHolisticBtn").addEventListener("click", () => runHolisticAndShowResult(null));

const TOPICS_DATA = {
  cpr: {
    title: "Topik Darurat: CPR / Resusitasi",
    duration: "04:15",
    steps: [
      "Pastikan lingkungan aman, tepuk bahu & cek respons napas korban.",
      "Minta orang sekitar menekan SOS / menghubungi PSC 119 & ambil AED.",
      "Lakukan kompresi dada di tengah dada (100–120x/menit, kedalaman 5–6 cm).",
    ],
  },
  choking: {
    title: "Topik Darurat: Tersedak (Heimlich)",
    duration: "03:20",
    steps: [
      "Tanyakan apakah korban bisa batuk atau berbicara.",
      "Berikan 5 tepukan punggung di antara tulang belikat.",
      "Lakukan 5 dorongan perut (abdominal thrusts) di atas pusar jika sumbatan belum keluar.",
    ],
  },
  fainting: {
    title: "Topik Darurat: Pingsan / Sinkop",
    duration: "02:50",
    steps: [
      "Baringkan korban telentang di area aman dan longgarkan pakaian ketat.",
      "Angkat kedua tungkai ~30 cm untuk membantu aliran darah ke otak.",
      "Jika tidak sadar >1 menit atau napas terganggu, segera aktifkan SOS / PSC 119.",
    ],
  },
  stroke: {
    title: "Topik Darurat: Pertolongan Stroke",
    duration: "03:45",
    steps: [
      "Lakukan skrining B.E.F.A.S.T. dan catat waktu awal gejala (Golden Window 4,5 jam).",
      "Jangan beri makan, minum, atau obat apa pun melalui mulut.",
      "Segera tekan SOS & sampaikan riwayat obat antikoagulan ke tim IGD.",
    ],
  },
};

document.querySelectorAll(".topic-card").forEach((btn) => {
  btn.addEventListener("click", () => {
    selectedTopicKey = btn.dataset.topic;
    navigateTo("s10");
  });
});

function renderTopicScreen(key) {
  const t = TOPICS_DATA[key] || TOPICS_DATA.cpr;
  const isMember = store.membershipPlan === "member";
  document.getElementById("topicTitle").textContent = t.title;
  document.getElementById("topicVideoBadge").textContent = isMember
    ? `Video Demonstrasi · ${t.duration} (Member Full)`
    : `Preview 30 Detik · Non-Member`;
  document.getElementById("topicVideoStatus").textContent = isMember
    ? "Akses Medifirst Member aktif — video penuh & kuis terbuka."
    : "Upgrade ke Medifirst Member untuk video penuh & kuis interaktif.";
  document.getElementById("topicSummaryList").innerHTML = t.steps.map((s) => `<li>${s}</li>`).join("");

  document.getElementById("topicMemberTitle").textContent = isMember
    ? "Status: Medifirst Member Aktif ✓"
    : "Status: Paket Basic (Gratis)";
  document.getElementById("topicMemberDesc").textContent = isMember
    ? "Anda dapat menonton seluruh video demonstrasi dan mengerjakan Kuis Interaktif untuk mendapatkan lencana kesiapsiagaan."
    : "Pengguna Basic hanya dapat menonton preview 30 detik. Aktifkan Medifirst Member untuk membuka kuis interaktif.";

  const actBtn = document.getElementById("topicPrimaryActionBtn");
  actBtn.textContent = isMember ? "Kerjakan Kuis Interaktif (Member)" : "Buka Kuis (Upgrade ke Member)";
}

document.getElementById("topicPlayBtn").addEventListener("click", () => {
  const isMember = store.membershipPlan === "member";
  document.getElementById("topicVideoStatus").textContent = isMember
    ? "▶ Memutar video demonstrasi penuh (simulasi)..."
    : "▶ Memutar preview 30 detik (Paket Basic)...";
});

document.getElementById("topicPrimaryActionBtn").addEventListener("click", () => {
  if (store.membershipPlan !== "member") {
    navigateTo("s16");
    return;
  }
  openModal(
    "Kuis Interaktif P3K (Medifirst Member)",
    `
      <div class="quiz-q">
        <strong>1. Berapa kecepatan kompresi dada CPR yang dianjurkan?</strong>
        <label class="quiz-opt"><input type="radio" name="q1" value="1" checked /> 100–120 kali per menit</label>
        <label class="quiz-opt"><input type="radio" name="q1" value="0" /> 40–60 kali per menit</label>
      </div>
      <div class="quiz-q">
        <strong>2. Apa yang TIDAK boleh diberikan pada dugaan stroke akut?</strong>
        <label class="quiz-opt"><input type="radio" name="q2" value="1" checked /> Makanan, minuman, atau obat lewat mulut</label>
        <label class="quiz-opt"><input type="radio" name="q2" value="0" /> Bantuan menghubungi PSC 119</label>
      </div>
      <button class="btn btn-primary full" id="submitQuizModalBtn">Submit Jawaban Kuis</button>
    `
  );
  document.getElementById("submitQuizModalBtn").addEventListener("click", () => {
    const s1 = Number(document.querySelector('input[name="q1"]:checked')?.value || 0);
    const s2 = Number(document.querySelector('input[name="q2"]:checked')?.value || 0);
    const pct = Math.round(((s1 + s2) / 2) * 100);
    logActivity(`Kuis Edukasi selesai (${selectedTopicKey.toUpperCase()}) · Skor ${pct}%`);
    openModal("Hasil Kuis Interaktif", `<p><strong>Skor Anda: ${pct}%</strong></p><p class="mt-6">Selamat! Penyelesaian edukasi ini otomatis dicatat pada Aktivitas Pengguna di halaman Profil Anda.</p>`);
  });
});

// =========================================================================
// 11 SEQUENTIAL B.E.F.A.S.T. LIVE AI RUNNER (REAL CAM + REAL MIC)
// =========================================================================
let bfState = { sessionId: null, language: "id", armSec: 8, refPhrase: "", step: "B", done: new Set(), busy: false };
let bfVideoStream = null;
let bfAudioStream = null;

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function stopBefastMedia() {
  if (bfVideoStream) { bfVideoStream.getTracks().forEach((t) => t.stop()); bfVideoStream = null; }
  if (bfAudioStream) { bfAudioStream.getTracks().forEach((t) => t.stop()); bfAudioStream = null; }
}

document.getElementById("bfExitBtn").addEventListener("click", () => {
  stopBefastMedia();
  document.getElementById("bfSetupPane").classList.remove("hidden");
  document.getElementById("bfActivePane").classList.add("hidden");
  navigateTo("s09");
});

document.getElementById("bfTopSosBtn").addEventListener("click", () => {
  stopBefastMedia();
  dispatchEmergencySos("Tombol SOS Cepat (Saat Tes B.E.F.A.S.T.)");
});

function updateBfStepper(activeKey) {
  document.querySelectorAll("#bfStepper .bf-pill").forEach((el) => {
    const k = el.dataset.bf;
    el.classList.remove("active", "done");
    if (k === activeKey) el.classList.add("active");
    else if (bfState.done.has(k)) el.classList.add("done");
  });
}

function showBfStep(stepKey) {
  bfState.step = stepKey;
  updateBfStepper(stepKey === "ONSET" ? "T" : stepKey);
  document.getElementById("bfProgFill").style.width = "0%";
  document.getElementById("bfPhasePill").classList.add("hidden");
  document.getElementById("bfProcessingBanner").classList.add("hidden");

  const isSpeech = stepKey === "S";
  const isEyes = stepKey === "E";
  const isOnset = stepKey === "ONSET";

  document.getElementById("bfGazeBar").classList.toggle("hidden", !isEyes);
  document.getElementById("bfCamStage").classList.toggle("hidden", isSpeech || isOnset);
  document.getElementById("bfSpeechStage").classList.toggle("hidden", !isSpeech);
  document.getElementById("bfStepCard").classList.toggle("hidden", isOnset);
  document.getElementById("bfActionArea").classList.toggle("hidden", isOnset);
  document.getElementById("bfOnsetPane").classList.toggle("hidden", !isOnset);

  const meta = {
    B: {
      hdr: "Tes B.E.F.A.S.T. (1/5)",
      title: "B — Keseimbangan & Postur (5 dtk)",
      desc: "Duduk tegak atau berdiri menghadap kamera. MediaPipe Pose mengukur goyangan lateral (sway) & kemiringan bahu.",
      btn: "▶ Rekam Keseimbangan (5 dtk)",
      extra: `<label class="consent-row"><input type="checkbox" id="bfDizzyChk" /><span>Pengguna merasa pusing berputar / hampir jatuh</span></label>`,
    },
    E: {
      hdr: "Tes B.E.F.A.S.T. (2/5)",
      title: "E — Lirikan Mata & Ptosis (6 dtk)",
      desc: "Tahan kepala diam, ikuti titik biru di atas (Kiri → Tengah → Kanan) dengan bola mata.",
      btn: "▶ Mulai Pelacakan Iris (6 dtk)",
      extra: `<label class="consent-row"><input type="checkbox" id="bfVisionChk" /><span>Pandangan kabur mendadak / berbayang (ganda)</span></label>`,
    },
    F: {
      hdr: "Tes B.E.F.A.S.T. (3/5)",
      title: "F — Simetri Wajah: Netral → Senyum (5 dtk)",
      desc: "Fase 1 (2 dtk) ekspresi netral → Fase 2 (3 dtk) tersenyum lebar perlihatkan gigi (52 Neural Blendshapes).",
      btn: "▶ Mulai Tes Wajah 2-Fase (5 dtk)",
      extra: "",
    },
    A: {
      hdr: "Tes B.E.F.A.S.T. (4/5)",
      title: `A — Pronator Drift Lengan (${bfState.armSec} dtk)`,
      desc: "Angkat kedua lengan lurus ke depan setinggi bahu dan tahan. AI melacak penurunan progresif lengan.",
      btn: `▶ Mulai Uji Tahan Lengan (${bfState.armSec} dtk)`,
      extra: "",
    },
    S: {
      hdr: "Tes B.E.F.A.S.T. (5/5)",
      title: "S — Kelancaran Bicara & Audio DSP (6 dtk)",
      desc: "Tekan rekam lalu bacakan kalimat standar di atas dengan suara jelas.",
      btn: "▶ Rekam Suara WAV (6 dtk)",
      extra: `<label class="consent-row"><input type="checkbox" id="bfSlurChk" /><span>Observasi pendamping: bicara terdengar pelo / sulit dimengerti</span></label>`,
    },
  };

  if (meta[stepKey]) {
    document.getElementById("bfHeaderTitle").textContent = meta[stepKey].hdr;
    document.getElementById("bfStepTitle").textContent = meta[stepKey].title;
    document.getElementById("bfStepDesc").textContent = meta[stepKey].desc;
    document.getElementById("bfRunCurrentBtn").textContent = meta[stepKey].btn;
    document.getElementById("bfSymptomExtra").innerHTML = meta[stepKey].extra;
  } else {
    document.getElementById("bfHeaderTitle").textContent = "Step T · Waktu Gejala";
  }
}

function captureBfFrame() {
  const v = document.getElementById("bfVideo");
  if (!bfVideoStream || v.videoWidth === 0) return null;
  const c = document.getElementById("bfCanvas");
  const tw = Math.min(440, v.videoWidth);
  c.width = tw;
  c.height = Math.round(v.videoHeight * (tw / v.videoWidth));
  const ctx = c.getContext("2d");
  ctx.save(); ctx.scale(-1, 1); ctx.drawImage(v, -c.width, 0, c.width, c.height); ctx.restore();
  return c.toDataURL("image/jpeg", 0.72);
}

document.getElementById("bfStartSessionBtn").addEventListener("click", async () => {
  const language = document.getElementById("bfLangSelect").value;
  const armSec = Number(document.getElementById("bfArmDurSelect").value);
  const res = await fetch("/api/befast/session/start", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ language, arm_duration_sec: armSec }),
  });
  const data = await res.json();
  bfState = { sessionId: data.session_id, language, armSec, refPhrase: data.speech_reference_phrase, step: "B", done: new Set(), busy: false };
  document.getElementById("bfRefPhrase").textContent = `"${data.speech_reference_phrase}"`;

  document.getElementById("bfSetupPane").classList.add("hidden");
  document.getElementById("bfActivePane").classList.remove("hidden");

  try {
    bfVideoStream = await navigator.mediaDevices.getUserMedia({ video: { width: 640, height: 480, facingMode: "user" }, audio: false });
    const v = document.getElementById("bfVideo");
    v.srcObject = bfVideoStream;
    await v.play();
    v.classList.remove("hidden");
    document.getElementById("bfNoCam").classList.add("hidden");
  } catch (_) {
    document.getElementById("bfVideo").classList.add("hidden");
    document.getElementById("bfNoCam").classList.remove("hidden");
  }
  showBfStep("B");
});

document.getElementById("bfSkipCurrentBtn").addEventListener("click", async () => {
  if (bfState.busy) return;
  if (bfState.sessionId) {
    if (bfState.step === "B" && document.getElementById("bfDizzyChk")?.checked) {
      await fetch(`/api/befast/session/${bfState.sessionId}/step/balance`, {
        method: "POST", headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ frames_base64: [], dizziness_reported: true }),
      });
      bfState.done.add("B");
    } else if (bfState.step === "E" && document.getElementById("bfVisionChk")?.checked) {
      await fetch(`/api/befast/session/${bfState.sessionId}/step/eyes`, {
        method: "POST", headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ frames: [], vision_symptom_reported: true }),
      });
      bfState.done.add("E");
    } else if (bfState.step === "S" && document.getElementById("bfSlurChk")?.checked) {
      await fetch(`/api/befast/session/${bfState.sessionId}/step/speech`, {
        method: "POST", headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ companion_slurred: true }),
      });
      bfState.done.add("S");
    }
  }
  const next = { B: "E", E: "F", F: "A", A: "S", S: "ONSET" }[bfState.step];
  if (next) showBfStep(next);
});

function encodeWavB64(chunks, inSr, outSr = 16000) {
  let len = 0; chunks.forEach((c) => (len += c.length));
  const merged = new Float32Array(len);
  let off = 0; chunks.forEach((c) => { merged.set(c, off); off += c.length; });
  const ratio = inSr / outSr;
  const nLen = Math.max(1, Math.floor(merged.length / ratio));
  const pcm = new Int16Array(nLen);
  for (let i = 0; i < nLen; i++) {
    const s = Math.max(-1, Math.min(1, merged[Math.min(merged.length - 1, Math.floor(i * ratio))]));
    pcm[i] = s < 0 ? s * 0x8000 : s * 0x7fff;
  }
  const buf = new ArrayBuffer(44 + pcm.length * 2);
  const dv = new DataView(buf);
  const ws = (o, str) => { for (let i = 0; i < str.length; i++) dv.setUint8(o + i, str.charCodeAt(i)); };
  ws(0, "RIFF"); dv.setUint32(4, 36 + pcm.length * 2, true); ws(8, "WAVE"); ws(12, "fmt ");
  dv.setUint32(16, 16, true); dv.setUint16(20, 1, true); dv.setUint16(22, 1, true);
  dv.setUint32(24, outSr, true); dv.setUint32(28, outSr * 2, true); dv.setUint16(32, 2, true); dv.setUint16(34, 16, true);
  ws(36, "data"); dv.setUint32(40, pcm.length * 2, true);
  for (let i = 0; i < pcm.length; i++) dv.setInt16(44 + i * 2, pcm[i], true);
  const bytes = new Uint8Array(buf);
  let bin = ""; for (let i = 0; i < bytes.length; i += 0x8000) bin += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  return "data:audio/wav;base64," + btoa(bin);
}

document.getElementById("bfRunCurrentBtn").addEventListener("click", async () => {
  if (bfState.busy) return;
  bfState.busy = true;
  const runBtn = document.getElementById("bfRunCurrentBtn");
  runBtn.disabled = true;
  const pill = document.getElementById("bfPhasePill");
  const prog = document.getElementById("bfProgFill");
  const proc = document.getElementById("bfProcessingBanner");

  try {
    if (bfState.step === "B") {
      const frames = []; pill.classList.remove("hidden");
      for (let i = 0; i < 10; i++) {
        pill.textContent = `B · Tahan postur tegak (${Math.ceil((10 - i) / 2)} dtk)`;
        prog.style.width = `${((i + 1) / 10) * 100}%`;
        const f = captureBfFrame(); if (f) frames.push(f);
        await sleep(500);
      }
      proc.classList.remove("hidden");
      await fetch(`/api/befast/session/${bfState.sessionId}/step/balance`, {
        method: "POST", headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ frames_base64: frames, dizziness_reported: !!document.getElementById("bfDizzyChk")?.checked }),
      });
      bfState.done.add("B"); showBfStep("E");
    } else if (bfState.step === "E") {
      const tagged = []; pill.classList.remove("hidden");
      const dot = document.getElementById("bfGazeDot");
      const phases = [["left", "Lirik KIRI"], ["center", "Lihat TENGAH"], ["right", "Lirik KANAN"]];
      let k = 0;
      for (const [pos, lbl] of phases) {
        dot.className = `gaze-dot pos-${pos}`;
        pill.textContent = `E · ${lbl}`;
        await sleep(320);
        for (let i = 0; i < 4; i++) {
          k++; prog.style.width = `${(k / 12) * 100}%`;
          const f = captureBfFrame(); if (f) tagged.push({ target: pos, image_base64: f });
          await sleep(420);
        }
      }
      proc.classList.remove("hidden");
      await fetch(`/api/befast/session/${bfState.sessionId}/step/eyes`, {
        method: "POST", headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ frames: tagged, vision_symptom_reported: !!document.getElementById("bfVisionChk")?.checked }),
      });
      bfState.done.add("E"); showBfStep("F");
    } else if (bfState.step === "F") {
      const neut = [], smile = []; pill.classList.remove("hidden");
      for (let i = 0; i < 4; i++) {
        pill.textContent = `Fase 1/2: Wajah NETRAL (${2 - Math.floor(i / 2)} dtk)`;
        prog.style.width = `${((i + 1) / 10) * 100}%`;
        const f = captureBfFrame(); if (f) neut.push(f);
        await sleep(500);
      }
      for (let i = 0; i < 6; i++) {
        pill.textContent = `Fase 2/2: TERSENYUM LEBAR! (${3 - Math.floor(i / 2)} dtk)`;
        prog.style.width = `${((4 + i + 1) / 10) * 100}%`;
        const f = captureBfFrame(); if (f) smile.push(f);
        await sleep(500);
      }
      proc.classList.remove("hidden");
      await fetch(`/api/befast/session/${bfState.sessionId}/step/face`, {
        method: "POST", headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ neutral_frames_base64: neut, smile_frames_base64: smile }),
      });
      bfState.done.add("F"); showBfStep("A");
    } else if (bfState.step === "A") {
      pill.classList.remove("hidden");
      pill.textContent = "Bersiap... Angkat kedua lengan setinggi bahu!";
      await sleep(1400);
      const total = bfState.armSec * 2;
      const timed = []; const t0 = performance.now();
      for (let i = 0; i < total; i++) {
        const elap = (performance.now() - t0) / 1000;
        pill.textContent = `A · Tahan lengan stabil (${Math.max(1, Math.ceil(bfState.armSec - elap))} dtk)`;
        prog.style.width = `${((i + 1) / total) * 100}%`;
        const f = captureBfFrame(); if (f) timed.push({ t_sec: Number(elap.toFixed(2)), image_base64: f });
        await sleep(500);
      }
      proc.classList.remove("hidden");
      await fetch(`/api/befast/session/${bfState.sessionId}/step/arms`, {
        method: "POST", headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ frames: timed }),
      });
      bfState.done.add("A"); showBfStep("S");
    } else if (bfState.step === "S") {
      let wavB64 = null, transcript = "";
      try {
        bfAudioStream = await navigator.mediaDevices.getUserMedia({ audio: true, video: false });
        const ac = new (window.AudioContext || window.webkitAudioContext)();
        const src = ac.createMediaStreamSource(bfAudioStream);
        const procNode = ac.createScriptProcessor(4096, 1, 1);
        const chunks = [];
        const wc = document.getElementById("bfWaveCanvas"), wctx = wc.getContext("2d");
        procNode.onaudioprocess = (ev) => {
          const ch = ev.inputBuffer.getChannelData(0);
          const cp = new Float32Array(ch.length); cp.set(ch); chunks.push(cp);
          wctx.fillStyle = "#0F172A"; wctx.fillRect(0, 0, wc.width, wc.height);
          wctx.strokeStyle = "#38BDF8"; wctx.lineWidth = 2; wctx.beginPath();
          const st = Math.max(1, Math.floor(cp.length / wc.width));
          for (let x = 0; x < wc.width; x++) {
            const y = wc.height / 2 + (cp[x * st] || 0) * 32;
            x === 0 ? wctx.moveTo(x, y) : wctx.lineTo(x, y);
          }
          wctx.stroke();
        };
        src.connect(procNode); procNode.connect(ac.destination);

        const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
        let rec = null;
        if (SR) {
          rec = new SR();
          rec.lang = bfState.language === "en" ? "en-US" : "id-ID";
          rec.continuous = true; rec.interimResults = true;
          rec.onresult = (e) => {
            let txt = ""; for (let i = 0; i < e.results.length; i++) txt += e.results[i][0].transcript + " ";
            transcript = txt.trim();
            document.getElementById("bfLiveTranscript").textContent = transcript || "Mendengarkan...";
          };
          try { rec.start(); } catch (_) {}
        }
        for (let i = 0; i < 30; i++) { prog.style.width = `${((i + 1) / 30) * 100}%`; await sleep(200); }
        if (rec) try { rec.stop(); } catch (_) {}
        procNode.disconnect(); src.disconnect();
        const sr = ac.sampleRate; await ac.close();
        bfAudioStream.getTracks().forEach((t) => t.stop()); bfAudioStream = null;
        wavB64 = encodeWavB64(chunks, sr, 16000);
      } catch (_) {}

      proc.classList.remove("hidden");
      const slurChecked = document.getElementById("bfSlurChk")?.checked;
      await fetch(`/api/befast/session/${bfState.sessionId}/step/speech`, {
        method: "POST", headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ wav_base64: wavB64, transcript: transcript || null, companion_slurred: slurChecked ? true : null }),
      });
      bfState.done.add("S"); showBfStep("ONSET");
    }
  } finally {
    bfState.busy = false;
    runBtn.disabled = false;
    proc.classList.add("hidden");
  }
});

// Step T Onset -> Finalize B.E.F.A.S.T. + Fuse with AI #2 Holistic Assessment!
document.querySelectorAll(".bf-onset-btn").forEach((btn) => {
  btn.addEventListener("click", async () => {
    const mins = btn.dataset.mins === "" ? null : Number(btn.dataset.mins);
    stopBefastMedia();
    const finRes = await fetch(`/api/befast/session/${bfState.sessionId}/finalize`, {
      method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ onset_minutes_ago: mins }),
    });
    lastBefastReport = await finRes.json();
    logActivity(`Tes B.E.F.A.S.T. AI (${lastBefastReport.session_id}) · ${lastBefastReport.flagged_count} flag`);

    // Reset Screen 11 back to setup for next run
    document.getElementById("bfSetupPane").classList.remove("hidden");
    document.getElementById("bfActivePane").classList.add("hidden");

    await runHolisticAndShowResult(bfState.sessionId);
  });
});

// =========================================================================
// 12 DUAL-AI RESULT SCREEN (STEP T + AI #1 DISEASE + AI #2 HOLISTIC FUSION)
// =========================================================================
async function runHolisticAndShowResult(befastSessionId) {
  const hr = latestWatchData ? latestWatchData.points[Math.floor(latestWatchData.points.length * 0.65)].heart_rate_bpm : 78;
  const spo2 = latestWatchData ? latestWatchData.points[Math.floor(latestWatchData.points.length * 0.65)].spo2_pct : 98.0;
  const anomScore = latestWatchData?.escalation?.suggest_sos ? 0.72 : 0.08;

  const res = await fetch("/api/ai/holistic-assessment", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      medical_profile: store.profile,
      live_vitals: {
        heart_rate_bpm: hr,
        spo2_pct: spo2,
        systolic_bp: store.profile.baseline_systolic_bp || 120,
        diastolic_bp: store.profile.baseline_diastolic_bp || 80,
        wearable_anomaly_score: anomScore,
      },
      befast_session_id: befastSessionId || null,
    }),
  });
  lastHolisticReport = await res.json();
  renderScreen12(befastSessionId ? lastBefastReport : null, lastHolisticReport);
  navigateTo("s12");
}

function renderScreen12(befastRep, holRep) {
  const banner = document.getElementById("resVerdictBanner");
  const isCrit = holRep.suggest_sos || (befastRep && befastRep.suggest_sos);
  banner.className = "emergency-top-banner " + (isCrit ? "red" : (holRep.triage_class_index >= 1 ? "blue" : "green"));

  document.getElementById("resVerdictTitle").textContent = befastRep
    ? befastRep.verdict_title
    : `AI #2 Triase: ${holRep.triage_level.replaceAll("_", " ")}`;
  document.getElementById("resVerdictSub").textContent = holRep.personalized_guidance.headline + " · Bukan diagnosis medis.";

  // Golden Window & 5-letter B.E.F.A.S.T. scorecard
  const gwCard = document.getElementById("resGoldenCard");
  const scRow = document.getElementById("resBefastScoreRow");
  const driftCard = document.getElementById("resDriftCard");

  if (befastRep) {
    gwCard.classList.remove("hidden");
    document.getElementById("resGoldenText").textContent = befastRep.golden_window.message;
    scRow.classList.remove("hidden");
    scRow.innerHTML = befastRep.scorecard
      .map((s) => {
        const cls = !s.completed ? "skip" : s.flag ? "flag" : "ok";
        const sym = !s.completed ? "–" : s.flag ? "!" : "✓";
        return `<div class="sc-pill ${cls}">${s.code} ${sym}</div>`;
      })
      .join("");

    const arm = befastRep.scorecard.find((s) => s.code === "A");
    if (arm && arm.timeseries && arm.timeseries.length >= 2) {
      driftCard.classList.remove("hidden");
      drawMiniDriftChart(arm.timeseries);
    } else {
      driftCard.classList.add("hidden");
    }
  } else {
    gwCard.classList.add("hidden");
    scRow.classList.add("hidden");
    driftCard.classList.add("hidden");
  }

  // AI #2 Explainable Risk Attribution + Medication Guardrails
  const badgeEl = document.getElementById("resAi2Badge");
  badgeEl.textContent = holRep.triage_level.replaceAll("_", " ");
  badgeEl.className = "tag-blue " + (holRep.suggest_sos ? "crit" : holRep.triage_class_index >= 1 ? "warn" : "safe");
  document.getElementById("resAi2Headline").textContent = `Model: ${holRep.model_source}`;
  document.getElementById("resXaiBars").innerHTML = (holRep.explainable_factors || [])
    .slice(0, 4)
    .map(
      (f) => `
      <div class="xai-row">
        <div class="xai-lbl"><span>${f.factor}</span><strong>${f.contribution_pct}%</strong></div>
        <div class="xai-track"><div class="xai-fill" style="width:${Math.min(100, f.contribution_pct)}%"></div></div>
      </div>`
    )
    .join("");

  document.getElementById("resMedAlerts").innerHTML = (holRep.medication_and_history_alerts || [])
    .map((a) => `<div class="med-alert-pill"><strong>${a.title}:</strong> ${a.detail}</div>`)
    .join("");

  // AI #1 Disease Analytics
  const d = holRep.ai1_disease_analytics.diseases;
  document.getElementById("resAi1Row").innerHTML = `
    <div class="dis-mini"><span>STROKE RISK</span><strong>${Math.round(d.stroke_risk.probability * 100)}%</strong></div>
    <div class="dis-mini"><span>CARDIAC RISK</span><strong>${Math.round(d.cardiac_risk.probability * 100)}%</strong></div>
    <div class="dis-mini"><span>TEKANAN DARAH</span><strong>${Math.round(d.hypertensive_screening.systolic_bp)}/${Math.round(d.hypertensive_screening.diastolic_bp)}</strong></div>
  `;
}

function drawMiniDriftChart(series) {
  const c = document.getElementById("resDriftCanvas"), ctx = c.getContext("2d");
  const W = c.width, H = c.height;
  ctx.fillStyle = "#F8FAFC"; ctx.fillRect(0, 0, W, H);
  const vals = series.flatMap((p) => [p.left, p.right]);
  const yMin = Math.min(-0.5, Math.min(...vals) - 0.1), yMax = Math.max(0.5, Math.max(...vals) + 0.1);
  const tMax = Math.max(1, series[series.length - 1].t);
  const xOf = (t) => 12 + (t / tMax) * (W - 24);
  const yOf = (v) => 10 + (H - 20) - ((v - yMin) / (yMax - yMin)) * (H - 20);
  const plot = (k, col) => {
    ctx.strokeStyle = col; ctx.lineWidth = 2.5; ctx.beginPath();
    series.forEach((p, i) => { const x = xOf(p.t), y = yOf(p[k]); i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y); });
    ctx.stroke();
  };
  plot("left", "#0369A1");
  plot("right", "#DC2626");
}

document.getElementById("resTriggerSosBtn").addEventListener("click", () => {
  const summary = lastHolisticReport ? `${lastHolisticReport.triage_level} · ${lastBefastReport ? "B.E.F.A.S.T. " + lastBefastReport.flagged_letters.join(",") : "Holistic AI #2"}` : "Escalation Dual-AI";
  dispatchEmergencySos("Eskalasi Hasil Dual-AI Medifirst", summary);
});

document.getElementById("resCopyHandoffBtn").addEventListener("click", async () => {
  const txt = (lastBefastReport ? lastBefastReport.handoff_summary_text + "\n\n" : "") + (lastHolisticReport?.paramedic_handoff_text || "");
  try { await navigator.clipboard.writeText(txt); } catch (_) {}
  openModal("Tersalin untuk PSC 119 / IGD", `<pre style="white-space:pre-wrap;font-size:11px;background:#F8FAFC;padding:10px;border-radius:10px;">${txt}</pre>`);
});

document.getElementById("resDownloadJsonBtn").addEventListener("click", () => {
  const payload = { befast_report: lastBefastReport, holistic_ai2_report: lastHolisticReport };
  const blob = new Blob([JSON.stringify(payload, null, 2)], { type: "application/json" });
  const u = URL.createObjectURL(blob);
  const a = document.createElement("a"); a.href = u; a.download = "Medifirst_DualAI_Report.json"; a.click();
  URL.revokeObjectURL(u);
});

// =========================================================================
// 13 KOMUNITAS & 14 KONSULTASI DOKTER
// =========================================================================
function renderCommunityPosts() {
  document.getElementById("communityPostsList").innerHTML = store.communityPosts
    .map(
      (p) => `
      <div class="post-card">
        <div class="row-between">
          <strong style="font-size:13px;">${p.author}</strong>
          ${p.verified ? `<span class="ver-badge">NAKES TERVERIFIKASI</span>` : ""}
        </div>
        <p class="caption mt-4">${p.body}</p>
        <div class="row-between mt-6">
          <button class="like-btn" data-like-id="${p.id}">${p.liked ? "♥" : "♡"} ${p.likes} Suka</button>
          <span class="caption">Ditinjau Moderasi</span>
        </div>
      </div>`
    )
    .join("");

  document.querySelectorAll("[data-like-id]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const post = store.communityPosts.find((p) => p.id === Number(btn.dataset.likeId));
      if (!post) return;
      post.liked = !post.liked;
      post.likes += post.liked ? 1 : -1;
      saveStore();
      renderCommunityPosts();
    });
  });
}

document.getElementById("openNewPostBtn").addEventListener("click", () => {
  openModal(
    "Buat Post Komunitas (Termoderasi)",
    `
      <textarea id="newPostBody" class="input" rows="3" placeholder="Bagikan pengalaman kesiapsiagaan P3K atau pertanyaan edukasi..."></textarea>
      <p class="caption mt-6">Catatan: Post tidak diperbolehkan memuat resep obat atau diagnosis pribadi.</p>
      <button class="btn btn-primary full mt-10" id="publishPostBtn">Kirim Post</button>
    `
  );
  document.getElementById("publishPostBtn").addEventListener("click", () => {
    const body = document.getElementById("newPostBody").value.trim();
    if (!body) return;
    store.communityPosts.unshift({ id: Date.now(), author: store.userName, verified: false, body, likes: 1, liked: true });
    saveStore();
    closeModal();
    renderCommunityPosts();
  });
});

const DOCTORS = [
  { name: "dr. Rina Wijaya, Sp.N", spec: "saraf", specLabel: "Saraf (Stroke)", exp: "11 thn · ★ 4.9", fee: "Rp 45.000" },
  { name: "dr. Hendra Kusuma, Sp.JP", spec: "jantung", specLabel: "Jantung", exp: "9 thn · ★ 4.8", fee: "Rp 50.000" },
  { name: "dr. Nadia Putri", spec: "umum", specLabel: "Dokter Umum", exp: "5 thn · ★ 4.9", fee: "Rp 25.000" },
];

function renderDoctorsList(filterSpec) {
  const list = filterSpec === "all" ? DOCTORS : DOCTORS.filter((d) => d.spec === filterSpec);
  document.getElementById("doctorsList").innerHTML = list
    .map(
      (d) => `
      <div class="doc-card">
        <strong style="font-size:14px;">${d.name}</strong>
        <div class="safe-text mt-2">● Online Sekarang · ${d.specLabel} · ${d.exp}</div>
        <div class="row-between mt-8">
          <strong>${d.fee} / sesi</strong>
          <button class="btn btn-primary sm book-doc-btn" data-doc="${d.name}">Konsultasi</button>
        </div>
      </div>`
    )
    .join("");

  document.querySelectorAll(".book-doc-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      const docName = btn.dataset.doc;
      logActivity(`Memulai konsultasi telemedisin dengan ${docName}`);
      openModal(
        `Chat Telemedisin · ${docName}`,
        `
          <div class="card blue-soft">
            <strong>Ringkasan AI #2 Otomatis Dilampirkan:</strong>
            <p class="caption mt-4">${store.userName} (${store.profile.age} thn) · ${store.profile.anticoagulants ? "Antikoagulan · " : ""}Alergi: ${(store.profile.drug_allergies || []).join(", ") || "Tidak ada"}</p>
          </div>
          <p class="mt-10"><strong>${docName}:</strong> Halo ${store.userName}, saya sudah menerima ringkasan profil medis Anda. Keluhan apa yang sedang Anda rasakan saat ini?</p>
          <p class="caption mt-10">Mitra telemedisin berizin sesuai PP No. 28 Tahun 2024.</p>
        `
      );
    });
  });
}

document.querySelectorAll("#docFilterRow .filter-pill").forEach((pill) => {
  pill.addEventListener("click", () => {
    document.querySelectorAll("#docFilterRow .filter-pill").forEach((p) => p.classList.remove("active"));
    pill.classList.add("active");
    renderDoctorsList(pill.dataset.spec);
  });
});

// =========================================================================
// 15 PROFIL · 16 MEMBERSHIP · AI MODEL REGISTRY MODAL
// =========================================================================
function renderProfileScreen() {
  const initials = store.userName.split(" ").map((w) => w[0]).join("").slice(0, 2).toUpperCase() || "MF";
  document.getElementById("profAvatar").textContent = initials;
  document.getElementById("profDisplayName").textContent = store.userName;
  const planLbl = store.membershipPlan === "member" ? "Medifirst Member" : "Paket Basic (Gratis)";
  document.getElementById("profDisplayMeta").textContent = `${planLbl} · ${store.profile.age} thn · Gol. ${store.bloodType}`;

  const p = store.profile;
  const parts = [
    p.hypertension && "Hipertensi",
    p.diabetes && "Diabetes",
    p.prior_stroke_or_tia && "Stroke/TIA",
    p.anticoagulants && "Antikoagulan",
    p.insulin_or_sulfonylurea && "Insulin",
    (p.drug_allergies || []).length && `Alergi: ${p.drug_allergies.join(", ")}`,
  ].filter(Boolean);
  document.getElementById("profMedSummaryTxt").textContent = parts.join(" · ") || "Belum ada catatan riwayat medis.";

  document.getElementById("profActivityList").innerHTML = store.activityLog
    .slice(0, 5)
    .map((a) => `<li><strong>${a.time}</strong> · ${a.text}</li>`)
    .join("");

  document.getElementById("profMemberSummary").textContent =
    store.membershipPlan === "member"
      ? `Aktif: Medifirst Member · ${store.paymentMethod}`
      : "Aktif: Paket Basic (Gratis) · Ketuk untuk upgrade";
}

document.getElementById("logoutBtn").addEventListener("click", () => navigateTo("s02"));

function renderMembershipScreen() {
  const isMem = store.membershipPlan === "member";
  document.getElementById("memActivePlanName").textContent = isMem ? "Medifirst Member (Family Plus)" : "Medifirst Basic (Gratis)";
  document.getElementById("memActivePlanSub").textContent = isMem
    ? `Rp 29.000 / bulan · ${store.paymentMethod} · Berlaku hingga 05 Jan 2027`
    : "Gratis selamanya · Fitur SOS & Tes B.E.F.A.S.T. aktif penuh";
  document.getElementById("paymentMethodSelect").value = store.paymentMethod;
}

document.getElementById("activateMemberBtn").addEventListener("click", () => {
  store.membershipPlan = "member";
  store.paymentMethod = document.getElementById("paymentMethodSelect").value;
  saveStore();
  syncMemberQuickBtn();
  logActivity(`Membership diubah ke Medifirst Member (${store.paymentMethod})`);
  renderMembershipScreen();
  openModal("Medifirst Member Aktif!", "<p>Video demonstrasi penuh dan Kuis Interaktif P3K pada halaman Edukasi kini telah terbuka.</p>");
});

document.getElementById("switchBasicBtn").addEventListener("click", () => {
  store.membershipPlan = "basic";
  saveStore();
  syncMemberQuickBtn();
  logActivity("Membership diubah ke Paket Basic (Gratis)");
  renderMembershipScreen();
});

// Live Self-Trained Model Registry Modal (Master Roadmap Showcase!)
async function openModelsModal() {
  const res = await fetch("/api/ai/models");
  const data = await res.json();
  const rows = Object.entries(data.models)
    .map(([k, v]) => `<li><strong>${k}</strong>: ${v.loaded ? "✓ Loaded" : "Fallback"} (${v.size_kb} KB)</li>`)
    .join("");
  const m1 = data.metrics?.disease_ai?.models;
  const m2 = data.metrics?.holistic_ai;
  openModal(
    "Status Model Dual-AI (Self-Trained)",
    `
      <p class="caption">Model dilatih via <code>ml_training/</code> atau Google Colab dan dimuat otomatis dari <code>models/trained/</code>.</p>
      <ul class="med-bullet-list mt-8">${rows}</ul>
      ${m1 ? `<div class="card blue-soft mt-10"><strong>Metrik AI #1:</strong> Stroke AUC ${m1.stroke_risk?.roc_auc} · Cardiac AUC ${m1.cardiac_risk?.roc_auc} · B.E.F.A.S.T. Recall ${m1.befast_classifier?.sensitivity_recall}</div>` : ""}
      ${m2 ? `<div class="card green-soft mt-8"><strong>Metrik AI #2:</strong> Accuracy ${(m2.accuracy * 100).toFixed(1)}% · Critical Recall ${(m2.critical_class_sensitivity * 100).toFixed(1)}%</div>` : ""}
      <button class="btn btn-primary full mt-12" id="reloadModelsBtn">Hot-Reload Model dari Disk</button>
    `
  );
  document.getElementById("reloadModelsBtn").addEventListener("click", async () => {
    await fetch("/api/ai/models/reload", { method: "POST" });
    openModelsModal();
  });
}

document.getElementById("openModelsModalBtn").addEventListener("click", openModelsModal);
document.getElementById("profOpenModelsBtn").addEventListener("click", openModelsModal);
document.getElementById("eduOpenModelsBtn").addEventListener("click", openModelsModal);
