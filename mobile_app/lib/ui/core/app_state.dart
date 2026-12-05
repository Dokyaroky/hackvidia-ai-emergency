import 'package:flutter/foundation.dart';

import '../../data/repositories/medifirst_repository.dart';
import '../../domain/models/ai_models.dart';
import '../../domain/models/app_entities.dart';
import '../../domain/models/medical_profile.dart';

/// Central MVVM ViewModel (`ChangeNotifier`) managing Medifirst app state across all 16 screens.
class MedifirstAppState extends ChangeNotifier {
  MedifirstAppState({required this.repository});

  final MedifirstRepository repository;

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
    notifyListeners();
  }

  Future<void> updateProfile(MedicalProfile updated) async {
    _profile = updated;
    await repository.saveProfile(updated);
    await addActivity('Profil medis darurat diperbarui (${updated.fullName})');
    notifyListeners();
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
  }) async {
    _sosLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      _activeSos = await repository.dispatchSos(
        triggerSource: triggerSource,
        notes: notes,
      );
      await addActivity('SOS Darurat diaktifkan (#${_activeSos!.eventId})');
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _sosLoading = false;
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
}
