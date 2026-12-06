import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';

/// Cek Dehidrasi Screen — Armstrong 1–8 Urine Color Scale + Clinical Symptoms + Optional Live BLE HR.
class DehydrationScreen extends StatefulWidget {
  const DehydrationScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<DehydrationScreen> createState() => _DehydrationScreenState();
}

class _DehydrationScreenState extends State<DehydrationScreen> {
  int _urineLevel = 2;
  double _hoursSinceDrink = 2.0;
  final Map<String, bool> _symptoms = <String, bool>{
    'extreme_thirst': false,
    'dry_mouth_skin': false,
    'orthostatic_dizzy': false,
    'low_urine_output': false,
    'fluid_loss_event': false,
    'confusion_or_fainting': false,
  };
  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _error;

  static const List<({int level, String label, Color color})> _urineColors =
      <({int level, String label, Color color})>[
    (level: 1, label: '1 · Bening', color: Color(0xFFFEFCE8)),
    (level: 2, label: '2 · Pucat', color: Color(0xFFFEF9C3)),
    (level: 3, label: '3 · Muda', color: Color(0xFFFEF08A)),
    (level: 4, label: '4 · Sedang', color: Color(0xFFFDE047)),
    (level: 5, label: '5 · Tua', color: Color(0xFFEAB308)),
    (level: 6, label: '6 · Gelap', color: Color(0xFFCA8A04)),
    (level: 7, label: '7 · Pekat', color: Color(0xFFA16207)),
    (level: 8, label: '8 · Sangat Pekat', color: Color(0xFF713F12)),
  ];

  static const List<({String key, String title, String subtitle, bool redFlag})> _symptomItems =
      <({String key, String title, String subtitle, bool redFlag})>[
    (
      key: 'extreme_thirst',
      title: 'Rasa Haus Berlebihan',
      subtitle: 'Sangat haus atau bibir terasa kering pecah-pecah.',
      redFlag: false,
    ),
    (
      key: 'dry_mouth_skin',
      title: 'Mulut Kering / Kulit Lambat Kembali',
      subtitle: 'Air liur sangat sedikit atau mata terasa cekung.',
      redFlag: false,
    ),
    (
      key: 'orthostatic_dizzy',
      title: 'Pusing / Kliyengan Saat Berdiri',
      subtitle: 'Pandangan berkunang-kunang atau lemas saat bangkit.',
      redFlag: false,
    ),
    (
      key: 'low_urine_output',
      title: 'Jarang Buang Air Kecil (>6–8 Jam)',
      subtitle: 'Belum BAK lama atau jumlah urin sangat sedikit.',
      redFlag: false,
    ),
    (
      key: 'fluid_loss_event',
      title: 'Diare / Muntah / Demam / Panas Ekstrem',
      subtitle: 'Sedang kehilangan cairan aktif dalam 24 jam terakhir.',
      redFlag: false,
    ),
    (
      key: 'confusion_or_fainting',
      title: 'Tanda Bahaya: Linglung / Lemas Berat / Hampir Pingsan',
      subtitle: 'Sulit diajak bicara, tidak mampu minum, atau nyaris pingsan.',
      redFlag: true,
    ),
  ];

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await widget.state.repository.apiService.evaluateDehydration(
        urineColorLevel: _urineLevel,
        symptoms: _symptoms,
        hoursSinceLastDrink: _hoursSinceDrink,
        liveHeartRateBpm: widget.state.isSmartwatchConnected ? widget.state.liveSmartwatchHr : null,
        baselineRestingHr: widget.state.profile.baselineRestingHr,
        age: widget.state.profile.age,
      );
      if (!mounted) return;
      setState(() => _result = res);
      await widget.state.recordTestHistory(
        testName: 'Cek Dehidrasi',
        verdict: '${res['severity_tier']} (Skor ${res['hydration_risk_score']}/100)',
        isHighRisk: (res['suggest_sos'] as bool?) ?? false,
      );
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal mengevaluasi hidrasi: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final connected = widget.state.isSmartwatchConnected;
        final liveHr = widget.state.liveSmartwatchHr;

