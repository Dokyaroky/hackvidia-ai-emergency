import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../domain/models/ai_models.dart';
import '../../domain/models/medical_profile.dart';
import 'api_host_resolver.dart';

/// Stateless HTTP service communicating with the Hackvidia FastAPI Dual-AI backend.
class MedifirstApiService {
  MedifirstApiService({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = (baseUrl ?? resolveDefaultApiBaseUrl()).replaceAll(RegExp(r'/+$'), ''),
        _client = client ?? http.Client();

  String baseUrl;
  final http.Client _client;

  static const Map<String, String> _jsonHeaders = <String, String>{
    'Content-Type': 'application/json; charset=UTF-8',
    'Accept': 'application/json',
  };

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Map<String, dynamic> _decodeJson(http.Response res, String label) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw Exception('$label failed (HTTP ${res.statusCode}): ${res.body}');
  }

  /// POST /api/ai/holistic-assessment (AI #2 fusing AI #1 + Medical Profile + Vitals + B.E.F.A.S.T.)
  Future<HolisticAssessmentResult> runHolisticAssessment({
    required MedicalProfile profile,
    double heartRateBpm = 76,
    double spo2Pct = 98.0,
    double wearableAnomalyScore = 0.08,
    String? befastSessionId,
    int? befastFlagCountOverride,
  }) async {
    final payload = <String, dynamic>{
      'medical_profile': profile.toApiJson(),
      'live_vitals': <String, dynamic>{
        'heart_rate_bpm': heartRateBpm,
        'spo2_pct': spo2Pct,
        'systolic_bp': profile.baselineSystolicBp,
        'diastolic_bp': profile.baselineDiastolicBp,
        'wearable_anomaly_score': wearableAnomalyScore,
      },
      if (befastSessionId != null) 'befast_session_id': befastSessionId,
      if (befastFlagCountOverride != null)
        'befast_flag_count_override': befastFlagCountOverride,
    };

    final res = await _client.post(
      _uri('/api/ai/holistic-assessment'),
      headers: _jsonHeaders,
      body: jsonEncode(payload),
    );
    return HolisticAssessmentResult.fromJson(_decodeJson(res, 'Holistic AI #2'));
  }

  /// GET /api/wearable/scenario/{scenarioId}
  Future<WearableScenarioResult> fetchWearableScenario(String scenarioId) async {
    final res = await _client.get(
      _uri('/api/wearable/scenario/$scenarioId'),
      headers: const <String, String>{'Accept': 'application/json'},
    );
    return WearableScenarioResult.fromJson(_decodeJson(res, 'Wearable IsolationForest'));
  }

  /// POST /api/befast/session/start
  Future<({String sessionId, String referencePhrase})> startBefastSession({
    String language = 'id',
    int armDurationSec = 8,
  }) async {
    final res = await _client.post(
      _uri('/api/befast/session/start'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'language': language,
        'arm_duration_sec': armDurationSec,
      }),
    );
    final data = _decodeJson(res, 'Start B.E.F.A.S.T.');
    return (
      sessionId: (data['session_id'] as String?) ?? '',
      referencePhrase: (data['speech_reference_phrase'] as String?) ??
          'Hari ini langit biru dan angin bertiup pelan di taman',
    );
  }

