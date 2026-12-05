import 'dart:async';
import 'package:flutter/foundation.dart';

import '../../data/repositories/medifirst_repository.dart';
import '../../domain/models/ai_models.dart';
import '../../domain/models/app_entities.dart';
import '../../domain/models/medical_profile.dart';
import 'gps_helper.dart';
import 'sos_alarm_controller.dart';

/// Central MVVM ViewModel (`ChangeNotifier`) managing Medifirst app state across all 16 screens,
/// including real-time cross-device SOS polling, YouTube PbVG9IIgqCQ alarm sound, and OS notifications.
class MedifirstAppState extends ChangeNotifier {
  MedifirstAppState({
    required this.repository,
    SosAlarmController? alarmController,
    this.autoStartSosPolling = false,
  }) : alarmController = alarmController ?? createSosAlarmController() {
    this.alarmController.onStateChanged = notifyListeners;
  }

  final MedifirstRepository repository;
  final SosAlarmController alarmController;
  final bool autoStartSosPolling;

  /// Optional navigation callback set by `MedifirstApp` to auto-open Screen 07 when remote SOS arrives.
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

  // Real-Time Cross-Device SOS Alarm & Responder Standby State
  bool _responderStandbyArmed = false;
  bool get isResponderStandbyArmed => _responderStandbyArmed;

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

  List<String> _activityLog = <String>[
    'Profil medis darurat tersinkronisasi dengan AI #2',
    'Smartwatch AI IsolationForest aktif memantau baseline',
  ];
  List<String> get activityLog => List<String>.unmodifiable(_activityLog);

  List<CommunityPost> _communityPosts = <CommunityPost>[
    const CommunityPost(
      id: 1,
      author: 'dr. Nadia Putri (Nakes)',
      verifiedNakes: true,
      body:
          'Tips Golden Window 4,5 jam stroke: selalu catat jam terakhir pasien terlihat normal sebelum menuju IGD. Jangan berikan obat/minuman lewat mulut.',
      likes: 42,
      likedByMe: false,
    ),
    const CommunityPost(
      id: 2,
      author: 'Bima Pratama (KSR PMI)',
      verifiedNakes: true,
      body:
          'Latihan kompresi dada CPR 100–120x/menit di kampus kemarin lancar! Ikuti kuis edukasi Medifirst supaya siap jadi penolong pertama.',
      likes: 27,
      likedByMe: false,
    ),
  ];
  List<CommunityPost> get communityPosts => List<CommunityPost>.unmodifiable(_communityPosts);

  Future<void> initialize() async {
    _profile = await repository.loadProfile();
    _plan = await repository.loadMembershipPlan();
    _activityLog = await repository.loadActivityLog();
    if (autoStartSosPolling) {
      _responderStandbyArmed = true;
      try {
        final cur = await repository.fetchActiveSos();
        if (cur.active && !cur.acknowledged && cur.event != null) {
          _handleIncomingRemoteSos(cur);
        } else {
          _lastSeenSosSeq = cur.seq;
        }
      } catch (_) {}
      _ensureSosPollingTimer();
    }
    notifyListeners();
  }

  void setSoundMode(SosSoundMode mode) {
    _soundMode = mode;
    notifyListeners();
  }

