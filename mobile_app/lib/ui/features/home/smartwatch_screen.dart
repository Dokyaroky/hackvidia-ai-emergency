import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common_widgets.dart';

/// Smartwatch IsolationForest AI Screen:
/// - Strictly shows REAL Bluetooth Low Energy (BLE) connection status (`Tidak Terhubung` by default — ZERO fake data!)
/// - Streams real GATT Heart Rate (0x180D) & Pulse Oximeter (0x1822) into `POST /api/wearable/analyze-live`
/// - Includes an OFF-by-default "Mode Simulasi Juri" switch so judges can still test IsolationForest 0% FPR
///   if no physical BLE watch is nearby.
class SmartwatchScreen extends StatelessWidget {
  const SmartwatchScreen({super.key, required this.state});

  final MedifirstAppState state;

  static const Map<String, String> _scenarios = <String, String>{
    'normal_baseline': 'Baseline Istirahat Normal',
    'resting_tachycardia': 'Takikardia Istirahat (Anomali Nyata)',
    'hypoxemia_drop': 'Penurunan SpO₂ Akut (<90%)',
    'exercise_false_alarm_test': 'Uji False-Alarm: Olahraga/Jogging',
    'sensor_artifact_test': 'Uji False-Alarm: Artefak Gerakan Jam',
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final connected = state.isSmartwatchConnected;
        final liveAi = state.liveWearableAiResult;
        final liveReadings = state.liveBleReadings;
        final demoEnabled = state.judgeDemoModeEnabled;
        final demoData = state.wearableResult;
        final demoLoading = state.wearableLoading;

        return MedifirstSubScreenScaffold(
          title: 'Smartwatch IsolationForest AI',
          showHeaderTitle: true,
          activeNavTab: 0,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // 1. Live BLE Connection Hero Card (Strictly truthful!)
              MedifirstSmartwatchCard(
                status: state.smartwatchStatus,
                deviceName: state.smartwatchDeviceName,
                heartRateBpm: state.liveSmartwatchHr?.round(),
                spo2Pct: state.liveSmartwatchSpo2?.round(),
                batteryPct: state.liveSmartwatchBattery,
                lastSyncLabel: state.liveSmartwatchLastSync,
                aiStatusLabel: (liveAi?['status'] as String?) ?? (connected ? 'Memantau AI...' : null),
                errorMessage: state.smartwatchError,
                onConnectPressed: state.connectSmartwatchBle,
              ),
              const SizedBox(height: 12),

              if (connected) ...<Widget>[
                // Connected Live Telemetry + IsolationForest Verdict
                MedifirstCard(
                  backgroundColor:
                      liveAi?['suggest_sos'] == true ? MedifirstColors.emergencySoft : MedifirstColors.safeSoft,
                  borderColor:
                      liveAi?['suggest_sos'] == true ? MedifirstColors.brandCrimson : MedifirstColors.safeGreen,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              (liveAi?['title'] as String?) ?? 'Smartwatch Terhubung — Menunggu Sampel HR...',
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                          SeverityBadge(
                            label: liveAi?['suggest_sos'] == true ? 'ANOMALI' : 'LIVE BLE',
                            backgroundColor:
                                liveAi?['suggest_sos'] == true ? MedifirstColors.brandCrimson : MedifirstColors.safeGreen,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (liveAi?['message'] as String?) ??
                            'Menerima data langsung dari sensor BLE Heart Rate (0x180D). (${liveReadings.length} sampel masuk)',
                        style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary, height: 1.4),
                      ),
                      if (liveAi?['suggest_sos'] == true) ...<Widget>[
                        const SizedBox(height: 10),
                        MedifirstCrimsonButton(
                          label: 'Aktifkan SOS dari Anomali Smartwatch',
                          icon: Icons.sos_rounded,
                          onPressed: () async {
                            await state.triggerSos(
                              triggerSource: 'Smartwatch BLE IsolationForest',
                              notes: (liveAi?['message'] as String?) ?? 'Anomali vital konsisten',
                            );
                            if (context.mounted) context.push('/sos-pasien');
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (liveReadings.isNotEmpty)
                  MedifirstCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Pembacaan Real-Time Terbaru (${liveReadings.length} titik)',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        for (final r in liveReadings.reversed.take(5))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Text(r.timeLabel, style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted)),
                                Text(
                                  '${r.heartRateBpm.round()} BPM${r.spo2Pct != null ? " · SpO₂ ${r.spo2Pct!.round()}%" : ""}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: state.disconnectSmartwatchBle,
                  icon: const Icon(Icons.bluetooth_disabled_rounded, size: 18),
                  label: const Text('Putuskan Koneksi Smartwatch'),
                ),
              ] else ...<Widget>[
                // Honest Disconnected Guide — ZERO fake data!
                const MedifirstCard(
                  backgroundColor: MedifirstColors.neutralCard,
                  borderColor: MedifirstColors.borderDefault,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Cara Menghubungkan Smartwatch Nyata (BLE)',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                      SizedBox(height: 6),
                      Text(
                        '1. Aktifkan Bluetooth & izin Lokasi pada ponsel Anda.\n'
                        '2. Aktifkan fitur "Heart Rate Broadcast" / mode penyiaran HR pada smartwatch (Garmin, Polar, Amazfit/Zepp, Mi Band, Wahoo, Wear OS).\n'
                        '3. Ketuk tombol "Hubungkan Smartwatch" di atas. Data BPM & SpO₂ (jika didukung jam) langsung mengalir nyata ke AI IsolationForest.',
                        style: TextStyle(fontSize: 11.8, color: MedifirstColors.textSecondary, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),
              const MedifirstGradientDivider(height: 2),
              const SizedBox(height: 12),

              // 2. OFF-by-default Judge Simulation Switch (per user choice 1A)
              MedifirstCard(
                key: const Key('judge_demo_toggle_card'),
                backgroundColor: demoEnabled ? MedifirstColors.brandSoft : Colors.white,
                borderColor: demoEnabled ? MedifirstColors.brandPrimary : MedifirstColors.borderDefault,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Uji AI dengan Data Uji (Khusus Demo Juri)',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Default MATI. Nyalakan hanya untuk menguji IsolationForest 0% FPR tanpa jam BLE.',
                                style: TextStyle(fontSize: 11, color: MedifirstColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          key: const Key('judge_demo_mode_switch'),
                          value: demoEnabled,
                          activeThumbColor: MedifirstColors.brandPrimary,
                          onChanged: state.setJudgeDemoMode,
                        ),
                      ],
                    ),
                    if (demoEnabled) ...<Widget>[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        key: const Key('wearable_scenario_dropdown'),
                        initialValue: state.selectedWearableScenario,
                        isExpanded: true,
                        items: _scenarios.entries
                            .map(
                              (e) => DropdownMenuItem<String>(
                                value: e.key,
                                child: Text(e.value, style: const TextStyle(fontSize: 12.5)),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) state.loadWearableScenario(val);
                        },
                      ),
                      const SizedBox(height: 10),
                      if (demoLoading)
                        const Center(child: Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator()))
                      else if (demoData != null) ...<Widget>[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: demoData.suggestSos ? MedifirstColors.emergencySoft : MedifirstColors.safeSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                demoData.verdictTitle,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: demoData.suggestSos ? MedifirstColors.brandCrimson : MedifirstColors.safeGreen,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(demoData.verdictReason, style: const TextStyle(fontSize: 11.5, height: 1.35)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: <Widget>[
                                  SeverityBadge(
                                    label: 'FPR: ${(demoData.falsePositiveRate * 100).round()}%',
                                    backgroundColor: MedifirstColors.safeGreen,
                                  ),
                                  SeverityBadge(
                                    label: 'Recall: ${(demoData.sensitivityRecall * 100).round()}%',
                                    backgroundColor: MedifirstColors.brandPrimary,
                                  ),
                                  SeverityBadge(
                                    label: 'F1: ${(demoData.f1Score * 100).round()}%',
                                    backgroundColor: MedifirstColors.darkSurface,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        WearableChart(points: demoData.points),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const SafetyDisclaimerText(),
            ],
          ),
        );
      },
    );
  }
}
