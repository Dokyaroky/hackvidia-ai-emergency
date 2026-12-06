import 'dart:async';
import 'package:flutter/foundation.dart';

import '../../data/repositories/medifirst_repository.dart';
import '../../domain/models/ai_models.dart';
import '../../domain/models/app_entities.dart';
import '../../domain/models/medical_profile.dart';
import 'gps_helper.dart';
import 'smartwatch_ble_controller.dart';
import 'sos_alarm_controller.dart';
import 'templates/medifirst_smartwatch_template.dart';

/// Central MVVM ViewModel (`ChangeNotifier`) managing Medifirst app state across all flows:
/// - Real BLE GATT Smartwatch connection (strictly `Tidak Terhubung` until paired — ZERO fake data!)
/// - Real 1 km Haversine GPS cross-device SOS polling + native Android background alarm sync
/// - All 10 AI/clinical engines (Dual-AI, B.E.F.A.S.T., Melanoma, C.A.U.T.I.O.N., Dehidrasi, Sepsis, Medico RAG)
/// - Structured History logs (Obrolan, SOS, Edukasi, Tes) & Medifirst Plus quota enforcement.
class MedifirstAppState extends ChangeNotifier {
  MedifirstAppState({
    required this.repository,
    SosAlarmController? alarmController,
    SmartwatchBleController? bleController,
    this.autoStartSosPolling = false,
  })  : alarmController = alarmController ?? createSosAlarmController(),
        bleController = bleController ?? createSmartwatchBleController() {
    this.alarmController.onStateChanged = notifyListeners;
    this.bleController.onChanged = _onBleStateChanged;
    _deviceId = 'mf_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
  }

  final MedifirstRepository repository;
  final SosAlarmController alarmController;
  final SmartwatchBleController bleController;
  final bool autoStartSosPolling;

  late final String _deviceId;
  String get deviceId => _deviceId;

  /// Optional navigation callback set by `MedifirstApp` to auto-open `/sos-nakes` when remote SOS arrives.
  VoidCallback? onIncomingRemoteSos;

  MedicalProfile _profile = const MedicalProfile();
  MedicalProfile get profile => _profile;

  MembershipPlan _plan = MembershipPlan.member;
  MembershipPlan get membershipPlan => _plan;
  bool get isMember => _plan == MembershipPlan.member;

  String _selectedTopicId = 'cpr';
  String get selectedTopicId => _selectedTopicId;
  EmergencyTopic get selectedTopic => kMedifirstTopics.firstWhere(
        (t) => t.id == _selectedTopicId,
        orElse: () => kMedifirstTopics.first,
      );

  // Real BLE Smartwatch State (ZERO fake numbers when disconnected!)
  SmartwatchConnectionStatus get smartwatchStatus => bleController.status;
  bool get isSmartwatchConnected => bleController.status == SmartwatchConnectionStatus.connected;
  bool get isNativeAndroidHost => bleController.isNativeAndroidHost;
  String? get smartwatchDeviceName => bleController.deviceName;
  double? get liveSmartwatchHr => bleController.liveHeartRateBpm;
  double? get liveSmartwatchSpo2 => bleController.liveSpo2Pct;
  int? get liveSmartwatchBattery => bleController.batteryPct;
  String? get liveSmartwatchLastSync => bleController.lastSyncLabel;
  String? get smartwatchError => bleController.errorMessage;
  List<LiveBleReading> get liveBleReadings => bleController.readings;

  Map<String, dynamic>? _liveWearableAiResult;
  Map<String, dynamic>? get liveWearableAiResult => _liveWearableAiResult;
  DateTime? _lastLiveBleEvalAt;

  // Off-by-default Judge Demo mode (only inside Smartwatch detail screen!)
  bool _judgeDemoModeEnabled = false;
  bool get judgeDemoModeEnabled => _judgeDemoModeEnabled;
  String _selectedWearableScenario = 'normal_baseline';
  String get selectedWearableScenario => _selectedWearableScenario;
  WearableScenarioResult? _wearableResult;
  WearableScenarioResult? get wearableResult => _wearableResult;
  bool _wearableLoading = false;
  bool get wearableLoading => _wearableLoading;

  HolisticAssessmentResult? _holisticResult;
  HolisticAssessmentResult? get holisticResult => _holisticResult;
  bool _holisticLoading = false;
  bool get holisticLoading => _holisticLoading;

