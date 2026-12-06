/// Immutable Longitudinal Medical Profile matching FastAPI `MedicalProfileSchema`.
class MedicalProfile {
  const MedicalProfile({
    this.fullName = 'Budi Santoso',
    this.email = 'budi.santoso@medifirst.id',
    this.bloodType = 'O+',
    this.emergencyContact = 'Siti Rahma (Istri) · 0812-3456-7890',
    this.age = 68,
    this.sex = 'male',
    this.heightCm = 168,
    this.weightKg = 77,
    this.bmi = 27.4,
    this.avgGlucoseMgDl = 178,
    this.cholesterolMgDl = 225,
    this.baselineRestingHr = 70,
    this.baselineSystolicBp = 146,
    this.baselineDiastolicBp = 90,
    this.smokingStatus = 'former',
    this.hypertension = true,
    this.diabetes = true,
    this.atrialFibrillation = false,
    this.coronaryHeartDisease = false,
    this.priorStrokeOrTia = true,
    this.asthmaCopd = false,
    this.anticoagulants = true,
    this.antiplatelets = false,
    this.betaBlockers = false,
    this.insulinOrSulfonylurea = true,
    this.drugAllergies = const <String>['Penicillin', 'Aspirin'],
  });

  final String fullName;
  final String email;
  final String bloodType;
  final String emergencyContact;
  final double age;
  final String sex;
  final double heightCm;
  final double weightKg;
  final double bmi;
  final double avgGlucoseMgDl;
  final double cholesterolMgDl;
  final double baselineRestingHr;
  final double baselineSystolicBp;
  final double baselineDiastolicBp;
  final String smokingStatus;

  final bool hypertension;
  final bool diabetes;
  final bool atrialFibrillation;
  final bool coronaryHeartDisease;
  final bool priorStrokeOrTia;
  final bool asthmaCopd;

  final bool anticoagulants;
  final bool antiplatelets;
  final bool betaBlockers;
  final bool insulinOrSulfonylurea;
  final List<String> drugAllergies;

  List<String> get activeConditions => <String>[
        if (hypertension) 'Hipertensi',
        if (diabetes) 'Diabetes Melitus',
        if (priorStrokeOrTia) 'Riwayat Stroke/TIA',
        if (atrialFibrillation) 'Fibrilasi Atrium',
        if (coronaryHeartDisease) 'Jantung Koroner',
        if (asthmaCopd) 'Asma/PPOK',
      ];

  List<String> get activeMedications => <String>[
        if (anticoagulants) 'Antikoagulan (Warfarin/DOAC)',
        if (insulinOrSulfonylurea) 'Insulin / Sulfonilurea',
        if (betaBlockers) 'Beta-Blocker',
        if (antiplatelets) 'Antiplatelet',
      ];

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'MF';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  MedicalProfile copyWith({
    String? fullName,
    String? email,
    String? bloodType,
    String? emergencyContact,
    double? age,
    String? sex,
    double? heightCm,
    double? weightKg,
    double? bmi,
    double? avgGlucoseMgDl,
    double? cholesterolMgDl,
    double? baselineRestingHr,
    double? baselineSystolicBp,
    double? baselineDiastolicBp,
    String? smokingStatus,
    bool? hypertension,
    bool? diabetes,
    bool? atrialFibrillation,
    bool? coronaryHeartDisease,
    bool? priorStrokeOrTia,
    bool? asthmaCopd,
    bool? anticoagulants,
    bool? antiplatelets,
    bool? betaBlockers,
    bool? insulinOrSulfonylurea,
    List<String>? drugAllergies,
  }) {
    return MedicalProfile(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      bloodType: bloodType ?? this.bloodType,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      age: age ?? this.age,
      sex: sex ?? this.sex,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      bmi: bmi ??
          ((heightCm != null || weightKg != null)
              ? ((weightKg ?? this.weightKg) / (((heightCm ?? this.heightCm) / 100) * ((heightCm ?? this.heightCm) / 100)))
              : this.bmi),
      avgGlucoseMgDl: avgGlucoseMgDl ?? this.avgGlucoseMgDl,
      cholesterolMgDl: cholesterolMgDl ?? this.cholesterolMgDl,
      baselineRestingHr: baselineRestingHr ?? this.baselineRestingHr,
      baselineSystolicBp: baselineSystolicBp ?? this.baselineSystolicBp,
      baselineDiastolicBp: baselineDiastolicBp ?? this.baselineDiastolicBp,
      smokingStatus: smokingStatus ?? this.smokingStatus,
      hypertension: hypertension ?? this.hypertension,
      diabetes: diabetes ?? this.diabetes,
      atrialFibrillation: atrialFibrillation ?? this.atrialFibrillation,
      coronaryHeartDisease: coronaryHeartDisease ?? this.coronaryHeartDisease,
      priorStrokeOrTia: priorStrokeOrTia ?? this.priorStrokeOrTia,
      asthmaCopd: asthmaCopd ?? this.asthmaCopd,
      anticoagulants: anticoagulants ?? this.anticoagulants,
      antiplatelets: antiplatelets ?? this.antiplatelets,
      betaBlockers: betaBlockers ?? this.betaBlockers,
      insulinOrSulfonylurea: insulinOrSulfonylurea ?? this.insulinOrSulfonylurea,
      drugAllergies: drugAllergies ?? this.drugAllergies,
    );
  }

