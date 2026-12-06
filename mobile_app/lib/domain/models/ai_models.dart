// Strongly-typed Domain Models for AI #1, AI #2, Sequential B.E.F.A.S.T.,
// Wearable IsolationForest, Hybrid SOS, and Self-Trained Model Registry.

class ExplainableFactor {
  const ExplainableFactor({
    required this.factor,
    required this.contributionPct,
  });

  final String factor;
  final double contributionPct;

  factory ExplainableFactor.fromJson(Map<String, dynamic> json) {
    return ExplainableFactor(
      factor: (json['factor'] as String?) ?? '',
      contributionPct: (json['contribution_pct'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class MedicationHistoryAlert {
  const MedicationHistoryAlert({
    required this.severity,
    required this.title,
    required this.detail,
  });

  final String severity;
  final String title;
  final String detail;

  factory MedicationHistoryAlert.fromJson(Map<String, dynamic> json) {
    return MedicationHistoryAlert(
      severity: (json['severity'] as String?) ?? 'WARNING',
      title: (json['title'] as String?) ?? '',
      detail: (json['detail'] as String?) ?? '',
    );
  }
}

class DiseaseMetricsSummary {
  const DiseaseMetricsSummary({
    required this.strokeProbability,
    required this.strokeBand,
    required this.cardiacProbability,
    required this.cardiacBand,
    required this.systolicBp,
    required this.diastolicBp,
    required this.bpStatus,
  });

  final double strokeProbability;
  final String strokeBand;
  final double cardiacProbability;
  final String cardiacBand;
  final double systolicBp;
  final double diastolicBp;
  final String bpStatus;

  factory DiseaseMetricsSummary.fromJson(Map<String, dynamic> json) {
    final diseases = (json['diseases'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final stroke = (diseases['stroke_risk'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final cardiac = (diseases['cardiac_risk'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final bp = (diseases['hypertensive_screening'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return DiseaseMetricsSummary(
      strokeProbability: (stroke['probability'] as num?)?.toDouble() ?? 0.0,
      strokeBand: (stroke['risk_band'] as String?) ?? 'LOW',
      cardiacProbability: (cardiac['probability'] as num?)?.toDouble() ?? 0.0,
      cardiacBand: (cardiac['risk_band'] as String?) ?? 'LOW',
      systolicBp: (bp['systolic_bp'] as num?)?.toDouble() ?? 120.0,
      diastolicBp: (bp['diastolic_bp'] as num?)?.toDouble() ?? 80.0,
      bpStatus: (bp['status'] as String?) ?? 'NORMAL_RANGE',
    );
  }
}

class HolisticAssessmentResult {
  const HolisticAssessmentResult({
    required this.triageLevel,
    required this.triageClassIndex,
    required this.suggestSos,
    required this.modelSource,
    required this.headline,
    required this.actionSummary,
    required this.explainableFactors,
    required this.medicationAlerts,
    required this.ai1Summary,
    required this.paramedicHandoffText,
    required this.disclaimer,
  });

  final String triageLevel;
  final int triageClassIndex;
  final bool suggestSos;
  final String modelSource;
  final String headline;
  final String actionSummary;
  final List<ExplainableFactor> explainableFactors;
  final List<MedicationHistoryAlert> medicationAlerts;
  final DiseaseMetricsSummary ai1Summary;
  final String paramedicHandoffText;
  final String disclaimer;

  String get readableTriage => triageLevel.replaceAll('_', ' ');

  factory HolisticAssessmentResult.fromJson(Map<String, dynamic> json) {
    final guidance = (json['personalized_guidance'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final factorsRaw = (json['explainable_factors'] as List<dynamic>?) ?? <dynamic>[];
    final alertsRaw = (json['medication_and_history_alerts'] as List<dynamic>?) ?? <dynamic>[];
    final ai1Raw = (json['ai1_disease_analytics'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return HolisticAssessmentResult(
      triageLevel: (json['triage_level'] as String?) ?? 'LOW_ROUTINE',
      triageClassIndex: (json['triage_class_index'] as num?)?.toInt() ?? 0,
      suggestSos: (json['suggest_sos'] as bool?) ?? false,
      modelSource: (json['model_source'] as String?) ?? 'heuristic',
      headline: (guidance['headline'] as String?) ?? 'Evaluasi Holistik Selesai',
      actionSummary: (guidance['recommended_action'] as String?) ?? '',
      explainableFactors: factorsRaw
          .whereType<Map<String, dynamic>>()
          .map(ExplainableFactor.fromJson)
          .toList(),
      medicationAlerts: alertsRaw
          .whereType<Map<String, dynamic>>()
          .map(MedicationHistoryAlert.fromJson)
          .toList(),
      ai1Summary: DiseaseMetricsSummary.fromJson(ai1Raw),
      paramedicHandoffText: (json['paramedic_handoff_text'] as String?) ?? '',
      disclaimer: (json['disclaimer'] as String?) ??
          'Medifirst adalah alat bantu skrining darurat dan BUKAN alat diagnosis medis.',
    );
  }
}

class ArmDriftSample {
  const ArmDriftSample({
    required this.tSec,
    required this.leftLevel,
    required this.rightLevel,
  });

  final double tSec;
  final double leftLevel;
  final double rightLevel;

  factory ArmDriftSample.fromJson(Map<String, dynamic> json) {
    return ArmDriftSample(
      tSec: (json['t'] as num?)?.toDouble() ?? 0.0,
      leftLevel: (json['left'] as num?)?.toDouble() ?? 0.0,
      rightLevel: (json['right'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class BefastScoreItem {
  const BefastScoreItem({
    required this.code,
    required this.name,
    required this.completed,
    required this.flag,
    required this.status,
    required this.summary,
    this.snapshot,
    this.timeseries = const <ArmDriftSample>[],
  });

  final String code;
  final String name;
  final bool completed;
  final bool flag;
  final String status;
  final String summary;
  final String? snapshot;
  final List<ArmDriftSample> timeseries;

  factory BefastScoreItem.fromJson(Map<String, dynamic> json) {
    final tsRaw = json['timeseries'];
    final ts = tsRaw is List
        ? tsRaw.whereType<Map<String, dynamic>>().map(ArmDriftSample.fromJson).toList()
        : const <ArmDriftSample>[];
    return BefastScoreItem(
      code: (json['code'] as String?) ?? '',
      name: (json['label'] as String?) ?? (json['name'] as String?) ?? '',
      completed: (json['completed'] as bool?) ?? false,
      flag: (json['flag'] as bool?) ?? false,
      status: (json['status'] as String?) ?? 'SKIPPED',
      summary: (json['summary'] as String?) ?? '',
      snapshot: json['snapshot'] as String?,
      timeseries: ts,
    );
  }
}

class BefastSessionReport {
  const BefastSessionReport({
    required this.sessionId,
    required this.overallRisk,
    required this.verdictTitle,
    required this.flaggedCount,
    required this.flaggedLetters,
    required this.suggestSos,
    required this.goldenWindowStatus,
    required this.goldenWindowMessage,
    required this.goldenRemainingMinutes,
    required this.scorecard,
    required this.handoffSummaryText,
    required this.disclaimer,
  });

  final String sessionId;
  final String overallRisk;
  final String verdictTitle;
  final int flaggedCount;
  final List<String> flaggedLetters;
  final bool suggestSos;
  final String goldenWindowStatus;
  final String goldenWindowMessage;
  final int? goldenRemainingMinutes;
  final List<BefastScoreItem> scorecard;
  final String handoffSummaryText;
  final String disclaimer;

  factory BefastSessionReport.fromJson(Map<String, dynamic> json) {
    final gw = (json['golden_window'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final scRaw = (json['scorecard'] as List<dynamic>?) ?? <dynamic>[];
    final lettersRaw = (json['flagged_letters'] as List<dynamic>?) ?? <dynamic>[];
    return BefastSessionReport(
      sessionId: (json['session_id'] as String?) ?? '',
      overallRisk: (json['overall_risk'] as String?) ?? 'NO_VISUAL_FLAG',
      verdictTitle: (json['verdict_title'] as String?) ?? 'Hasil Skrining B.E.F.A.S.T.',
      flaggedCount: (json['flagged_count'] as num?)?.toInt() ?? 0,
      flaggedLetters: lettersRaw.map((e) => e.toString()).toList(),
      suggestSos: (json['suggest_sos'] as bool?) ?? false,
      goldenWindowStatus: (gw['status'] as String?) ?? 'UNKNOWN',
      goldenWindowMessage: (gw['message'] as String?) ?? '',
      goldenRemainingMinutes: (gw['remaining_minutes'] as num?)?.toInt(),
      scorecard: scRaw.whereType<Map<String, dynamic>>().map(BefastScoreItem.fromJson).toList(),
      handoffSummaryText: (json['handoff_summary_text'] as String?) ?? '',
      disclaimer: (json['disclaimer'] as String?) ?? '',
    );
  }
}

class WearablePoint {
  const WearablePoint({
    required this.minuteIdx,
    required this.heartRateBpm,
    required this.spo2Pct,
    required this.activityLevel,
    required this.isAlert,
    required this.suppressedFalseAlarm,
  });

  final int minuteIdx;
  final double heartRateBpm;
  final double spo2Pct;
  final double activityLevel;
  final bool isAlert;
  final bool suppressedFalseAlarm;

  factory WearablePoint.fromJson(Map<String, dynamic> json) {
    final status = (json['status'] as String?) ?? 'NORMAL';
    final pred = (json['predicted_alert'] as num?)?.toInt() ?? 0;
    return WearablePoint(
      minuteIdx: (json['minute'] as num?)?.toInt() ?? 0,
      heartRateBpm: (json['heart_rate_bpm'] as num?)?.toDouble() ?? 72.0,
      spo2Pct: (json['spo2_pct'] as num?)?.toDouble() ?? 98.0,
      activityLevel: (json['activity_spm'] as num?)?.toDouble() ?? 0.0,
      isAlert: pred == 1 || status == 'ANOMALY_ALERT',
      suppressedFalseAlarm: status == 'EXERCISE_NORMAL' || status == 'POOR_SIGNAL',
    );
  }
}

class WearableScenarioResult {
  const WearableScenarioResult({
    required this.scenarioId,
    required this.title,
    required this.description,
    required this.suggestSos,
    required this.verdictTitle,
    required this.verdictReason,
    required this.sensitivityRecall,
    required this.specificity,
    required this.falsePositiveRate,
    required this.f1Score,
    required this.points,
  });

  final String scenarioId;
  final String title;
  final String description;
  final bool suggestSos;
  final String verdictTitle;
  final String verdictReason;
  final double sensitivityRecall;
  final double specificity;
  final double falsePositiveRate;
  final double f1Score;
  final List<WearablePoint> points;

  double get latestHr =>
      points.isEmpty ? 74.0 : points[(points.length * 0.65).floor()].heartRateBpm;
  double get latestSpo2 =>
      points.isEmpty ? 98.0 : points[(points.length * 0.65).floor()].spo2Pct;

  factory WearableScenarioResult.fromJson(Map<String, dynamic> json) {
    final esc = (json['escalation'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final met = (json['metrics'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final ptsRaw = (json['points'] as List<dynamic>?) ?? <dynamic>[];
    return WearableScenarioResult(
      scenarioId: (json['scenario_id'] as String?) ?? 'normal_baseline',
      title: (json['title'] as String?) ?? 'Baseline Normal',
      description: (json['description'] as String?) ?? '',
      suggestSos: (esc['suggest_sos'] as bool?) ?? false,
      verdictTitle: (esc['title'] as String?) ?? 'Pola Baseline Normal',
      verdictReason: (esc['message'] as String?) ?? (esc['recommended_action'] as String?) ?? '',
      sensitivityRecall: (met['sensitivity_recall'] as num?)?.toDouble() ?? 1.0,
      specificity: (met['specificity'] as num?)?.toDouble() ?? 1.0,
      falsePositiveRate: (met['false_positive_rate'] as num?)?.toDouble() ?? 0.0,
      f1Score: (met['f1_score'] as num?)?.toDouble() ?? 1.0,
      points: ptsRaw.whereType<Map<String, dynamic>>().map(WearablePoint.fromJson).toList(),
    );
  }
}

class ResponderEta {
  const ResponderEta({
    required this.name,
    required this.role,
    required this.distanceMeters,
    required this.etaMinutes,
  });

  final String name;
  final String role;
  final int distanceMeters;
  final double etaMinutes;

  factory ResponderEta.fromJson(Map<String, dynamic> json) {
    return ResponderEta(
      name: (json['name'] as String?) ?? 'Penolong Medifirst',
      role: (json['tier'] as String?) ?? (json['role'] as String?) ?? 'Relawan Terverifikasi',
      distanceMeters: (json['distance_m'] as num?)?.toInt() ?? 250,
      etaMinutes: (json['eta_min'] as num?)?.toDouble() ?? 2.5,
    );
  }
}

class SosDispatchResult {
  const SosDispatchResult({
    required this.eventId,
    required this.status,
    required this.triggerSource,
    required this.locationLabel,
    required this.notes,
    required this.responders,
    required this.timeline,
    this.lat = -6.8915,
    this.lng = 107.6107,
    this.broadcastSeq = 0,
    this.acknowledged = false,
    this.acknowledgedBy,
    this.patientSummary,
  });

  final String eventId;
  final String status;
  final String triggerSource;
  final String locationLabel;
  final String notes;
  final List<ResponderEta> responders;
  final List<String> timeline;
  final double lat;
  final double lng;
  final int broadcastSeq;
  final bool acknowledged;
  final String? acknowledgedBy;
  final Map<String, dynamic>? patientSummary;

  SosDispatchResult copyWith({
    List<String>? timeline,
    bool? acknowledged,
    String? acknowledgedBy,
  }) {
    return SosDispatchResult(
      eventId: eventId,
      status: status,
      triggerSource: triggerSource,
      locationLabel: locationLabel,
      notes: notes,
      responders: responders,
      timeline: timeline ?? this.timeline,
      lat: lat,
      lng: lng,
      broadcastSeq: broadcastSeq,
      acknowledged: acknowledged ?? this.acknowledged,
      acknowledgedBy: acknowledgedBy ?? this.acknowledgedBy,
      patientSummary: patientSummary,
    );
  }

  factory SosDispatchResult.fromJson(
    Map<String, dynamic> json, {
    bool acknowledged = false,
    String? acknowledgedBy,
  }) {
    final respRaw = (json['nearby_responders'] as List<dynamic>?) ??
        (json['notified_responders'] as List<dynamic>?) ??
        <dynamic>[];
    final tlRaw = (json['timeline'] as List<dynamic>?) ?? <dynamic>[];
    final loc = (json['location'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final ps = json['patient_summary'];
    return SosDispatchResult(
      eventId: (json['event_id'] as String?) ?? 'SOS-LIVE',
      status: (json['status'] as String?) ?? 'ACTIVE_DISPATCH',
      triggerSource: (json['trigger_source'] as String?) ?? 'Tombol SOS Manual',
      locationLabel:
          (loc['label'] as String?) ?? (json['location_label'] as String?) ?? 'Kawasan Kampus Pilot (Bandung)',
      notes: (json['notes'] as String?) ?? '',
      responders: respRaw.whereType<Map<String, dynamic>>().map(ResponderEta.fromJson).toList(),
      timeline: tlRaw.map((e) {
        if (e is Map<String, dynamic>) {
          return '${e['time'] ?? ''} · ${e['event'] ?? ''}'.trim();
        }
        return e.toString();
      }).toList(),
      lat: (loc['lat'] as num?)?.toDouble() ?? -6.8915,
      lng: (loc['lng'] as num?)?.toDouble() ?? 107.6107,
      broadcastSeq: (json['broadcast_seq'] as num?)?.toInt() ?? 0,
      acknowledged: acknowledged,
      acknowledgedBy: acknowledgedBy,
      patientSummary: ps is Map<String, dynamic> ? ps : null,
    );
  }
}

class ActiveSosStatus {
  const ActiveSosStatus({
    required this.active,
    required this.seq,
    required this.acknowledged,
    this.acknowledgedBy,
    this.distanceM,
    this.etaMin,
    this.withinRadius = true,
    this.isSelf = false,
    this.shouldAlert = true,
    this.event,
  });

  final bool active;
  final int seq;
  final bool acknowledged;
  final String? acknowledgedBy;
  final int? distanceM;
  final int? etaMin;
  final bool withinRadius;
  final bool isSelf;
  final bool shouldAlert;
  final SosDispatchResult? event;

  factory ActiveSosStatus.fromJson(Map<String, dynamic> json) {
    final active = (json['active'] as bool?) ?? false;
    final ack = (json['acknowledged'] as bool?) ?? false;
    final ackBy = json['acknowledged_by'] as String?;
    final evRaw = json['event'];
    final within = (json['within_radius'] as bool?) ?? true;
    final self = (json['is_self'] as bool?) ?? false;
    return ActiveSosStatus(
      active: active,
      seq: (json['seq'] as num?)?.toInt() ?? 0,
      acknowledged: ack,
      acknowledgedBy: ackBy,
      distanceM: (json['distance_m'] as num?)?.toInt(),
      etaMin: (json['eta_min'] as num?)?.toInt(),
      withinRadius: within,
      isSelf: self,
      shouldAlert: (json['should_alert'] as bool?) ?? (active && !ack && !self && within),
      event: evRaw is Map<String, dynamic>
          ? SosDispatchResult.fromJson(evRaw, acknowledged: ack, acknowledgedBy: ackBy)
          : null,
    );
  }
}

class TrainedModelEntry {
  const TrainedModelEntry({
    required this.key,
    required this.loaded,
    required this.fileSizeKb,
    required this.sourceLabel,
  });

  final String key;
  final bool loaded;
  final double fileSizeKb;
  final String sourceLabel;

  factory TrainedModelEntry.fromEntry(String key, Map<String, dynamic> json) {
    return TrainedModelEntry(
      key: key,
      loaded: (json['loaded'] as bool?) ?? false,
      fileSizeKb: (json['size_kb'] as num?)?.toDouble() ?? 0.0,
      sourceLabel: (json['source'] as String?) ?? 'trained_joblib',
    );
  }
}