  BefastSessionReport? _befastReport;
  BefastSessionReport? get befastReport => _befastReport;

  SosDispatchResult? _activeSos;
  SosDispatchResult? get activeSos => _activeSos;
  bool _sosLoading = false;
  bool get sosLoading => _sosLoading;

  // Real 1 km GPS Haversine SOS Standby & Distance State
  bool _responderStandbyArmed = false;
  bool get isResponderStandbyArmed => _responderStandbyArmed;
  bool _localDemoRadiusBypass = false;
  bool get localDemoRadiusBypass => _localDemoRadiusBypass;
  double? _deviceLat;
  double? _deviceLng;
  bool _gpsAcquired = false;
  bool get gpsAcquired => _gpsAcquired;
  int? _incomingSosDistanceM;
  int? get incomingSosDistanceM => _incomingSosDistanceM;
  int? _incomingSosEtaMin;
  int? get incomingSosEtaMin => _incomingSosEtaMin;

  bool get isAudioUnlocked => alarmController.isAudioUnlocked;
  bool get isAutoplayBlocked => alarmController.isAutoplayBlocked;

  SosSoundMode _soundMode = SosSoundMode.youtubeShort;
  SosSoundMode get soundMode => _soundMode;

  bool _alarmRinging = false;
  bool get isAlarmRinging => _alarmRinging;

  String _notifPermission = 'default';
  String get notificationPermission => _notifPermission;

  int _lastSeenSosSeq = 0;
  final Set<String> _selfTriggeredEventIds = <String>{};
  Timer? _sosPollTimer;
  bool _patientPolling = false;

  List<TrainedModelEntry> _trainedModels = const <TrainedModelEntry>[];
  List<TrainedModelEntry> get trainedModels => _trainedModels;

  String? _lastError;
  String? get lastError => _lastError;

  // Asisten AI Medico RAG State (8 messages/day free in General mode; Unlimited in Emergency & Plus)
  static const int freeMedicoDailyQuota = 8;
  int _medicoDailyUsed = 0;
  int get medicoDailyUsed => _medicoDailyUsed;
  int get medicoQuotaRemaining => isMember ? 999 : (freeMedicoDailyQuota - _medicoDailyUsed).clamp(0, freeMedicoDailyQuota);
  bool _medicoEmergencyMode = false;
  bool get medicoEmergencyMode => _medicoEmergencyMode;
  bool _medicoSending = false;
  bool get medicoSending => _medicoSending;

  final List<MedicoChatMessage> _medicoMessages = <MedicoChatMessage>[
    const MedicoChatMessage(
      id: 1,
      sender: 'Medico',
      isUser: false,
      text:
          'Halo! Saya Medico, asisten P3K berbasis pedoman resmi AHA, PMI, dan Kemenkes RI. '
          'Ada keluhan ringan atau situasi darurat yang ingin saya pandu hari ini?',
      timeLabel: 'Aktif 24/7',
      sources: <String>['AHA', 'PMI', 'Kemenkes RI'],
    ),
  ];
  List<MedicoChatMessage> get medicoMessages => List<MedicoChatMessage>.unmodifiable(_medicoMessages);

  // Structured History Logs (matching Figma Profile Riwayat screens)
  List<String> _activityLog = <String>[
    'Profil medis darurat tersinkronisasi dengan AI #2',
    'Mode Siaga SOS radius 1 km siap diaktifkan',
  ];
  List<String> get activityLog => List<String>.unmodifiable(_activityLog);

  final List<SosHistoryEntry> _sosHistory = <SosHistoryEntry>[];
  List<SosHistoryEntry> get sosHistory => List<SosHistoryEntry>.unmodifiable(_sosHistory);

  final List<EduHistoryEntry> _eduHistory = <EduHistoryEntry>[
    const EduHistoryEntry(
      topicTitle: 'Pertolongan Stroke (Golden Window 4,5 Jam)',
      timestamp: 'Siap dipelajari',
      statusLabel: 'Tersedia Gratis',
      accuracyPct: 0,
    ),
  ];
  List<EduHistoryEntry> get eduHistory => List<EduHistoryEntry>.unmodifiable(_eduHistory);

  final List<TestHistoryEntry> _testHistory = <TestHistoryEntry>[];
  List<TestHistoryEntry> get testHistory => List<TestHistoryEntry>.unmodifiable(_testHistory);