  /// Serializes specifically for FastAPI `MedicalProfileSchema`.
  Map<String, dynamic> toApiJson() => <String, dynamic>{
        'age': age,
        'sex': sex,
        'bmi': bmi,
        'avg_glucose_mg_dl': avgGlucoseMgDl,
        'cholesterol_mg_dl': cholesterolMgDl,
        'baseline_resting_hr': baselineRestingHr,
        'baseline_systolic_bp': baselineSystolicBp,
        'baseline_diastolic_bp': baselineDiastolicBp,
        'smoking_status': smokingStatus,
        'hypertension': hypertension,
        'diabetes': diabetes,
        'atrial_fibrillation': atrialFibrillation,
        'coronary_heart_disease': coronaryHeartDisease,
        'prior_stroke_or_tia': priorStrokeOrTia,
        'asthma_copd': asthmaCopd,
        'anticoagulants': anticoagulants,
        'antiplatelets': antiplatelets,
        'beta_blockers': betaBlockers,
        'insulin_or_sulfonylurea': insulinOrSulfonylurea,
        'drug_allergies': drugAllergies,
      };

  Map<String, dynamic> toStorageJson() => <String, dynamic>{
        ...toApiJson(),
        'fullName': fullName,
        'email': email,
        'bloodType': bloodType,
        'emergencyContact': emergencyContact,
        'heightCm': heightCm,
        'weightKg': weightKg,
      };

  factory MedicalProfile.fromStorageJson(Map<String, dynamic> json) {
    final allergiesRaw = json['drug_allergies'];
    final allergies = allergiesRaw is List
        ? allergiesRaw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>['Penicillin', 'Aspirin'];
    return MedicalProfile(
      fullName: (json['fullName'] as String?) ?? 'Budi Santoso',
      email: (json['email'] as String?) ?? 'budi.santoso@medifirst.id',
      bloodType: (json['bloodType'] as String?) ?? 'O+',
      emergencyContact: (json['emergencyContact'] as String?) ?? 'Siti Rahma (Istri) · 0812-3456-7890',
      age: (json['age'] as num?)?.toDouble() ?? 68,
      sex: (json['sex'] as String?) ?? 'male',
      heightCm: (json['heightCm'] as num?)?.toDouble() ?? 168,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 77,
      bmi: (json['bmi'] as num?)?.toDouble() ?? 27.4,
      avgGlucoseMgDl: (json['avg_glucose_mg_dl'] as num?)?.toDouble() ?? 178,
      cholesterolMgDl: (json['cholesterol_mg_dl'] as num?)?.toDouble() ?? 225,
      baselineRestingHr: (json['baseline_resting_hr'] as num?)?.toDouble() ?? 70,
      baselineSystolicBp: (json['baseline_systolic_bp'] as num?)?.toDouble() ?? 146,
      baselineDiastolicBp: (json['baseline_diastolic_bp'] as num?)?.toDouble() ?? 90,
      smokingStatus: (json['smoking_status'] as String?) ?? 'former',
      hypertension: (json['hypertension'] as bool?) ?? true,
      diabetes: (json['diabetes'] as bool?) ?? true,
      atrialFibrillation: (json['atrial_fibrillation'] as bool?) ?? false,
      coronaryHeartDisease: (json['coronary_heart_disease'] as bool?) ?? false,
      priorStrokeOrTia: (json['prior_stroke_or_tia'] as bool?) ?? true,
      asthmaCopd: (json['asthma_copd'] as bool?) ?? false,
      anticoagulants: (json['anticoagulants'] as bool?) ?? true,
      antiplatelets: (json['antiplatelets'] as bool?) ?? false,
      betaBlockers: (json['beta_blockers'] as bool?) ?? false,
      insulinOrSulfonylurea: (json['insulin_or_sulfonylurea'] as bool?) ?? true,
      drugAllergies: allergies,
    );
  }
}