        return MedifirstSubScreenScaffold(
          title: 'Cek Dehidrasi',
          activeNavTab: 1,
          body: _result != null
              ? _buildResultView(context, _result!)
              : MedifirstTestStepTemplate(
                  testTitle: 'Cek Dehidrasi',
                  stepSubtitle: 'Skala Warna Urin (1–8) & Gejala Klinis',
                  progress: 0.65,
                  primaryButtonKey: const Key('dehydration_submit_btn'),
                  primaryButtonLabel: 'Evaluasi Status Hidrasi',
                  primaryLoading: _loading,
                  onPrimaryPressed: _submit,
                  content: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // Smartwatch Real-Time Status Chip (Strictly truthful)
                      MedifirstCard(
                        backgroundColor: connected ? MedifirstColors.brandSoft : MedifirstColors.neutralCard,
                        borderColor: connected ? MedifirstColors.brandSoftBorder : MedifirstColors.borderDefault,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              connected ? Icons.watch_rounded : Icons.watch_off_rounded,
                              size: 18,
                              color: connected ? MedifirstColors.brandPrimary : MedifirstColors.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                connected && liveHr != null
                                    ? 'Smartwatch Terhubung: ${liveHr.round()} BPM (ikut dihitung untuk deteksi takikardia)'
                                    : 'Smartwatch Tidak Terhubung — penilaian menggunakan gejala klinis & skala warna urin.',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        '1. Pilih Warna Urin Terakhir Anda (Skala 1–8):',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      GridView.count(
                        crossAxisCount: 4,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 1.35,
                        children: _urineColors.map((item) {
                          final selected = _urineLevel == item.level;
                          final darkText = item.level <= 5;
                          return InkWell(
                            key: Key('urine_level_${item.level}'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _urineLevel = item.level),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: item.color,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected ? MedifirstColors.brandCrimson : MedifirstColors.borderStrong,
                                  width: selected ? 2.6 : 1,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                item.label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: darkText ? MedifirstColors.textPrimary : Colors.white,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      Text(
                        '2. Terakhir Minum Air: ${_hoursSinceDrink.round()} jam yang lalu',
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      Slider(
                        value: _hoursSinceDrink,
                        min: 0,
                        max: 16,
                        divisions: 16,
                        activeColor: MedifirstColors.brandPrimary,
                        label: '${_hoursSinceDrink.round()} jam',
                        onChanged: (v) => setState(() => _hoursSinceDrink = v),
                      ),
                      const SizedBox(height: 8),

                      const Text(
                        '3. Centang Gejala yang Dialami Saat Ini:',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      for (final item in _symptomItems)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: MedifirstCard(
                            backgroundColor: (_symptoms[item.key] == true && item.redFlag)
                                ? MedifirstColors.emergencySoft
                                : MedifirstColors.neutralCard,
                            borderColor: (_symptoms[item.key] == true)
                                ? (item.redFlag ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary)
                                : MedifirstColors.borderDefault,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            child: CheckboxListTile(
                              key: Key('dehyd_${item.key}'),
                              contentPadding: EdgeInsets.zero,
                              activeColor: item.redFlag ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
                              value: _symptoms[item.key] ?? false,
                              onChanged: (v) => setState(() => _symptoms[item.key] = v ?? false),
                              title: Text(
                                item.title,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: item.redFlag ? MedifirstColors.brandCrimson : MedifirstColors.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                item.subtitle,
                                style: const TextStyle(fontSize: 11, color: MedifirstColors.textMuted),
                              ),
                            ),
                          ),
                        ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(_error!, style: const TextStyle(color: MedifirstColors.emergencyRed, fontSize: 12)),
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildResultView(BuildContext context, Map<String, dynamic> res) {
    final score = (res['hydration_risk_score'] as num?)?.toInt() ?? 0;
    final suggestSos = (res['suggest_sos'] as bool?) ?? false;
    final steps = (res['rehydration_plan'] as List<dynamic>? ?? <dynamic>[]).map((e) => e.toString()).toList();
    final sources = (res['protocol_sources'] as List<dynamic>? ?? <dynamic>[]).map((e) => e.toString()).toList();
    final drivers = (res['key_drivers'] as List<dynamic>? ?? <dynamic>[]).map((e) => e.toString()).toList();

    return Container(
      key: const Key('dehydration_result_card'),
      child: MedifirstTestResultTemplate(
        testTitle: 'Hasil Cek Dehidrasi',
        headline: (res['headline'] as String?) ?? 'Hasil Evaluasi Hidrasi',
        isHighRisk: suggestSos || score >= 42,
        scoreBadgeLabel: 'SKOR RISIKO: $score/100',
        recommendedAction: (res['recommended_action'] as String?) ?? '',
        actionSteps: steps,
        sources: sources,
        disclaimer: (res['disclaimer'] as String?) ?? '',
        detailWidgets: <Widget>[
          const SizedBox(height: 10),
          MedifirstCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('Faktor Terdeteksi:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                for (final d in drivers)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $d', style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary)),
                  ),
              ],
            ),
          ),
        ],
        extraAction: OutlinedButton(
          onPressed: () => setState(() => _result = null),
          child: const Text('Ulangi Cek Dehidrasi'),
        ),
        onDismiss: () => context.pop(),
        onCallSos: () async {
          await widget.state.triggerSos(
            triggerSource: 'Hasil Cek Dehidrasi ($score/100)',
            notes: (res['headline'] as String?) ?? 'Indikasi Dehidrasi Berat',
          );
          if (context.mounted) context.push('/sos-pasien');
        },
      ),
    );
  }
}