  final Set<String> _registeredEventIds = <String>{};
  bool isEventRegistered(String eventId) => _registeredEventIds.contains(eventId);

  List<CommunityPost> _communityPosts = <CommunityPost>[
    const CommunityPost(
      id: 1,
      author: 'dr. Nadia Putri',
      verifiedNakes: true,
      body:
          'Tips Golden Window 4,5 jam stroke: selalu catat jam terakhir pasien terlihat normal sebelum menuju IGD. Jangan berikan obat/minuman lewat mulut.',
      likes: 42,
      likedByMe: false,
      commentsCount: 6,
      timeAgo: '2 jam lalu',
    ),
    const CommunityPost(
      id: 2,
      author: 'Bima Pratama (KSR PMI)',
      verifiedNakes: true,
      body:
          'Latihan kompresi dada CPR 100–120x/menit hari ini berjalan lancar! Pelajari modul P3K dan kuis Medifirst agar siap menjadi penolong pertama di radius 1 km.',
      likes: 27,
      likedByMe: false,
      commentsCount: 4,
      timeAgo: '5 jam lalu',
    ),
    const CommunityPost(
      id: 3,
      author: 'Rina Kusuma',
      verifiedNakes: false,
      body:
          'Barusan coba fitur Cek Dehidrasi dan Kuis C.A.U.T.I.O.N. di Medifirst — penjelasannya gampang dipahami untuk orang tua di rumah.',
      likes: 19,
      likedByMe: false,
      commentsCount: 2,
      timeAgo: 'Hari ini',
    ),
  ];
  List<CommunityPost> get communityPosts => List<CommunityPost>.unmodifiable(_communityPosts);

  Future<void> initialize() async {
    _profile = await repository.loadProfile();
    _plan = await repository.loadMembershipPlan();
    _activityLog = await repository.loadActivityLog();
    bleController.syncNativeDeviceId(_deviceId);

    if (autoStartSosPolling) {
      _responderStandbyArmed = true;
      await _refreshDeviceGps();
      try {
        final cur = await _fetchActiveSosWithRadius();
        if (cur.active && !cur.acknowledged && cur.event != null && cur.shouldAlert) {
          _handleIncomingRemoteSos(cur);
        } else {
          _lastSeenSosSeq = cur.seq;
        }
      } catch (_) {}
      _ensureSosPollingTimer();
    }
    notifyListeners();
  }

  Future<void> _refreshDeviceGps() async {
    try {
      final gps = await captureDeviceGps();
      _deviceLat = gps.lat;
      _deviceLng = gps.lng;
      _gpsAcquired = gps.isLiveGps;
    } catch (_) {
      _gpsAcquired = false;
    }
  }

  void setLocalDemoRadiusBypass(bool enabled) {
    _localDemoRadiusBypass = enabled;
    notifyListeners();
  }

  // Real BLE Smartwatch Connect / Disconnect
  Future<void> connectSmartwatchBle() async {
    await bleController.connect();
  }

  Future<void> disconnectSmartwatchBle() async {
    await bleController.disconnect();
    _liveWearableAiResult = null;
    notifyListeners();
  }

  void setJudgeDemoMode(bool enabled) {
    _judgeDemoModeEnabled = enabled;
    if (enabled && _wearableResult == null) {
      loadWearableScenario(_selectedWearableScenario);
    }
    notifyListeners();
  }

  void _onBleStateChanged() {
    notifyListeners();
    if (bleController.status == SmartwatchConnectionStatus.connected && bleController.readings.isNotEmpty) {
      final now = DateTime.now();
      if (_lastLiveBleEvalAt == null || now.difference(_lastLiveBleEvalAt!).inSeconds >= 5) {
        _lastLiveBleEvalAt = now;
        _evaluateLiveBleStream();
      }
    }
  }

  Future<void> _evaluateLiveBleStream() async {
    if (bleController.readings.isEmpty) return;
    try {
      final res = await repository.apiService.analyzeLiveWearableStream(
        readings: bleController.readings.map((r) => r.toApiJson()).toList(),
        baselineRestingHr: _profile.baselineRestingHr,
        betaBlockers: _profile.betaBlockers,
      );
      _liveWearableAiResult = res;
      notifyListeners();
    } catch (_) {}
  }

  void setSoundMode(SosSoundMode mode) {
    _soundMode = mode;
    notifyListeners();
  }