  /// Arms/Disarms "Mode Siaga Nakes / Penolong" on this device so incoming SOS from
  /// another laptop/tab immediately triggers OS notifications + YouTube PbVG9IIgqCQ alarm.
  Future<void> setResponderStandby(bool armed) async {
    _responderStandbyArmed = armed;
    if (armed) {
      _notifPermission = await alarmController.armNotificationsAndAudio();
      // Sync current seq so we only ring on NEW incoming alerts (or active unacknowledged ones)
      try {
        final cur = await repository.fetchActiveSos();
        if (cur.active && !cur.acknowledged && cur.event != null) {
          _handleIncomingRemoteSos(cur);
        } else {
          _lastSeenSosSeq = cur.seq;
        }
      } catch (_) {}
      _ensureSosPollingTimer();
      await addActivity('Mode Siaga Nakes AKTIF (Alarm Bundled MP3 siap otomatis)');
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
    _sosPollTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) => _pollActiveSos());
  }

  /// Exposes one poll cycle so tests or manual refreshes can check remote SOS immediately.
  Future<void> pollActiveSosNow() => _pollActiveSos();

  Future<void> _pollActiveSos() async {
    try {
      final status = await repository.fetchActiveSos();
      if (!status.active) {
        if (_alarmRinging) stopAlarmSound();
        return;
      }

      // If this device is armed as Responder/Nakes and a NEW unacknowledged SOS arrives from ANOTHER device!
      final incomingId = status.event?.eventId;
      final isFromSelf = incomingId != null && _selfTriggeredEventIds.contains(incomingId);
      if (_responderStandbyArmed &&
          !isFromSelf &&
          status.seq > _lastSeenSosSeq &&
          !status.acknowledged &&
          status.event != null) {
        _handleIncomingRemoteSos(status);
        return;
      }

      // Sync responder acknowledgement live back to Patient / Nakes screens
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
    final pName = (status.event?.patientSummary?['full_name'] as String?) ?? _profile.fullName;
    final notes = status.event?.notes ?? 'Membutuhkan bantuan medis darurat segera!';
    startAlarmSound(
      title: 'SOS DARURAT: $pName',
      body: '${status.event?.triggerSource ?? "SOS"} · $notes',
    );
    onIncomingRemoteSos?.call();
    notifyListeners();
  }

  /// Plays the alarm sound + OS notification immediately (used both on SOS and for "Uji Alarm").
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

  Future<void> updateProfile(MedicalProfile updated) async {
    _profile = updated;
    await repository.saveProfile(updated);
    await addActivity('Profil medis darurat diperbarui (${updated.fullName})');
    notifyListeners();
  }

  /// 1-Tap Demo Persona Switcher to showcase AI #2 medical-history contrast live.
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
    await addActivity('Persona demo diganti: ${next.fullName} (${next.age.round()} thn)');
    await refreshHomeHolistic();
  }

  Future<void> setMembershipPlan(MembershipPlan plan) async {
    _plan = plan;
    await repository.saveMembershipPlan(plan);
    await addActivity(
      plan == MembershipPlan.member
          ? 'Paket diaktifkan: Medifirst Member (Rp 29.000/bln)'
          : 'Paket diubah ke: Basic (Gratis)',
    );
    notifyListeners();
  }

  void selectTopic(String topicId) {
    _selectedTopicId = topicId;
    notifyListeners();
  }

  Future<void> addActivity(String text) async {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    _activityLog = <String>['$hh:$mm · $text', ..._activityLog].take(25).toList();
    await repository.saveActivityLog(_activityLog);
    notifyListeners();
  }

  void toggleLikePost(int postId) {
    _communityPosts = _communityPosts
        .map((p) => p.id == postId ? p.toggleLike() : p)
        .toList();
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
      final hr = _wearableResult?.latestHr ?? _profile.baselineRestingHr;
      final spo2 = _wearableResult?.latestSpo2 ?? 98.0;
      final anomalyScore = (_wearableResult?.suggestSos ?? false) ? 0.72 : 0.08;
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
      await addActivity(
        'Tes B.E.F.A.S.T. AI (${befastReport.sessionId}) · ${befastReport.flaggedCount} flag',
      );
    }
    _holisticLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final hr = _wearableResult?.latestHr ?? _profile.baselineRestingHr;
      final spo2 = _wearableResult?.latestSpo2 ?? 98.0;
      final anomalyScore = (_wearableResult?.suggestSos ?? false) ? 0.72 : 0.08;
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
        patientSummary: summary,
      );
      _selfTriggeredEventIds.add(_activeSos!.eventId);
      if (_activeSos!.broadcastSeq > _lastSeenSosSeq) {
        _lastSeenSosSeq = _activeSos!.broadcastSeq;
      }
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

  void appendSosTimeline(String entry) {
    if (_activeSos == null) return;
    _activeSos = _activeSos!.copyWith(
      timeline: <String>[..._activeSos!.timeline, 'Baru saja · $entry'],
    );
    notifyListeners();
  }

  Future<void> fetchModels({bool reload = false}) async {
    try {
      _trainedModels = reload
          ? await repository.reloadModels()
          : await repository.getModels();
      _lastError = null;
      notifyListeners();
    } catch (e) {
      _lastError = e.toString();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sosPollTimer?.cancel();
    alarmController.dispose();
    super.dispose();
  }
}
