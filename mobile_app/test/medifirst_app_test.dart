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
        'event': null,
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
  testWidgets('Flow 1 & 2: Login -> Beranda AI #2 pill -> Smartwatch IsolationForest', (WidgetTester tester) async {
    final state = _createTestState();
    await tester.pumpWidget(MedifirstApp(state: state, initialLocation: '/login'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke Akun Anda'), findsOneWidget);
    await tester.tap(find.byKey(const Key('login_submit_btn')));
    await tester.pumpAndSettle();

    // Beranda loaded with live AI #2 status pill and Giant SOS button
    expect(find.byKey(const Key('giant_sos_button')), findsOneWidget);
    expect(find.textContaining('AI #2: LOW ROUTINE'), findsOneWidget);

    // Open Smartwatch screen (Screen 05)
    await tester.ensureVisible(find.byKey(const Key('smartwatch_summary_card')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('smartwatch_summary_card')));
    await tester.pumpAndSettle();
    expect(find.text('Smartwatch IsolationForest AI'), findsOneWidget);
    expect(find.textContaining('FPR: 0%'), findsOneWidget);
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

    // Member plan unlocks quiz
    expect(find.text('Kerjakan Kuis Interaktif (Member)'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('topic_quiz_action_btn')), 200);
    await tester.tap(find.byKey(const Key('topic_quiz_action_btn')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('submit_quiz_btn')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Skor Kuis Anda: 100%'), findsOneWidget);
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
}
