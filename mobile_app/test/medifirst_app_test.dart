import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medifirst_mobile/data/repositories/medifirst_repository.dart';
import 'package:medifirst_mobile/data/services/medifirst_api_service.dart';
import 'package:medifirst_mobile/main.dart';
import 'package:medifirst_mobile/ui/core/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _jsonOk(Map<String, dynamic> data) => http.Response.bytes(
      utf8.encode(jsonEncode(data)),
      200,
      headers: const <String, String>{'content-type': 'application/json; charset=utf-8'},
    );

MockClient _buildMockMedifirstClient() {
  return MockClient((http.Request req) async {
    final path = req.url.path;

    if (path == '/api/ai/holistic-assessment') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final hasBefast = body['befast_session_id'] != null;
      return _jsonOk(<String, dynamic>{
          'triage_level': hasBefast ? 'CRITICAL_IMMEDIATE_SOS' : 'LOW_ROUTINE',
          'triage_class_index': hasBefast ? 3 : 0,
          'suggest_sos': hasBefast,
          'model_source': 'trained_joblib:synthetic_bootstrap',
          'personalized_guidance': <String, dynamic>{
            'headline': hasBefast
                ? 'DARURAT MEDIS — Aktifkan SOS / Hubungi PSC 119 Sekarang'
                : 'KONDISI TERPANTAU STABIL',
            'recommended_action': 'Segera hubungi PSC 119 jika ada gejala.',
          },
          'explainable_factors': <Map<String, dynamic>>[
            <String, dynamic>{'factor': 'Indikasi B.E.F.A.S.T. Akut (AI #1)', 'contribution_pct': 46.5},
            <String, dynamic>{'factor': 'Riwayat Stroke / TIA Sebelumnya', 'contribution_pct': 22.8},
          ],
          'medication_and_history_alerts': <Map<String, dynamic>>[
            <String, dynamic>{
              'severity': 'CRITICAL',
              'title': 'Konsumsi Antikoagulan (Pengencer Darah)',
              'detail': 'Informasikan segera ke dokter IGD untuk evaluasi trombolisis IV.',
            },
            <String, dynamic>{
              'severity': 'WARNING',
              'title': 'Alergi Obat Terdaftar',
              'detail': 'Alergi obat: Penicillin, Aspirin.',
            },
          ],
          'ai1_disease_analytics': <String, dynamic>{
            'diseases': <String, dynamic>{
              'stroke_risk': <String, dynamic>{'probability': 0.58, 'risk_band': 'HIGH'},
              'cardiac_risk': <String, dynamic>{'probability': 0.31, 'risk_band': 'MODERATE'},
              'hypertensive_screening': <String, dynamic>{
                'systolic_bp': 146,
                'diastolic_bp': 90,
                'status': 'STAGE_2_HYPERTENSION',
              },
            },
          },
          'paramedic_handoff_text': 'HANDOFF PSC 119: Antikoagulan, Alergi Penicillin/Aspirin.',
          'disclaimer': 'Medifirst BUKAN alat diagnosis medis.',
        });
    }

    if (path.startsWith('/api/wearable/scenario/')) {
      final scenarioId = path.split('/').last;
      final isEx = scenarioId == 'exercise_false_alarm_test';
      return _jsonOk(<String, dynamic>{
          'scenario_id': scenarioId,
          'title': isEx ? 'Exercise False Alarm Test' : 'Normal Baseline',
          'escalation': <String, dynamic>{
            'title': 'Pola Baseline Normal',
            'message': isEx
                ? 'Detak jantung tinggi saat olahraga disaring otomatis (0% False Alarm).'
                : 'Tidak ada anomali istirahat.',
            'suggest_sos': false,
          },
          'metrics': <String, dynamic>{
            'sensitivity_recall': 1.0,
            'specificity': 1.0,
            'false_positive_rate': 0.0,
            'f1_score': 1.0,
          },
          'points': <Map<String, dynamic>>[
            <String, dynamic>{
              'minute': 0,
              'heart_rate_bpm': isEx ? 148.0 : 72.0,
              'spo2_pct': 98.0,
              'activity_spm': isEx ? 135.0 : 2.0,
              'predicted_alert': 0,
              'status': isEx ? 'EXERCISE_NORMAL' : 'NORMAL',
            },
            <String, dynamic>{
              'minute': 1,
              'heart_rate_bpm': isEx ? 150.0 : 74.0,
              'spo2_pct': 98.0,
              'activity_spm': isEx ? 140.0 : 3.0,
              'predicted_alert': 0,
              'status': isEx ? 'EXERCISE_NORMAL' : 'NORMAL',
            },
          ],
        });
    }

    if (path == '/api/befast/session/start') {
      return _jsonOk(<String, dynamic>{
        'session_id': 'BF-TEST01',
        'speech_reference_phrase': 'Hari ini langit biru dan angin bertiup pelan di taman',
      });
    }

    if (path.contains('/step/')) {
      return _jsonOk(<String, dynamic>{
        'step_result': <String, dynamic>{'flag': path.endsWith('/eyes'), 'status': 'SELESAI'},
      });
    }

    if (path.endsWith('/finalize')) {
      return _jsonOk(<String, dynamic>{
        'session_id': 'BF-TEST01',
        'overall_risk': 'HIGH_RISK_IMMEDIATE_EVALUATION',
        'verdict_title': 'PERINGATAN: 1 Indikator B.E.F.A.S.T. Terdeteksi (E)',
        'flagged_count': 1,
        'flagged_letters': <String>['E'],
        'suggest_sos': true,
        'golden_window': <String, dynamic>{
          'status': 'WITHIN_GOLDEN_WINDOW',
          'remaining_minutes': 255,
          'message': 'Masih dalam Golden Window 4,5 jam (tersisa ±255 menit).',
        },
        'scorecard': <Map<String, dynamic>>[
          <String, dynamic>{'code': 'B', 'label': 'Balance', 'completed': false, 'flag': false},
          <String, dynamic>{'code': 'E', 'label': 'Eyes', 'completed': true, 'flag': true},
          <String, dynamic>{'code': 'F', 'label': 'Face', 'completed': false, 'flag': false},
          <String, dynamic>{'code': 'A', 'label': 'Arms', 'completed': false, 'flag': false},
          <String, dynamic>{'code': 'S', 'label': 'Speech', 'completed': false, 'flag': false},
        ],
        'handoff_summary_text': 'RINGKASAN B.E.F.A.S.T. (BF-TEST01)',
        'disclaimer': 'Medifirst BUKAN alat diagnosis medis.',
      });
    }

    if (path == '/api/emergency/sos') {
      return _jsonOk(<String, dynamic>{
        'event_id': 'SOS-MOCK01',
        'status': 'ACTIVE_DISPATCH',
        'broadcast_seq': 1,
        'trigger_source': 'Eskalasi Hasil Dual-AI Flutter',
        'location': <String, dynamic>{'label': 'Kawasan Kampus Pilot (Bandung)'},
        'notes': 'CRITICAL_IMMEDIATE_SOS · B.E.F.A.S.T. E',
        'nearby_responders': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'dr. Nadia Putri',
            'tier': 'Dokter Umum',
            'distance_m': 180,
            'eta_min': 2.0,
          },
        ],
        'timeline': <Map<String, dynamic>>[
          <String, dynamic>{'time': '09:41', 'event': 'Emergency SOS diaktifkan'},
        ],
      });
    }

    if (path == '/api/emergency/sos/active') {
      return _jsonOk(<String, dynamic>{
        'active': false,
        'seq': 0,
        'acknowledged': false,
        'within_radius': true,
        'is_self': false,
        'should_alert': false,
        'event': null,
      });
    }

    if (path == '/api/emergency/sos/chat') {
      return _jsonOk(<String, dynamic>{
        'active': true,
        'messages': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'sender': 'dr. Nadia Putri',
            'role': 'responder',
            'message': 'Saya menuju lokasi sekarang.',
            'time': '12:01 UTC',
          },
        ],
      });
    }

    if (path == '/api/wearable/analyze-live') {
      return _jsonOk(<String, dynamic>{
        'status': 'NORMAL',
        'title': 'Vital Smartwatch Stabil',
        'message': 'Pembacaan HR BLE stabil.',
        'suggest_sos': false,
      });
    }

    if (path == '/api/dehydration/evaluate') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final symptoms = (body['symptoms'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      final severe = symptoms['confusion_or_fainting'] == true;
      return _jsonOk(<String, dynamic>{
        'hydration_risk_score': severe ? 86 : 18,
        'severity_tier': severe ? 'SEVERE_DEHYDRATION' : 'HYDRATED_OPTIMAL',
        'suggest_sos': severe,
        'headline': severe
            ? 'DEHIDRASI BERAT — SEGERA CARI PERTOLONGAN MEDIS'
            : 'STATUS HIDRASI BAIK',
        'recommended_action': severe
            ? 'Aktifkan SOS atau bawa ke IGD untuk rehidrasi intravena.'
            : 'Pertahankan minum air rutin.',
        'rehydration_plan': <String>['Berikan Oralit sedikit demi sedikit jika sadar.'],
        'key_drivers': <String>['Tanda bahaya linglung/lemas berat'],
        'protocol_sources': <String>['WHO Oral Rehydration Therapy', 'Kemenkes RI'],
        'disclaimer': 'Medifirst BUKAN alat diagnosis medis.',
      });
    }

    if (path == '/api/sepsis/evaluate') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final score = (body['altered_mental_status'] == true ? 1 : 0) +
          (body['respiratory_rate_high'] == true ? 1 : 0) +
          (body['low_systolic_bp_or_shock'] == true ? 1 : 0);
      return _jsonOk(<String, dynamic>{
        'qsofa_score': score,
        'sepsis_risk_score': score >= 2 ? 84 : 15,
        'triage_level': score >= 2 ? 'CRITICAL_SEPSIS_SUSPECTED' : 'LOW_SEPSIS_LIKELIHOOD',
        'suggest_sos': score >= 2,
        'headline': score >= 2
            ? 'DARURAT MEDIS — DUGAAN SEPSIS (qSOFA $score/3)'
            : 'RISIKO SEPSIS RENDAH (qSOFA $score/3)',
        'recommended_action': 'Bawa segera ke IGD dalam Hour-1 Bundle.',
        'qsofa_breakdown': <Map<String, dynamic>>[
          <String, dynamic>{
            'code': 'M',
            'title': 'Status Mental',
            'flag': body['altered_mental_status'] == true,
            'detail': 'Evaluasi kesadaran (GCS < 15)',
          },
        ],
        'first_aid_steps': <String>['Segera aktifkan SOS 1 km atau hubungi PSC 119.'],
        'igd_handoff_summary': 'qSOFA $score/3 curiga sepsis.',
        'protocol_sources': <String>['Sepsis-3 qSOFA (JAMA 2016)', 'Surviving Sepsis Campaign'],
        'disclaimer': 'Medifirst BUKAN alat diagnosis medis.',
      });
    }

    if (path == '/api/medico/chat') {
      return _jsonOk(<String, dynamic>{
        'reply': 'Untuk kaki terkilir, terapkan prinsip R.I.C.E. (Rest, Ice, Compression, Elevation) dan hindari memijat keras area bengkak.',
        'suggest_sos': false,
        'sources': <String>['PMI — Pedoman Pertolongan Pertama', 'AHA/ARC First Aid'],
        'recommended_route': '/edukasi',
        'recommended_label': 'Buka Panduan P3K Terkilir',
        'disclaimer': 'Informasi edukasi, bukan diagnosis dokter.',
      });
    }

    if (path == '/api/emergency/sos/acknowledge') {
      return _jsonOk(<String, dynamic>{
        'active': true,
        'seq': 1,
        'acknowledged': true,
        'acknowledged_by': 'dr. Nadia Putri (Nakes Terverifikasi)',
        'event': <String, dynamic>{
          'event_id': 'SOS-MOCK01',
          'status': 'ACTIVE_DISPATCH',
          'broadcast_seq': 1,
          'trigger_source': 'Eskalasi Hasil Dual-AI Flutter',
          'location': <String, dynamic>{'label': 'Kawasan Kampus Pilot (Bandung)'},
          'notes': 'CRITICAL_IMMEDIATE_SOS · B.E.F.A.S.T. E',
          'nearby_responders': <Map<String, dynamic>>[],
          'timeline': <Map<String, dynamic>>[
            <String, dynamic>{'time': '09:41', 'event': 'Emergency SOS diaktifkan'},
            <String, dynamic>{'time': '09:42', 'event': 'KONFIRMASI REAL-TIME: dr. Nadia Putri menuju lokasi!'},
          ],
        },
      });
    }

    if (path == '/api/emergency/sos/clear') {
      return _jsonOk(<String, dynamic>{'active': false, 'seq': 1});
    }

    if (path == '/api/ai/models' || path == '/api/ai/models/reload') {
      return _jsonOk(<String, dynamic>{
        'models': <String, dynamic>{
          'stroke_risk': <String, dynamic>{'loaded': true, 'size_kb': 1330.4},
          'cardiac_risk': <String, dynamic>{'loaded': true, 'size_kb': 1244.0},
          'befast_classifier': <String, dynamic>{'loaded': true, 'size_kb': 1932.7},
          'holistic_condition': <String, dynamic>{'loaded': true, 'size_kb': 6646.9},
        },
      });
    }

    if (path == '/api/melanoma/analyze') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final isSusp = body['demo_preset'] == 'suspicious_asymmetric' || body['evolving_reported'] == true;
      return _jsonOk(<String, dynamic>{
        'lesion_detected': true,
        'risk_score': isSusp ? 78 : 12,
        'triage_level': isSusp ? 'HIGH_URGENT_DERMATOLOGIST' : 'LOW_ROUTINE_MONITORING',
        'headline': isSusp
            ? 'PERLU EVALUASI DOKTER KULIT SEGERA (Indikasi ABCDE Tinggi)'
            : 'POLA VISUAL SIMETRIS / SERAGAM (Tetap Pantau Berkala)',
        'recommended_action': 'Konsultasikan ke dokter spesialis kulit (Sp.DVE/Sp.KK).',
        'flagged_count': isSusp ? 4 : 0,
        'flagged_letters': isSusp ? <String>['A', 'B', 'D', 'E'] : <String>[],
        'criteria': <Map<String, dynamic>>[
          <String, dynamic>{
            'code': 'A',
            'title': 'Asymmetry (Asimetri)',
            'flag': isSusp,
            'value_label': isSusp ? 'Indeks Asimetri 38%' : 'Indeks Asimetri 6%',
            'detail': isSusp ? 'Bentuk tidak simetris.' : 'Simetris.',
          },
          <String, dynamic>{
            'code': 'E',
            'title': 'Evolving (Perubahan)',
            'flag': isSusp,
            'value_label': isSusp ? 'Dilaporkan Berubah' : 'Stabil',
            'detail': 'Pantau perubahan lesi.',
          },
        ],
        'annotated_image_base64': '',
        'privacy_note': 'Zero Image Persistence: diproses sementara di RAM.',
        'disclaimer': 'BUKAN diagnosis medis.',
      });
    }

    if (path == '/api/cancer/caution-quiz/questions') {
      return _jsonOk(<String, dynamic>{
        'screening_items': <Map<String, dynamic>>[
          <String, dynamic>{
            'code': 'O',
            'acronym': 'Obvious change in a wart or mole',
            'title': 'Perubahan Jelas pada Tahi Lalat / Kutil',
            'question': 'Apakah ada tahi lalat yang berubah bentuk atau warna?',
          },
          <String, dynamic>{
            'code': 'N',
            'acronym': 'Nagging cough or hoarseness',
            'title': 'Batuk Menetap atau Suara Serak Lama',
            'question': 'Apakah ada batuk kronis >3 minggu?',
          },
        ],
        'knowledge_questions': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'q_o',
            'code': 'O',
            'question': 'Kriteria visual apa untuk huruf O?',
            'options': <String>['R.I.C.E.', 'Melanoma ABCDE', 'GCS'],
          },
        ],
      });
    }

    if (path == '/api/cancer/caution-quiz/evaluate') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      if (body['mode'] == 'knowledge') {
        return _jsonOk(<String, dynamic>{
          'mode': 'knowledge',
          'correct_count': 1,
          'total_questions': 1,
          'score_pct': 100,
          'badge': 'Juara Kewaspadaan Kanker C.A.U.T.I.O.N. ⭐',
          'breakdown': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'q_o',
              'code': 'O',
              'correct_option': 'Melanoma ABCDE',
              'is_correct': true,
              'explanation': 'Evaluasi tahi lalat menggunakan kriteria ABCDE.',
            },
          ],
        });
      }
      return _jsonOk(<String, dynamic>{
        'mode': 'screening',
        'symptom_score': 52,
        'triage_level': 'HIGH_PRIORITY_ONCOLOGY_SCREENING',
        'headline': 'PRIORITAS EVALUASI MEDIS SEGERA (Tanda C.A.U.T.I.O.N. Menetap)',
        'recommended_action': 'Segera konsultasi ke dokter spesialis.',
        'flagged_count': 1,
        'flagged_letters': <String>['O'],
        'recommend_melanoma_scan': true,
        'flagged_details': <Map<String, dynamic>>[
          <String, dynamic>{
            'code': 'O',
            'title': 'Perubahan Jelas pada Tahi Lalat / Kutil',
            'specialist': 'Dokter Spesialis Kulit (Sp.DVE/Sp.KK)',
            'guidance': 'Gunakan Kamera Melanoma ABCDE Medifirst.',
          },
        ],
      });
    }

    return http.Response('{"detail": "not found"}', 404);
  });
}