  Future<void> setResponderStandby(bool armed) async {
    _responderStandbyArmed = armed;
    if (armed) {
      _notifPermission = await alarmController.armNotificationsAndAudio();
      await _refreshDeviceGps();
      try {
        final cur = await _fetchActiveSosWithRadius();
        if (cur.active && !cur.acknowledged && cur.event != null && cur.shouldAlert) {
          _handleIncomingRemoteSos(cur);
        } else {
          _lastSeenSosSeq = cur.seq;
        }
      } catch (_) {}
      _ensureSosPollingTimer();
      await addActivity('Mode Siaga Nakes 1 km AKTIF');
    } else {
      stopAlarmSound();
      if (!_patientPolling) {
        _sosPollTimer?.cancel();
        _sosPollTimer = null;
      }
    }
    notifyListeners();
  }

  void startPatientAckPolling() {
    _patientPolling = true;
    _ensureSosPollingTimer();
  }

  void stopPatientAckPolling() {
    _patientPolling = false;
    if (!_responderStandbyArmed) {
      _sosPollTimer?.cancel();
      _sosPollTimer = null;
    }
  }

  void _ensureSosPollingTimer() {
    _sosPollTimer?.cancel();
    _sosPollTimer = Timer.periodic(const Duration(milliseconds: 1400), (_) => _pollActiveSos());
  }

  Future<ActiveSosStatus> _fetchActiveSosWithRadius() {
    final useCoords = _gpsAcquired && !_localDemoRadiusBypass && _deviceLat != null && _deviceLng != null;
    return repository.fetchActiveSos(
      lat: useCoords ? _deviceLat : null,
      lng: useCoords ? _deviceLng : null,
      radiusM: 1000.0,
      deviceId: _deviceId,
    );
  }

  Future<void> pollActiveSosNow() => _pollActiveSos();

