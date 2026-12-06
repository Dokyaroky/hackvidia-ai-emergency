import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';

/// Metode SEPSIS Screen — Validated Sepsis-3 qSOFA (0–3) + Infection Sources + Live BLE Smartwatch Vitals.
class SepsisScreen extends StatefulWidget {
  const SepsisScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<SepsisScreen> createState() => _SepsisScreenState();
}

class _SepsisScreenState extends State<SepsisScreen> {
  bool _alteredMental = false;
  bool _highRespRate = false;
  bool _lowBpOrShock = false;
  bool _chillsMottled = false;
  bool _noUrine12h = false;
  double _temperatureC = 37.2;
  final Set<String> _selectedSources = <String>{};

  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _error;

  static const List<({String id, String label})> _sources = <({String id, String label})>[
    (id: 'respiratory', label: 'Paru / Batuk Demam'),
    (id: 'urinary', label: 'Saluran Kemih (ISK)'),
    (id: 'wound_skin', label: 'Luka Terinfeksi'),
    (id: 'abdomen', label: 'Infeksi Perut / Diare'),
    (id: 'post_op', label: 'Pasca-Operasi'),
    (id: 'unknown_fever', label: 'Demam Tanpa Sebab Jelas'),
  ];

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final connected = widget.state.isSmartwatchConnected;
      final res = await widget.state.repository.apiService.evaluateSepsisQsofa(
        alteredMentalStatus: _alteredMental,
        respiratoryRateHigh: _highRespRate,
        lowSystolicBpOrShock: _lowBpOrShock,
        temperatureC: _temperatureC,
        liveHeartRateBpm: connected ? widget.state.liveSmartwatchHr : null,
        liveSpo2Pct: connected ? widget.state.liveSmartwatchSpo2 : null,
        infectionSources: _selectedSources.toList(),
        chillsOrMottledSkin: _chillsMottled,
        noUrine12h: _noUrine12h,
        age: widget.state.profile.age,
        immunocompromisedOrDiabetes: widget.state.profile.diabetes,
      );
      if (!mounted) return;
      setState(() => _result = res);
      await widget.state.recordTestHistory(
        testName: 'Metode SEPSIS (qSOFA)',
        verdict: 'qSOFA ${res['qsofa_score']}/3 · Risiko ${res['sepsis_risk_score']}/100',
        isHighRisk: (res['suggest_sos'] as bool?) ?? false,
      );
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal menghitung skor qSOFA: $e');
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
        final hr = widget.state.liveSmartwatchHr;
        final spo2 = widget.state.liveSmartwatchSpo2;