MedifirstAppState _createTestState() {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final api = MedifirstApiService(baseUrl: 'http://mock.local', client: _buildMockMedifirstClient());
  final repo = MedifirstRepository(apiService: api);
  return MedifirstAppState(repository: repo);
}

void main() {
  testWidgets('Flow 1 & 2: Login -> Beranda (No Fake Watch Data) -> Smartwatch BLE & Judge Demo Mode',
      (WidgetTester tester) async {
    final state = _createTestState();
    await tester.pumpWidget(MedifirstApp(state: state, initialLocation: '/login'));
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsWidgets);
    await tester.tap(find.byKey(const Key('login_submit_btn')));
    await tester.pumpAndSettle();

    // Beranda loaded with live AI #2 status pill, Giant SOS button, and honest Tidak Terhubung smartwatch card
    expect(find.byKey(const Key('giant_sos_button')), findsOneWidget);
    expect(find.textContaining('AI #2: LOW ROUTINE'), findsOneWidget);
    expect(find.text('Tidak Terhubung'), findsWidgets);

    // Open Smartwatch screen (Screen 05)
    await tester.ensureVisible(find.byKey(const Key('smartwatch_summary_card')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('smartwatch_summary_card')));
    await tester.pumpAndSettle();
    expect(find.text('Smartwatch IsolationForest AI'), findsOneWidget);
    // Judge demo switch is OFF by default — no fake BPM or FPR shown until enabled
    expect(find.textContaining('FPR: 0%'), findsNothing);

    // Turn ON Judge Demo Mode switch to validate IsolationForest 0% FPR
    await tester.ensureVisible(find.byKey(const Key('judge_demo_mode_switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('judge_demo_mode_switch')));
    await tester.pumpAndSettle();
    expect(find.textContaining('FPR: 0%'), findsOneWidget);
    state.dispose();
  });

  testWidgets('Flow 3 & Emergency: B.E.F.A.S.T. Step E Flag -> Dual-AI Critical Result -> Pasien & Nakes SOS',
      (WidgetTester tester) async {
    final state = _createTestState();
    await tester.pumpWidget(MedifirstApp(state: state, initialLocation: '/befast'));
    await tester.pumpAndSettle();

    Future<void> scrollAndTap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    // Start sequential B.E.F.A.S.T. session
    await scrollAndTap(find.byKey(const Key('start_befast_btn')));
    expect(find.byKey(const Key('befast_camera_viewfinder')), findsOneWidget);
    expect(find.textContaining('LANGKAH B'), findsOneWidget);

    // Skip B -> reach E
    await scrollAndTap(find.byKey(const Key('befast_skip_btn')));
    expect(find.byKey(const Key('befast_camera_viewfinder')), findsOneWidget);
    expect(find.textContaining('LANGKAH E'), findsOneWidget);

    // Check vision symptom on Step E & skip/save -> reach F
    await scrollAndTap(find.byKey(const Key('vision_symptom_checkbox')));
    await scrollAndTap(find.byKey(const Key('befast_skip_btn')));

    // Skip F, A, S -> reach Step T
    await scrollAndTap(find.byKey(const Key('befast_skip_btn')));
    await scrollAndTap(find.byKey(const Key('befast_skip_btn')));
    await scrollAndTap(find.byKey(const Key('befast_skip_btn')));

    // Pick onset < 30 min -> Screen 12 Dual-AI Result
    await scrollAndTap(find.byKey(const Key('onset_15_btn')));

    expect(find.textContaining('GOLDEN WINDOW 4,5 JAM'), findsOneWidget);
    expect(find.text('E !'), findsOneWidget);
    expect(find.text('CRITICAL IMMEDIATE SOS'), findsOneWidget);
    expect(find.textContaining('Konsumsi Antikoagulan'), findsOneWidget);
    expect(find.text('58%'), findsOneWidget);

    // Trigger SOS -> Pasien SOS (06) -> Nakes Alert (07) -> P3K (08)
    await tester.scrollUntilVisible(find.byKey(const Key('result_activate_sos_btn')), 200);
    await tester.tap(find.byKey(const Key('result_activate_sos_btn')));
    await tester.pumpAndSettle();

    expect(find.textContaining('#SOS-MOCK01'), findsOneWidget);
    expect(find.textContaining('dr. Nadia Putri'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('switch_to_nakes_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('switch_to_nakes_btn')));
    await tester.pumpAndSettle();

    expect(find.textContaining('OBAT KRITIS: Antikoagulan'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('nakes_confirm_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nakes_confirm_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Aksi P3K & Timeline Darurat'), findsOneWidget);
    state.dispose();
  });

  testWidgets('Flow 3 & 5: Edukasi CPR Member Quiz Gate + Profil Model AI Registry', (WidgetTester tester) async {
    final state = _createTestState();
    await tester.pumpWidget(MedifirstApp(state: state, initialLocation: '/edukasi'));
    await tester.pumpAndSettle();

    // Switch to Edukasi Darurat & open CPR
    await tester.tap(find.byKey(const Key('seg_edukasi_darurat')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('topic_cpr')));
    await tester.pumpAndSettle();

    // Member plan unlocks quiz (taps through Figma step-by-step Soal -> Lanjut -> Selesai)
    await tester.ensureVisible(find.byKey(const Key('topic_quiz_action_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('topic_quiz_action_btn')));
    await tester.pumpAndSettle();

    while (find.byKey(const Key('submit_quiz_btn')).evaluate().isNotEmpty) {
      await tester.ensureVisible(find.byKey(const Key('submit_quiz_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('submit_quiz_btn')));
      await tester.pumpAndSettle();
    }
    expect(find.text('Hasil'), findsOneWidget);
    expect(find.textContaining('100%'), findsWidgets);
    state.dispose();
  });

  testWidgets('Cross-Device SOS Auto-Trigger: Remote SOS rings bundled alarm and opens Nakes screen automatically',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    bool remoteSosFired = false;
    final client = MockClient((http.Request req) async {
      if (req.url.path == '/api/emergency/sos/active') {
        if (!remoteSosFired) {
          return _jsonOk(<String, dynamic>{
            'active': false,
            'seq': 0,
            'acknowledged': false,
            'event': null,
          });
        }
        return _jsonOk(<String, dynamic>{
          'active': true,
          'seq': 2,
          'acknowledged': false,
          'distance_m': 210,
          'eta_min': 3,
          'radius_m': 1000,
          'within_radius': true,
          'is_self': false,
          'should_alert': true,
          'event': <String, dynamic>{
            'event_id': 'SOS-REMOTE-99',
            'status': 'ACTIVE_DISPATCH',
            'broadcast_seq': 2,
            'trigger_source': 'Tombol SOS Beranda (Device Lain)',
            'location': <String, dynamic>{'label': 'Bandung', 'lat': -6.8915, 'lng': 107.6107},
            'notes': 'Pasien butuh bantuan segera!',
            'patient_summary': <String, dynamic>{
              'full_name': 'Budi Santoso',
              'age': 68,
              'blood_type': 'O+',
              'anticoagulants': true,
              'conditions': <String>['Hipertensi'],
            },
            'nearby_responders': <Map<String, dynamic>>[],
            'timeline': <Map<String, dynamic>>[],
          },
        });
      }
      return _buildMockMedifirstClient().send(req).then(http.Response.fromStream);
    });

    final api = MedifirstApiService(baseUrl: 'http://mock.local', client: client);
    final repo = MedifirstRepository(apiService: api);
    final state = MedifirstAppState(repository: repo, autoStartSosPolling: true);
    await state.initialize();

    await tester.pumpWidget(MedifirstApp(state: state, initialLocation: '/beranda'));
    await tester.pumpAndSettle();
    expect(state.isResponderStandbyArmed, isTrue);
    expect(state.isAlarmRinging, isFalse);

    // Simulate another device pressing SOS!
    remoteSosFired = true;
    await state.pollActiveSosNow();
    await tester.pumpAndSettle();

    expect(state.isAlarmRinging, isTrue);
    expect(find.textContaining('ALARM SOS MASUK'), findsOneWidget);
    expect(find.textContaining('OBAT KRITIS: Antikoagulan'), findsOneWidget);
    state.dispose();
  });

  testWidgets('Melanoma ABCDE Camera Screening & C.A.U.T.I.O.N. Cancer Quiz flow', (WidgetTester tester) async {
    final state = _createTestState();
    await tester.pumpWidget(MedifirstApp(state: state, initialLocation: '/melanoma'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('melanoma_camera_viewfinder')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('melanoma_demo_suspicious_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('melanoma_demo_suspicious_btn')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('melanoma_result_card')), findsOneWidget);
    expect(find.textContaining('SKOR RISIKO VISUAL: 78/100'), findsOneWidget);
    expect(find.textContaining('Asymmetry (Asimetri)'), findsOneWidget);

    // Navigate directly from Melanoma result to C.A.U.T.I.O.N. Cancer Screening + Knowledge Quiz
    await tester.ensureVisible(find.byKey(const Key('melanoma_to_caution_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('melanoma_to_caution_btn')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('caution_O_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('caution_O_2')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('caution_submit_screening_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('caution_submit_screening_btn')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('caution_screening_result_card')), findsOneWidget);
    expect(find.byKey(const Key('caution_to_melanoma_btn')), findsOneWidget);

    // Switch to Knowledge Quiz tab
    await tester.ensureVisible(find.byKey(const Key('caution_tab_knowledge')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('caution_tab_knowledge')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('know_q_o_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('know_q_o_1')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('caution_submit_knowledge_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('caution_submit_knowledge_btn')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('caution_knowledge_result_card')), findsOneWidget);
    expect(find.textContaining('Skor Kuis Anda: 100%'), findsOneWidget);
    state.dispose();
  });

  testWidgets('New AI Module 1: Cek Dehidrasi severe red-flag screening', (WidgetTester tester) async {
    final state = _createTestState();
    await tester.pumpWidget(MedifirstApp(state: state, initialLocation: '/dehidrasi'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('dehyd_confusion_or_fainting')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dehyd_confusion_or_fainting')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('dehydration_submit_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dehydration_submit_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dehydration_result_card')), findsOneWidget);
    expect(find.textContaining('SKOR RISIKO: 86/100'), findsOneWidget);
    state.dispose();
  });

  testWidgets('New AI Module 2: Metode SEPSIS (qSOFA >= 2 critical alert)', (WidgetTester tester) async {
    final state = _createTestState();
    await tester.pumpWidget(MedifirstApp(state: state, initialLocation: '/sepsis'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('sepsis_mental_cb')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sepsis_mental_cb')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('sepsis_resp_cb')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sepsis_resp_cb')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('sepsis_submit_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sepsis_submit_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sepsis_result_card')), findsOneWidget);
    expect(find.textContaining('qSOFA 2/3'), findsWidgets);
    state.dispose();
  });

  testWidgets('New AI Module 3: Komunitas 3-Tab -> Chat Medico Grounded RAG', (WidgetTester tester) async {
    final state = _createTestState();
    await tester.pumpWidget(MedifirstApp(state: state, initialLocation: '/komunitas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tab_komunitas_medico')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('medico_chat_input')), 'Kaki terkilir harus diapakan?');
    await tester.tap(find.byKey(const Key('medico_chat_send_btn')));
    await tester.pumpAndSettle();
    expect(find.textContaining('R.I.C.E.'), findsOneWidget);
    state.dispose();
  });
}