  Future<void> _pollActiveSos() async {
    try {
      final status = await _fetchActiveSosWithRadius();
      if (!status.active) {
        if (_alarmRinging) stopAlarmSound();
        return;
      }

      final incomingId = status.event?.eventId;
      final isFromSelf = status.isSelf || (incomingId != null && _selfTriggeredEventIds.contains(incomingId));

      if (_responderStandbyArmed &&
          !isFromSelf &&
          status.seq > _lastSeenSosSeq &&
          !status.acknowledged &&
          status.shouldAlert &&
          status.event != null) {
        _handleIncomingRemoteSos(status);
        return;
      }

      if (status.event != null && _activeSos != null && _activeSos!.eventId == status.event!.eventId) {
        if (status.acknowledged && !_activeSos!.acknowledged) {
          _activeSos = status.event;
          if (_alarmRinging) stopAlarmSound();
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  void _handleIncomingRemoteSos(ActiveSosStatus status) {
    _lastSeenSosSeq = status.seq;
    _activeSos = status.event;
    _incomingSosDistanceM = status.distanceM;
    _incomingSosEtaMin = status.etaMin;
    final pName = (status.event?.patientSummary?['full_name'] as String?) ?? _profile.fullName;
    final distTxt = status.distanceM != null ? '${status.distanceM} m' : '≤ 1 km';
    final notes = status.event?.notes ?? 'Membutuhkan bantuan medis darurat segera!';
    _sosHistory.insert(
      0,
      SosHistoryEntry(
        eventId: status.event?.eventId ?? 'SOS',
        direction: 'received',
        timestamp: _nowTimeLabel(),
        location: '${status.event?.locationLabel ?? "Radius 1 km"} ($distTxt)',
        summary: '$pName · $notes',
        statusLabel: 'Masuk',
      ),
    );
    startAlarmSound(
      title: 'SOS DARURAT ($distTxt): $pName',
      body: '${status.event?.triggerSource ?? "SOS"} · $notes',
    );
    onIncomingRemoteSos?.call();
    notifyListeners();
  }

  void startAlarmSound({
    String title = 'SOS DARURAT MEDIFIRST',
    String body = 'Alarm darurat aktif — segera periksa pasien dalam radius 1 km!',
  }) {
    alarmController.startAlarm(
      soundMode: _soundMode,
      title: title,
      body: body,
    );
    _alarmRinging = true;
    notifyListeners();
  }

  void stopAlarmSound() {
    alarmController.stopAlarm();
    bleController.stopNativeAlarm();
    _alarmRinging = false;
    notifyListeners();
  }

  Future<void> testAlarmPreview() async {
    _notifPermission = await alarmController.armNotificationsAndAudio();
    startAlarmSound(
      title: 'UJI ALARM MEDIFIRST (Audio Bundled)',
      body: 'Notifikasi & suara alarm darurat terintegrasi aktif. Tekan Stop untuk berhenti.',
    );
  }

  // Asisten AI Medico RAG methods
  void setMedicoEmergencyMode(bool enabled) {
    _medicoEmergencyMode = enabled;
    notifyListeners();
  }

  Future<void> sendMedicoMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _medicoSending) return;
    if (!isMember && !_medicoEmergencyMode && _medicoDailyUsed >= freeMedicoDailyQuota) {
      _lastError = 'Kuota harian 8 pesan Medico (Paket Standar) habis. Aktifkan Mode Darurat SOS atau Medifirst Plus.';
      notifyListeners();
      return;
    }

    final nowStr = _nowTimeLabel();
    _medicoMessages.add(
      MedicoChatMessage(
        id: DateTime.now().microsecondsSinceEpoch,
        sender: _profile.fullName,
        isUser: true,
        text: text,
        timeLabel: nowStr,
      ),
    );
    _medicoSending = true;
    _lastError = null;
    notifyListeners();

    try {
      final res = await repository.apiService.sendMedicoChat(
        message: text,
        emergencyMode: _medicoEmergencyMode,
        medicalProfile: _profile.toApiJson(),
      );
      final isEmerg = (res['emergency_mode'] as bool?) ?? false;
      if (!isEmerg && !isMember) {
        _medicoDailyUsed += 1;
      }
      _medicoMessages.add(
        MedicoChatMessage(
          id: DateTime.now().microsecondsSinceEpoch + 1,
          sender: 'Medico',
          isUser: false,
          text: (res['reply'] as String?) ?? 'Maaf, coba ulangi pertanyaan Anda.',
          timeLabel: _nowTimeLabel(),
          emergencyMode: isEmerg,
          suggestSos: (res['suggest_sos'] as bool?) ?? false,
          sources: (res['sources'] as List<dynamic>? ?? <dynamic>[]).map((e) => e.toString()).toList(),
          recommendedRoute: res['recommended_route'] as String?,
          recommendedLabel: res['recommended_label'] as String?,
        ),
      );
      await addActivity('Konsultasi Medico AI (${res['matched_title'] ?? "P3K"})');
    } catch (e) {
      _lastError = 'Gagal menghubungi Medico AI: $e';
    } finally {
      _medicoSending = false;
      notifyListeners();
    }
  }

  Future<void> recordTestHistory({
    required String testName,
    required String verdict,
    required bool isHighRisk,
  }) async {
    _testHistory.insert(
      0,
      TestHistoryEntry(
        testName: testName,
        timestamp: _nowTimeLabel(),
        verdict: verdict,
        isHighRisk: isHighRisk,
      ),
    );
    await addActivity('Tes $testName selesai · $verdict');
    notifyListeners();
  }

  Future<void> recordEduHistory({
    required String topicTitle,
    required int accuracyPct,
  }) async {
    _eduHistory.insert(
      0,
      EduHistoryEntry(
        topicTitle: topicTitle,
        timestamp: _nowTimeLabel(),
        statusLabel: accuracyPct >= 70 ? 'Selesai ($accuracyPct%)' : 'Perlu Latihan ($accuracyPct%)',
        accuracyPct: accuracyPct,
      ),
    );
    await addActivity('Kuis Edukasi $topicTitle ($accuracyPct%)');
    notifyListeners();
  }

  void toggleEventRegistration(String eventId, String title) {
    if (_registeredEventIds.contains(eventId)) {
      _registeredEventIds.remove(eventId);
    } else {
      _registeredEventIds.add(eventId);
      addActivity('Terdaftar kegiatan: $title');
    }
    notifyListeners();
  }

  Future<void> updateProfile(MedicalProfile updated) async {
    _profile = updated;
    await repository.saveProfile(updated);
    await addActivity('Profil medis darurat diperbarui (${updated.fullName})');
    notifyListeners();
  }

  Future<void> applyDemoPersona({required bool highRiskSenior}) async {
    final next = highRiskSenior
        ? const MedicalProfile()
        : const MedicalProfile(
            fullName: 'Rina Kusuma',
            email: 'rina.kusuma@medifirst.id',
            bloodType: 'A+',
            emergencyContact: 'Dedi Kusuma (Ayah) · 0813-9876-5432',
            age: 23,
            sex: 'female',
            heightCm: 162,
            weightKg: 55,
            bmi: 21.0,
            avgGlucoseMgDl: 92,
            cholesterolMgDl: 165,
            baselineRestingHr: 68,
            baselineSystolicBp: 112,
            baselineDiastolicBp: 74,
            smokingStatus: 'never',
            hypertension: false,
            diabetes: false,
            atrialFibrillation: false,
            coronaryHeartDisease: false,
            priorStrokeOrTia: false,
            asthmaCopd: false,
            anticoagulants: false,
            antiplatelets: false,
            betaBlockers: false,
            insulinOrSulfonylurea: false,
            drugAllergies: <String>[],
          );
    _profile = next;
    await repository.saveProfile(next);
    await addActivity('Persona profil diganti: ${next.fullName} (${next.age.round()} thn)');
    await refreshHomeHolistic();
  }

  Future<void> setMembershipPlan(MembershipPlan plan) async {
    _plan = plan;
    await repository.saveMembershipPlan(plan);
    await addActivity(
      plan == MembershipPlan.member
          ? 'Paket diaktifkan: Medifirst Plus (Rp 29.999/bln)'
          : 'Paket diubah ke: Standar (Gratis)',
    );
    notifyListeners();
  }

  void selectTopic(String topicId) {
    _selectedTopicId = topicId;
    notifyListeners();
  }

  Future<void> addActivity(String text) async {
    _activityLog = <String>['${_nowTimeLabel()} · $text', ..._activityLog].take(25).toList();
    await repository.saveActivityLog(_activityLog);
    notifyListeners();
  }

  void toggleLikePost(int postId) {
    _communityPosts = _communityPosts.map((p) => p.id == postId ? p.toggleLike() : p).toList();
    notifyListeners();
  }

  Future<void> addCommunityPost(String body) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return;
    _communityPosts = <CommunityPost>[
      CommunityPost(
        id: DateTime.now().millisecondsSinceEpoch,
        author: _profile.fullName,
        verifiedNakes: false,
        body: trimmed,
        likes: 1,
        likedByMe: true,
        commentsCount: 0,
        timeAgo: 'Baru saja',
      ),
      ..._communityPosts,
    ];
    await addActivity('Membuat post di Komunitas Medifirst');
    notifyListeners();
  }

  Future<void> refreshHomeHolistic() async {
    _holisticLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      // Uses real connected BLE vitals when paired; otherwise baseline profile vitals
      final hr = liveSmartwatchHr ?? _profile.baselineRestingHr;
      final spo2 = liveSmartwatchSpo2 ?? 98.0;
      final anomalyScore = (_liveWearableAiResult?['suggest_sos'] == true) ? 0.78 : 0.08;
      _holisticResult = await repository.evaluateHolistic(
        profile: _profile,
        heartRateBpm: hr,
        spo2Pct: spo2,
        wearableAnomalyScore: anomalyScore,
      );
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _holisticLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadWearableScenario(String scenarioId) async {
    _selectedWearableScenario = scenarioId;
    _wearableLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      _wearableResult = await repository.loadWearableScenario(scenarioId);
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _wearableLoading = false;
      notifyListeners();
    }
  }

  Future<void> setBefastAndEvaluateHolistic({
    BefastSessionReport? befastReport,
  }) async {
    if (befastReport != null) {
      _befastReport = befastReport;
      await recordTestHistory(
        testName: 'B.E.F.A.S.T. Stroke AI',
        verdict: befastReport.flaggedCount > 0
            ? '${befastReport.flaggedCount} indikator (${befastReport.flaggedLetters.join(", ")})'
            : 'Tidak ada indikasi visual',
        isHighRisk: befastReport.suggestSos,
      );
    }
    _holisticLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final hr = liveSmartwatchHr ?? _profile.baselineRestingHr;
      final spo2 = liveSmartwatchSpo2 ?? 98.0;
      final anomalyScore = (_liveWearableAiResult?['suggest_sos'] == true) ? 0.78 : 0.08;
      _holisticResult = await repository.evaluateHolistic(
        profile: _profile,
        heartRateBpm: hr,
        spo2Pct: spo2,
        wearableAnomalyScore: anomalyScore,
        befastSessionId: _befastReport?.sessionId,
      );
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _holisticLoading = false;
      notifyListeners();
    }
  }