  /// POST /api/befast/session/{sessionId}/step/balance
  Future<Map<String, dynamic>> submitBalanceStep({
    required String sessionId,
    required bool dizzinessReported,
    List<String> framesBase64 = const <String>[],
  }) async {
    final res = await _client.post(
      _uri('/api/befast/session/$sessionId/step/balance'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'frames_base64': framesBase64,
        'dizziness_reported': dizzinessReported,
      }),
    );
    return _decodeJson(res, 'B.E.F.A.S.T. Step B');
  }

  /// POST /api/befast/session/{sessionId}/step/eyes
  Future<Map<String, dynamic>> submitEyesStep({
    required String sessionId,
    required bool visionSymptomReported,
    List<Map<String, dynamic>> taggedFrames = const <Map<String, dynamic>>[],
  }) async {
    final res = await _client.post(
      _uri('/api/befast/session/$sessionId/step/eyes'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'frames': taggedFrames,
        'vision_symptom_reported': visionSymptomReported,
      }),
    );
    return _decodeJson(res, 'B.E.F.A.S.T. Step E');
  }

  /// POST /api/befast/session/{sessionId}/step/face
  Future<Map<String, dynamic>> submitFaceStep({
    required String sessionId,
    List<String> neutralFramesBase64 = const <String>[],
    List<String> smileFramesBase64 = const <String>[],
  }) async {
    final res = await _client.post(
      _uri('/api/befast/session/$sessionId/step/face'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'neutral_frames_base64': neutralFramesBase64,
        'smile_frames_base64': smileFramesBase64,
      }),
    );
    return _decodeJson(res, 'B.E.F.A.S.T. Step F');
  }

  /// POST /api/befast/session/{sessionId}/step/arms
  Future<Map<String, dynamic>> submitArmsStep({
    required String sessionId,
    List<Map<String, dynamic>> timedFrames = const <Map<String, dynamic>>[],
  }) async {
    final res = await _client.post(
      _uri('/api/befast/session/$sessionId/step/arms'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'frames': timedFrames,
      }),
    );
    return _decodeJson(res, 'B.E.F.A.S.T. Step A');
  }

  /// POST /api/befast/session/{sessionId}/step/speech
  Future<Map<String, dynamic>> submitSpeechStep({
    required String sessionId,
    String? wavBase64,
    String? transcript,
    bool? companionSlurred,
  }) async {
    final res = await _client.post(
      _uri('/api/befast/session/$sessionId/step/speech'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'wav_base64': wavBase64,
        'transcript': transcript,
        'companion_slurred': companionSlurred,
      }),
    );
    return _decodeJson(res, 'B.E.F.A.S.T. Step S');
  }

  /// POST /api/befast/session/{sessionId}/finalize
  Future<BefastSessionReport> finalizeBefastSession({
    required String sessionId,
    int? onsetMinutesAgo,
  }) async {
    final res = await _client.post(
      _uri('/api/befast/session/$sessionId/finalize'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'onset_minutes_ago': onsetMinutesAgo,
      }),
    );
    return BefastSessionReport.fromJson(_decodeJson(res, 'Finalize B.E.F.A.S.T.'));
  }

  /// POST /api/emergency/sos
  Future<SosDispatchResult> triggerSos({
    required String triggerSource,
    required String notes,
    double lat = -6.8915,
    double lng = 107.6107,
    String locationLabel = 'Kawasan Kampus Pilot (Bandung)',
    String? senderDeviceId,
    Map<String, dynamic>? patientSummary,
  }) async {
    final res = await _client.post(
      _uri('/api/emergency/sos'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'trigger_source': triggerSource,
        'lat': lat,
        'lng': lng,
        'location_label': locationLabel,
        'notes': notes,
        if (senderDeviceId != null) 'sender_device_id': senderDeviceId,
        if (patientSummary != null) 'patient_summary': patientSummary,
      }),
    );
    return SosDispatchResult.fromJson(_decodeJson(res, 'SOS Dispatch'));
  }

  /// GET /api/emergency/sos/active (with real 1 km Haversine GPS filtering)
  Future<ActiveSosStatus> fetchActiveSos({
    double? lat,
    double? lng,
    double radiusM = 1000.0,
    String? deviceId,
  }) async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final qp = <String, String>{
      '_t': '$ts',
      if (lat != null) 'lat': lat.toStringAsFixed(6),
      if (lng != null) 'lng': lng.toStringAsFixed(6),
      if (lat != null && lng != null) 'radius_m': radiusM.toStringAsFixed(0),
      if (deviceId != null) 'device_id': deviceId,
    };
    final uri = _uri('/api/emergency/sos/active').replace(queryParameters: qp);
    final res = await _client.get(
      uri,
      headers: const <String, String>{
        'Accept': 'application/json',
        'Cache-Control': 'no-cache',
      },
    );
    return ActiveSosStatus.fromJson(_decodeJson(res, 'Active SOS Poll'));
  }

  /// GET /api/emergency/sos/chat
  Future<List<Map<String, dynamic>>> fetchSosChat() async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final res = await _client.get(
      _uri('/api/emergency/sos/chat?_t=$ts'),
      headers: const <String, String>{'Accept': 'application/json', 'Cache-Control': 'no-cache'},
    );
    final data = _decodeJson(res, 'SOS Chat');
    return (data['messages'] as List<dynamic>? ?? <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  /// POST /api/emergency/sos/chat
  Future<List<Map<String, dynamic>>> sendSosChatMessage({
    required String sender,
    required String role,
    required String message,
  }) async {
    final res = await _client.post(
      _uri('/api/emergency/sos/chat'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'sender': sender,
        'role': role,
        'message': message,
      }),
    );
    final data = _decodeJson(res, 'SOS Chat Send');
    return (data['messages'] as List<dynamic>? ?? <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  /// POST /api/wearable/analyze-live
  Future<Map<String, dynamic>> analyzeLiveWearableStream({
    required List<Map<String, dynamic>> readings,
    required double baselineRestingHr,
    bool betaBlockers = false,
  }) async {
    final res = await _client.post(
      _uri('/api/wearable/analyze-live'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'readings': readings,
        'baseline_resting_hr': baselineRestingHr,
        'beta_blockers': betaBlockers,
      }),
    );
    return _decodeJson(res, 'Live BLE IsolationForest');
  }

  /// GET /api/dehydration/questions
  Future<Map<String, dynamic>> fetchDehydrationCatalog() async {
    final res = await _client.get(
      _uri('/api/dehydration/questions'),
      headers: const <String, String>{'Accept': 'application/json'},
    );
    return _decodeJson(res, 'Cek Dehidrasi Catalog');
  }

  /// POST /api/dehydration/evaluate
  Future<Map<String, dynamic>> evaluateDehydration({
    required int urineColorLevel,
    required Map<String, bool> symptoms,
    required double hoursSinceLastDrink,
    double? liveHeartRateBpm,
    required double baselineRestingHr,
    double? age,
  }) async {
    final res = await _client.post(
      _uri('/api/dehydration/evaluate'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'urine_color_level': urineColorLevel,
        'symptoms': symptoms,
        'hours_since_last_drink': hoursSinceLastDrink,
        if (liveHeartRateBpm != null) 'live_heart_rate_bpm': liveHeartRateBpm,
        'baseline_resting_hr': baselineRestingHr,
        if (age != null) 'age': age,
      }),
    );
    return _decodeJson(res, 'Cek Dehidrasi Evaluate');
  }

  /// GET /api/sepsis/questions
  Future<Map<String, dynamic>> fetchSepsisCatalog() async {
    final res = await _client.get(
      _uri('/api/sepsis/questions'),
      headers: const <String, String>{'Accept': 'application/json'},
    );
    return _decodeJson(res, 'Metode SEPSIS Catalog');
  }

  /// POST /api/sepsis/evaluate
  Future<Map<String, dynamic>> evaluateSepsisQsofa({
    required bool alteredMentalStatus,
    required bool respiratoryRateHigh,
    required bool lowSystolicBpOrShock,
    double? systolicBpMmhg,
    double? respiratoryRateBpm,
    double? temperatureC,
    double? liveHeartRateBpm,
    double? liveSpo2Pct,
    List<String> infectionSources = const <String>[],
    bool chillsOrMottledSkin = false,
    bool noUrine12h = false,
    double? age,
    bool immunocompromisedOrDiabetes = false,
  }) async {
    final res = await _client.post(
      _uri('/api/sepsis/evaluate'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'altered_mental_status': alteredMentalStatus,
        'respiratory_rate_high': respiratoryRateHigh,
        'low_systolic_bp_or_shock': lowSystolicBpOrShock,
        if (systolicBpMmhg != null) 'systolic_bp_mmhg': systolicBpMmhg,
        if (respiratoryRateBpm != null) 'respiratory_rate_bpm': respiratoryRateBpm,
        if (temperatureC != null) 'temperature_c': temperatureC,
        if (liveHeartRateBpm != null) 'live_heart_rate_bpm': liveHeartRateBpm,
        if (liveSpo2Pct != null) 'live_spo2_pct': liveSpo2Pct,
        'infection_sources': infectionSources,
        'chills_or_mottled_skin': chillsOrMottledSkin,
        'no_urine_12h': noUrine12h,
        if (age != null) 'age': age,
        'immunocompromised_or_diabetes': immunocompromisedOrDiabetes,
      }),
    );
    return _decodeJson(res, 'Metode SEPSIS Evaluate');
  }

  /// POST /api/medico/chat
  Future<Map<String, dynamic>> sendMedicoChat({
    required String message,
    bool emergencyMode = false,
    Map<String, dynamic>? medicalProfile,
  }) async {
    final res = await _client.post(
      _uri('/api/medico/chat'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'message': message,
        'emergency_mode': emergencyMode,
        if (medicalProfile != null) 'medical_profile': medicalProfile,
      }),
    );
    return _decodeJson(res, 'Asisten AI Medico');
  }

  /// POST /api/emergency/sos/acknowledge
  Future<ActiveSosStatus> acknowledgeActiveSos({
    String responderName = 'dr. Nadia Putri (Nakes Terverifikasi)',
  }) async {
    final res = await _client.post(
      _uri('/api/emergency/sos/acknowledge'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{'responder_name': responderName}),
    );
    return ActiveSosStatus.fromJson(_decodeJson(res, 'SOS Acknowledge'));
  }

  /// POST /api/emergency/sos/clear
  Future<void> clearActiveSos() async {
    final res = await _client.post(
      _uri('/api/emergency/sos/clear'),
      headers: _jsonHeaders,
    );
    _decodeJson(res, 'SOS Clear');
  }

  /// GET /api/ai/models
  Future<List<TrainedModelEntry>> fetchModelRegistry() async {
    final res = await _client.get(
      _uri('/api/ai/models'),
      headers: const <String, String>{'Accept': 'application/json'},
    );
    return _parseModels(res, 'Model Registry');
  }

  /// POST /api/ai/models/reload
  Future<List<TrainedModelEntry>> reloadModelRegistry() async {
    final res = await _client.post(
      _uri('/api/ai/models/reload'),
      headers: _jsonHeaders,
    );
    return _parseModels(res, 'Model Reload');
  }

  /// POST /api/melanoma/analyze
  Future<Map<String, dynamic>> analyzeMelanomaAbcde({
    String? imageBase64,
    String? demoPreset,
    double estimatedDiameterMm = 5.0,
    bool evolvingReported = false,
    String bodyLocation = 'Lengan / Punggung',
  }) async {
    final res = await _client.post(
      _uri('/api/melanoma/analyze'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        if (imageBase64 != null) 'image_base64': imageBase64,
        if (demoPreset != null) 'demo_preset': demoPreset,
        'estimated_diameter_mm': estimatedDiameterMm,
        'evolving_reported': evolvingReported,
        'body_location': bodyLocation,
      }),
    );
    return _decodeJson(res, 'Melanoma ABCDE CV');
  }

  /// GET /api/cancer/caution-quiz/questions
  Future<Map<String, dynamic>> fetchCautionQuizCatalog() async {
    final res = await _client.get(
      _uri('/api/cancer/caution-quiz/questions'),
      headers: const <String, String>{'Accept': 'application/json'},
    );
    return _decodeJson(res, 'C.A.U.T.I.O.N. Catalog');
  }

  /// POST /api/cancer/caution-quiz/evaluate
  Future<Map<String, dynamic>> evaluateCautionQuiz({
    required String mode,
    required Map<String, int> responses,
    double? age,
    bool familyCancerHistory = false,
  }) async {
    final res = await _client.post(
      _uri('/api/cancer/caution-quiz/evaluate'),
      headers: _jsonHeaders,
      body: jsonEncode(<String, dynamic>{
        'mode': mode,
        'responses': responses,
        if (age != null) 'age': age,
        'family_cancer_history': familyCancerHistory,
      }),
    );
    return _decodeJson(res, 'C.A.U.T.I.O.N. Evaluate');
  }

  List<TrainedModelEntry> _parseModels(http.Response res, String label) {
    final data = _decodeJson(res, label);
    final modelsMap = (data['models'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return modelsMap.entries
        .where((e) => e.value is Map<String, dynamic>)
        .map((e) => TrainedModelEntry.fromEntry(e.key, e.value as Map<String, dynamic>))
        .toList();
  }
}