        return MedifirstSubScreenScaffold(
          title: 'Metode SEPSIS (qSOFA)',
          activeNavTab: 1,
          body: _result != null
              ? _buildResultView(context, _result!)
              : MedifirstTestStepTemplate(
                  testTitle: 'Metode SEPSIS',
                  stepSubtitle: 'Skrining Cepat qSOFA (Sepsis-3) + Vital',
                  progress: 0.72,
                  primaryButtonKey: const Key('sepsis_submit_btn'),
                  primaryButtonLabel: 'Hitung Skor qSOFA & Risiko Sepsis',
                  primaryLoading: _loading,
                  onPrimaryPressed: _submit,
                  content: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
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
                                connected
                                    ? 'Smartwatch Terhubung: HR ${hr?.round() ?? "--"} BPM · SpO₂ ${spo2?.round() ?? "--"}% (otomatis dimasukkan ke skor Sepsis)'
                                    : 'Smartwatch Tidak Terhubung — skor qSOFA dihitung dari pemeriksaan klinis & suhu di bawah.',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        '1. 3 Kriteria Utama qSOFA (Skor ≥2 = Darurat IGD):',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      _qsofaTile(
                        key: const Key('sepsis_mental_cb'),
                        code: 'M',
                        title: 'Perubahan Kesadaran / Bingung Mendadak',
                        subtitle: 'Linglung, bicara melantur, atau sangat mengantuk sulit dibangunkan (GCS < 15).',
                        value: _alteredMental,
                        onChanged: (v) => setState(() => _alteredMental = v),
                      ),
                      _qsofaTile(
                        key: const Key('sepsis_resp_cb'),
                        code: 'R',
                        title: 'Napas Cepat ≥ 22 kali/menit atau Sesak',
                        subtitle: 'Napas tampak sangat cepat atau terengah-engah saat istirahat.',
                        value: _highRespRate,
                        onChanged: (v) => setState(() => _highRespRate = v),
                      ),
                      _qsofaTile(
                        key: const Key('sepsis_bp_cb'),
                        code: 'BP',
                        title: 'Tekanan Darah Sistolik ≤ 100 mmHg / Tanda Syok',
                        subtitle: 'Tensi rendah, tangan/kaki dingin pucat, nadi lemah, atau pusing hebat.',
                        value: _lowBpOrShock,
                        onChanged: (v) => setState(() => _lowBpOrShock = v),
                      ),
                      const SizedBox(height: 12),

                      Text(
                        '2. Suhu Tubuh Saat Ini: ${_temperatureC.toStringAsFixed(1)} °C',
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      Slider(
                        value: _temperatureC,
                        min: 34.5,
                        max: 41.5,
                        divisions: 70,
                        activeColor: (_temperatureC >= 38.3 || _temperatureC < 36.0)
                            ? MedifirstColors.brandCrimson
                            : MedifirstColors.brandPrimary,
                        label: '${_temperatureC.toStringAsFixed(1)}°C',
                        onChanged: (v) => setState(() => _temperatureC = v),
                      ),
                      const SizedBox(height: 6),

                      const Text(
                        '3. Dugaan Sumber Infeksi (Opsional):',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _sources.map((s) {
                          final active = _selectedSources.contains(s.id);
                          return FilterChip(
                            label: Text(s.label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                            selected: active,
                            selectedColor: MedifirstColors.brandSoft,
                            checkmarkColor: MedifirstColors.brandPrimary,
                            onSelected: (sel) => setState(() {
                              if (sel) {
                                _selectedSources.add(s.id);
                              } else {
                                _selectedSources.remove(s.id);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),

                      const Text(
                        '4. Tanda Bahaya Tambahan:',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: MedifirstColors.brandCrimson,
                        title: const Text('Menggigil hebat / kulit belang kebiruan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        value: _chillsMottled,
                        onChanged: (v) => setState(() => _chillsMottled = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: MedifirstColors.brandCrimson,
                        title: const Text('Tidak buang air kecil > 12 jam', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        value: _noUrine12h,
                        onChanged: (v) => setState(() => _noUrine12h = v),
                      ),
                      if (_error != null)
                        Text(_error!, style: const TextStyle(color: MedifirstColors.emergencyRed, fontSize: 12)),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _qsofaTile({
    required Key key,
    required String code,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MedifirstCard(
        backgroundColor: value ? MedifirstColors.emergencySoft : MedifirstColors.neutralCard,
        borderColor: value ? MedifirstColors.brandCrimson : MedifirstColors.borderDefault,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: CheckboxListTile(
          key: key,
          contentPadding: EdgeInsets.zero,
          activeColor: MedifirstColors.brandCrimson,
          value: value,
          onChanged: (v) => onChanged(v ?? false),
          secondary: CircleAvatar(
            radius: 16,
            backgroundColor: value ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
            child: Text(code, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
          ),
          title: Text(title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: MedifirstColors.textMuted)),
        ),
      ),
    );
  }

  Widget _buildResultView(BuildContext context, Map<String, dynamic> res) {
    final qsofa = (res['qsofa_score'] as num?)?.toInt() ?? 0;
    final risk = (res['sepsis_risk_score'] as num?)?.toInt() ?? 0;
    final suggestSos = (res['suggest_sos'] as bool?) ?? false;
    final steps = (res['first_aid_steps'] as List<dynamic>? ?? <dynamic>[]).map((e) => e.toString()).toList();
    final sources = (res['protocol_sources'] as List<dynamic>? ?? <dynamic>[]).map((e) => e.toString()).toList();
    final breakdown = (res['qsofa_breakdown'] as List<dynamic>? ?? <dynamic>[]).whereType<Map<String, dynamic>>().toList();

    return Container(
      key: const Key('sepsis_result_card'),
      child: MedifirstTestResultTemplate(
        testTitle: 'Hasil Metode SEPSIS',
        headline: (res['headline'] as String?) ?? 'Evaluasi qSOFA Selesai',
        isHighRisk: suggestSos || qsofa >= 2,
        scoreBadgeLabel: 'qSOFA $qsofa/3 · RISIKO $risk/100',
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
                const Text('Rincian Skor qSOFA:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                for (final item in breakdown)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: <Widget>[
                        SeverityBadge(
                          label: item['flag'] == true ? '${item['code']} +1' : '${item['code']} 0',
                          backgroundColor:
                              item['flag'] == true ? MedifirstColors.brandCrimson : MedifirstColors.safeGreen,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${item['title']}: ${item['detail']}',
                            style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        extraAction: OutlinedButton(
          onPressed: () => setState(() => _result = null),
          child: const Text('Ulangi Skrining Sepsis'),
        ),
        onDismiss: () => context.pop(),
        onCallSos: () async {
          await widget.state.triggerSos(
            triggerSource: 'Metode SEPSIS (qSOFA $qsofa/3)',
            notes: (res['igd_handoff_summary'] as String?) ?? 'Darurat Dugaan Sepsis',
          );
          if (context.mounted) context.push('/sos-pasien');
        },
      ),
    );
  }
}
