import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/ai_models.dart';
import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 12 — Hasil Tes B.E.F.A.S.T. + Golden Window + AI #2 Holistic Fusion + AI #1 Disease Analytics
class DualAiResultScreen extends StatefulWidget {
  const DualAiResultScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<DualAiResultScreen> createState() => _DualAiResultScreenState();
}

class _DualAiResultScreenState extends State<DualAiResultScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.state.holisticResult == null && !widget.state.holisticLoading) {
        widget.state.setBefastAndEvaluateHolistic();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final bf = widget.state.befastReport;
        final hol = widget.state.holisticResult;
        final loading = widget.state.holisticLoading;
        final isCrit = (hol?.suggestSos ?? false) || (bf?.suggestSos ?? false);

        return MedifirstSubScreenScaffold(
          title: 'Hasil Dual-AI',
          activeNavTab: 1,
          scrollable: !(loading && hol == null),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.go('/beranda'),
              child: const Text('Beranda', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ],
          body: loading && hol == null
              ? const Center(child: CircularProgressIndicator())
              : hol == null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(widget.state.lastError ?? 'Belum ada hasil AI.'),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () => widget.state.setBefastAndEvaluateHolistic(),
                          child: const Text('Muat Analisis Dual-AI'),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'BE-FAST & Dual-AI',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: MedifirstColors.brandCrimson,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const MedifirstGradientDivider(height: 5.5),
                        const SizedBox(height: 14),

                        // Verdict Header Banner
                        MedifirstCard(
                          backgroundColor: isCrit
                              ? MedifirstColors.brandCrimson
                              : MedifirstColors.brandPrimary,
                          borderColor: Colors.transparent,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                bf != null ? bf.verdictTitle : 'AI #2 Triase: ${hol.readableTriage}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                                Text(
                                  '${hol.headline} · Bukan diagnosis medis.',
                                  style: const TextStyle(color: Colors.white, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Golden Window & 5-letter B.E.F.A.S.T. Scorecard (when B.E.F.A.S.T. session ran)
                          if (bf != null) ...<Widget>[
                            MedifirstCard(
                              backgroundColor: MedifirstColors.warningSoft,
                              borderColor: MedifirstColors.warningBorder,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text(
                                    'GOLDEN WINDOW 4,5 JAM (STEP T)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: MedifirstColors.warningAmber,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    bf.goldenWindowMessage,
                                    style: const TextStyle(fontSize: 12.5, height: 1.4),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: bf.scorecard.map((s) {
                                final bg = !s.completed
                                    ? MedifirstColors.borderDefault
                                    : s.flag
                                        ? MedifirstColors.emergencyRed
                                        : MedifirstColors.safeSoft;
                                final fg = !s.completed
                                    ? MedifirstColors.textMuted
                                    : s.flag
                                        ? Colors.white
                                        : MedifirstColors.safeGreen;
                                final sym = !s.completed ? '–' : s.flag ? '!' : '✓';
                                return Expanded(
                                  child: Container(
                                    height: 34,
                                    margin: const EdgeInsets.symmetric(horizontal: 3),
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '${s.code} $sym',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 10),
                            _buildMediaPipeSnapshotsStrip(bf.scorecard),
                            _buildArmDriftCard(bf.scorecard),
                            const SizedBox(height: 12),
                          ],

                          // AI #2 Holistic Triage + XAI Risk Attribution + Medication Guardrails
                          MedifirstCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const Expanded(
                                      child: Text(
                                        'AI #2 Triase Holistik + Riwayat Medis',
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SeverityBadge.forTriage(
                                      hol.triageLevel,
                                      suggestSos: hol.suggestSos,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Model: ${hol.modelSource}',
                                  style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
                                ),
                                const SizedBox(height: 10),
                                for (final f in hol.explainableFactors.take(4))
                                  XaiFactorBar(label: f.factor, percentage: f.contributionPct),
                                for (final alert in hol.medicationAlerts)
                                  ClinicalAlertBox(title: alert.title, detail: alert.detail),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // AI #1 Disease Analytics
                          MedifirstCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Text(
                                  'AI #1 Analitik Risiko Penyakit (Self-ML)',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: <Widget>[
                                    _DiseaseBox(
                                      label: 'STROKE RISK',
                                      value: '${(hol.ai1Summary.strokeProbability * 100).round()}%',
                                    ),
                                    const SizedBox(width: 8),
                                    _DiseaseBox(
                                      label: 'CARDIAC RISK',
                                      value: '${(hol.ai1Summary.cardiacProbability * 100).round()}%',
                                    ),
                                    const SizedBox(width: 8),
                                    _DiseaseBox(
                                      label: 'TEKANAN DARAH',
                                      value:
                                          '${hol.ai1Summary.systolicBp.round()}/${hol.ai1Summary.diastolicBp.round()}',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Decision Diamond: Apakah ingin mengaktifkan SOS?
                          const Center(
                            child: Text(
                              'Apakah Anda ingin mengaktifkan SOS sekarang?',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              key: const Key('result_activate_sos_btn'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: MedifirstColors.emergencyRed,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () async {
                                final note =
                                    '${hol.triageLevel} · ${bf != null ? "B.E.F.A.S.T. ${bf.flaggedLetters.join(",")}" : "Holistic AI #2"}';
                                await widget.state.triggerSos(
                                  triggerSource: 'Eskalasi Hasil Dual-AI Flutter',
                                  notes: note,
                                );
                                if (context.mounted) context.push('/sos-pasien');
                              },
                              child: const Text('AKTIFKAN SOS (AUTO-ISI HASIL)'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                final handoff =
                                    '${bf != null ? "${bf.handoffSummaryText}\n\n" : ""}${hol.paramedicHandoffText}';
                                Clipboard.setData(ClipboardData(text: handoff));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Ringkasan PSC 119 / IGD tersalin ke clipboard!')),
                                );
                              },
                              icon: const Icon(Icons.copy_rounded, size: 17),
                              label: const Text('Salin Ringkasan Handoff PSC 119'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SafetyDisclaimerText(text: hol.disclaimer),
                        ],
                      ),
        );
      },
    );
  }
  Widget _buildMediaPipeSnapshotsStrip(List<BefastScoreItem> scorecard) {
    final snaps = scorecard
        .where((s) => s.snapshot != null && s.snapshot!.contains('base64,'))
        .toList();
    if (snaps.isEmpty) return const SizedBox.shrink();

    return MedifirstCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Bukti Visual Landmark MediaPipe AI',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: snaps.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final item = snaps[idx];
                Uint8List? bytes;
                try {
                  final rawB64 = item.snapshot!.split('base64,').last;
                  bytes = base64Decode(rawB64);
                } catch (_) {}
                if (bytes == null) return const SizedBox.shrink();
                return ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    children: <Widget>[
                      Image.memory(bytes, width: 118, height: 92, fit: BoxFit.cover),
                      Positioned(
                        top: 4,
                        left: 4,
                        child: SeverityBadge(
                          label: item.code,
                          backgroundColor: item.flag
                              ? MedifirstColors.emergencyRed
                              : MedifirstColors.brandPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArmDriftCard(List<BefastScoreItem> scorecard) {
    final armList = scorecard.where((s) => s.code == 'A' && s.timeseries.length >= 2).toList();
    if (armList.isEmpty) return const SizedBox.shrink();
    final samples = armList.first.timeseries;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: MedifirstCard(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                Text(
                  'Grafik Pronator Drift Lengan (8 dtk)',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
                Text(
                  '● Kiri (Biru)  ● Kanan (Merah)',
                  style: TextStyle(fontSize: 10.5, color: MedifirstColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ArmDriftChart(samples: samples),
          ],
        ),
      ),
    );
  }
}

class _DiseaseBox extends StatelessWidget {
  const _DiseaseBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: MedifirstColors.bgCanvas,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: MedifirstColors.borderDefault),
        ),
        child: Column(
          children: <Widget>[
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: MedifirstColors.textMuted),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
