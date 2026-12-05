import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 05 — Smartwatch IsolationForest Anomaly Detection & False-Alarm Suppression
class SmartwatchScreen extends StatefulWidget {
  const SmartwatchScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<SmartwatchScreen> createState() => _SmartwatchScreenState();
}

class _SmartwatchScreenState extends State<SmartwatchScreen> {
  static const Map<String, String> _scenarios = <String, String>{
    'normal_baseline': 'Baseline Istirahat Normal',
    'resting_tachycardia': 'Takikardia Istirahat (Anomali Nyata)',
    'hypoxemia_drop': 'Penurunan SpO₂ Akut (<90%)',
    'exercise_false_alarm_test': 'Uji False-Alarm: Olahraga/Jogging',
    'sensor_artifact_test': 'Uji False-Alarm: Artefak Gerakan Jam',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.state.wearableResult == null) {
        widget.state.loadWearableScenario(widget.state.selectedWearableScenario);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final data = widget.state.wearableResult;
        final loading = widget.state.wearableLoading;

        return Scaffold(
          appBar: AppBar(title: const Text('Smartwatch IsolationForest AI')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MedifirstCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Pilih Skenario Pemantauan Smartwatch',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        key: const Key('wearable_scenario_dropdown'),
                        initialValue: widget.state.selectedWearableScenario,
                        isExpanded: true,
                        items: _scenarios.entries
                            .map(
                              (e) => DropdownMenuItem<String>(
                                value: e.key,
                                child: Text(e.value, style: const TextStyle(fontSize: 13)),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) widget.state.loadWearableScenario(val);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                if (loading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (data != null) ...<Widget>[
                  MedifirstCard(
                    backgroundColor: data.suggestSos ? MedifirstColors.emergencySoft : MedifirstColors.safeSoft,
                    borderColor: data.suggestSos ? MedifirstColors.emergencyBorder : MedifirstColors.safeBorder,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                data.verdictTitle,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: data.suggestSos
                                      ? MedifirstColors.emergencyDarkText
                                      : MedifirstColors.safeGreen,
                                ),
                              ),
                            ),
                            SeverityBadge(
                              label: data.suggestSos ? 'ANOMALI' : 'AMAN / TERSARING',
                              backgroundColor: data.suggestSos
                                  ? MedifirstColors.emergencyRed
                                  : MedifirstColors.safeGreen,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          data.verdictReason,
                          style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Chart Card
                  MedifirstCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          alignment: WrapAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'Grafik HR (Biru) & SpO₂ (Hijau)',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '● Alert  ● False-Alarm Suppressed',
                              style: TextStyle(fontSize: 10.5, color: MedifirstColors.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        WearableChart(points: data.points),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: <Widget>[
                            _MetricChip('Recall: ${(data.sensitivityRecall * 100).round()}%'),
                            _MetricChip('Specificity: ${(data.specificity * 100).round()}%'),
                            _MetricChip('FPR: ${(data.falsePositiveRate * 100).round()}%'),
                            _MetricChip('F1: ${(data.f1Score * 100).round()}%'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: <Widget>[
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            await widget.state.setBefastAndEvaluateHolistic();
                            if (context.mounted) context.push('/hasil-ai');
                          },
                          child: const Text('Gabung ke AI #2'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MedifirstColors.emergencyRed,
                          ),
                          onPressed: () async {
                            await widget.state.triggerSos(
                              triggerSource: 'Anomali Smartwatch (${data.scenarioId})',
                              notes: data.verdictTitle,
                            );
                            if (context.mounted) context.push('/sos-pasien');
                          },
                          child: const Text('Aktifkan SOS'),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                const SafetyDisclaimerText(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: MedifirstColors.bgCanvas,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: MedifirstColors.borderDefault),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