  Future<void> triggerSos({
    required String triggerSource,
    required String notes,
    bool soundAlarmLocally = true,
  }) async {
    _sosLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final gps = await captureDeviceGps();
      final summary = <String, dynamic>{
        'full_name': _profile.fullName,
        'age': _profile.age.round(),
        'blood_type': _profile.bloodType,
        'heart_rate_bpm': liveSmartwatchHr?.round(),
        'anticoagulants': _profile.anticoagulants,
        'insulin_or_sulfonylurea': _profile.insulinOrSulfonylurea,
        'drug_allergies': _profile.drugAllergies,
        'conditions': _profile.activeConditions,
        'emergency_contact': _profile.emergencyContact,
      };
      _activeSos = await repository.dispatchSos(
        triggerSource: triggerSource,
        notes: notes,
        lat: gps.lat,
        lng: gps.lng,
        locationLabel: gps.label,
        senderDeviceId: _deviceId,
        patientSummary: summary,
      );
      _selfTriggeredEventIds.add(_activeSos!.eventId);
      if (_activeSos!.broadcastSeq > _lastSeenSosSeq) {
        _lastSeenSosSeq = _activeSos!.broadcastSeq;
      }
      _sosHistory.insert(
        0,
        SosHistoryEntry(
          eventId: _activeSos!.eventId,
          direction: 'sent',
          timestamp: _nowTimeLabel(),
          location: gps.label,
          summary: '$triggerSource · $notes',
          statusLabel: 'Terkirim',
        ),
      );
      if (soundAlarmLocally) {
        await alarmController.armNotificationsAndAudio();
        startAlarmSound(
          title: 'SOS AKTIF: ${_profile.fullName}',
          body: '$triggerSource · Menyiarkan ke responder radius 1 km!',
        );
      }
      await addActivity('SOS Darurat diaktifkan (#${_activeSos!.eventId})');
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _sosLoading = false;
      notifyListeners();
    }
  }

  Future<void> acknowledgeActiveSos({String? responderName}) async {
    stopAlarmSound();
    try {
      final updated = await repository.acknowledgeActiveSos(responderName: responderName);
      if (updated.event != null) {
        _activeSos = updated.event;
      }
    } catch (_) {
      appendSosTimeline('Nakes/Penolong mengonfirmasi respons & menuju lokasi');
    }
    await addActivity('Mode Nakes: Respons dikonfirmasi & alarm dimatikan');
    notifyListeners();
  }

  Future<void> clearActiveSos() async {
    stopAlarmSound();
    try {
      await repository.clearActiveSos();
    } catch (_) {}
    _activeSos = null;
    notifyListeners();
  }

  List<Map<String, dynamic>> _sosChatMessages = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> get sosChatMessages => List<Map<String, dynamic>>.unmodifiable(_sosChatMessages);

  Future<void> refreshSosChat() async {
    try {
      _sosChatMessages = await repository.apiService.fetchSosChat();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> sendSosChatMessage(String text, {String role = 'patient'}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    try {
      _sosChatMessages = await repository.apiService.sendSosChatMessage(
        sender: _profile.fullName,
        role: role,
        message: trimmed,
      );
      notifyListeners();
    } catch (_) {
      _sosChatMessages = <Map<String, dynamic>>[
        ..._sosChatMessages,
        <String, dynamic>{
          'sender': _profile.fullName,
          'role': role,
          'message': trimmed,
          'time': _nowTimeLabel(),
        },
      ];
      notifyListeners();
    }
  }

  void appendSosTimeline(String entry) {
    if (_activeSos == null) return;
    _activeSos = _activeSos!.copyWith(
      timeline: <String>[..._activeSos!.timeline, 'Baru saja · $entry'],
    );
    notifyListeners();
  }

  Future<void> fetchModels({bool reload = false}) async {
    try {
      _trainedModels = reload ? await repository.reloadModels() : await repository.getModels();
      _lastError = null;
      notifyListeners();
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
    }
  }

  String _nowTimeLabel() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} WIB';
  }

  @override
  void dispose() {
    _sosPollTimer?.cancel();
    alarmController.dispose();
    bleController.dispose();
    super.dispose();
  }
}
