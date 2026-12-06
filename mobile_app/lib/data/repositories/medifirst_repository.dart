import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/ai_models.dart';
import '../../domain/models/app_entities.dart';
import '../../domain/models/medical_profile.dart';
import '../services/medifirst_api_service.dart';

/// Repository acting as the single source of truth for Medifirst data & local persistence.
class MedifirstRepository {
  MedifirstRepository({required this.apiService});

  final MedifirstApiService apiService;

  static const String _profileKey = 'medifirst_profile_v1';
  static const String _planKey = 'medifirst_plan_v1';
  static const String _activityKey = 'medifirst_activity_v1';

  Future<MedicalProfile> loadProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_profileKey);
      if (raw != null && raw.isNotEmpty) {
        return MedicalProfile.fromStorageJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {}
    return const MedicalProfile();
  }

  Future<void> saveProfile(MedicalProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_profileKey, jsonEncode(profile.toStorageJson()));
    } catch (_) {}
  }

  Future<MembershipPlan> loadMembershipPlan() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_planKey);
      if (raw == 'basic') return MembershipPlan.basic;
    } catch (_) {}
    return MembershipPlan.member;
  }

  Future<void> saveMembershipPlan(MembershipPlan plan) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_planKey, plan == MembershipPlan.member ? 'member' : 'basic');
    } catch (_) {}
  }

  Future<List<String>> loadActivityLog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_activityKey);
      if (stored != null && stored.isNotEmpty) return stored;
    } catch (_) {}
    return <String>[
      'Profil medis darurat tersinkronisasi dengan AI #2',
      'Smartwatch AI IsolationForest aktif memantau baseline',
    ];
  }

  Future<void> saveActivityLog(List<String> entries) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_activityKey, entries.take(25).toList());
    } catch (_) {}
  }

  Future<HolisticAssessmentResult> evaluateHolistic({
    required MedicalProfile profile,
    double heartRateBpm = 76,
    double spo2Pct = 98.0,
    double wearableAnomalyScore = 0.08,
    String? befastSessionId,
    int? befastFlagCountOverride,
  }) =>
      apiService.runHolisticAssessment(
        profile: profile,
        heartRateBpm: heartRateBpm,
        spo2Pct: spo2Pct,
        wearableAnomalyScore: wearableAnomalyScore,
        befastSessionId: befastSessionId,
        befastFlagCountOverride: befastFlagCountOverride,
      );

  Future<WearableScenarioResult> loadWearableScenario(String scenarioId) =>
      apiService.fetchWearableScenario(scenarioId);

  Future<SosDispatchResult> dispatchSos({
    required String triggerSource,
    required String notes,
    double lat = -6.8915,
    double lng = 107.6107,
    String locationLabel = 'Kawasan Kampus Pilot (Bandung)',
    String? senderDeviceId,
    Map<String, dynamic>? patientSummary,
  }) =>
      apiService.triggerSos(
        triggerSource: triggerSource,
        notes: notes,
        lat: lat,
        lng: lng,
        locationLabel: locationLabel,
        senderDeviceId: senderDeviceId,
        patientSummary: patientSummary,
      );

  Future<ActiveSosStatus> fetchActiveSos({
    double? lat,
    double? lng,
    double radiusM = 1000.0,
    String? deviceId,
  }) =>
      apiService.fetchActiveSos(
        lat: lat,
        lng: lng,
        radiusM: radiusM,
        deviceId: deviceId,
      );

  Future<ActiveSosStatus> acknowledgeActiveSos({String? responderName}) =>
      apiService.acknowledgeActiveSos(
        responderName: responderName ?? 'dr. Nadia Putri (Nakes Terverifikasi)',
      );

  Future<void> clearActiveSos() => apiService.clearActiveSos();

  Future<List<TrainedModelEntry>> getModels() => apiService.fetchModelRegistry();
  Future<List<TrainedModelEntry>> reloadModels() => apiService.reloadModelRegistry();
}
