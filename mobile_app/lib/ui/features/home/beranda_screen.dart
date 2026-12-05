import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 04 — Beranda (Giant SOS + Live AI #2 Status Pill + Smartwatch Summary + Berita Kesehatan)
class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.state.holisticResult == null && !widget.state.holisticLoading) {
        widget.state.refreshHomeHolistic();
      }
    });
  }

  Future<void> _activateSos() async {
    await widget.state.triggerSos(
      triggerSource: 'Tombol SOS Beranda (Flutter)',
      notes: 'Pengguna menekan SOS langsung dari Beranda Medifirst.',
    );
    if (mounted) context.push('/sos-pasien');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final p = widget.state.profile;
        final hol = widget.state.holisticResult;
        final watch = widget.state.wearableResult;
        final hr = (watch?.latestHr ?? p.baselineRestingHr).round();
        final spo2 = (watch?.latestSpo2 ?? 98.0).round();

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Halo, ${p.fullName}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Gol. ${p.bloodType} · ${widget.state.isMember ? "Medifirst Member" : "Paket Basic"}',
                  style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
                ),
              ],
            ),
            actions: <Widget>[
              IconButton(
                tooltip: 'Refresh AI #2',
                onPressed: widget.state.refreshHomeHolistic,
                icon: const Icon(Icons.refresh_rounded),
              ),
              IconButton(
                tooltip: 'Tampilan Nakes Demo',
                onPressed: () => context.push('/sos-nakes'),
                icon: const Icon(Icons.medical_services_outlined, color: MedifirstColors.brandPrimary),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: widget.state.refreshHomeHolistic,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Live AI #2 Status Pill
                  MedifirstCard(
                    backgroundColor: (hol?.suggestSos ?? false)
                        ? MedifirstColors.emergencySoft
                        : MedifirstColors.brandSoft,
                    borderColor: (hol?.suggestSos ?? false)
                        ? MedifirstColors.emergencyBorder
                        : MedifirstColors.brandSoftBorder,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    onTap: () => context.push('/hasil-ai'),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          (hol?.suggestSos ?? false)
                              ? Icons.warning_amber_rounded
                              : Icons.verified_user_rounded,
                          color: (hol?.suggestSos ?? false)
                              ? MedifirstColors.emergencyRed
                              : MedifirstColors.brandPrimary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: widget.state.holisticLoading
                              ? const Text(
                                  'Memuat Triase AI #2 Holistik...',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                )
                              : Text(
                                  hol != null
                                      ? 'AI #2: ${hol.readableTriage} · SpO₂ $spo2% · ${p.activeConditions.take(2).join(", ")}'
                                      : 'Ketuk untuk evaluasi AI #2 Holistik + Riwayat Medis',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: MedifirstColors.textPrimary,
                                  ),
                                ),
                        ),
                        const Icon(Icons.chevron_right_rounded, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Giant Red SOS Hero Button
                  GiantSosButton(
                    onPressed: _activateSos,
                    isLoading: widget.state.sosLoading,
                  ),
                  const SizedBox(height: 18),

                  // Smartwatch Summary Card -> Screen 05
                  MedifirstCard(
                    key: const Key('smartwatch_summary_card'),
                    onTap: () => context.push('/smartwatch'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Ringkasan Smartwatch & AI',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                              ),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Detail →',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: MedifirstColors.brandPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            _MiniVital(label: 'HEART RATE', value: '$hr bpm', color: MedifirstColors.emergencyRed),
                            const SizedBox(width: 8),
                            _MiniVital(label: 'SPO2', value: '$spo2%', color: MedifirstColors.safeGreen),
                            const SizedBox(width: 8),
                            const _MiniVital(label: 'LANGKAH', value: '4.280', color: MedifirstColors.brandPrimary),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Quick Launch B.E.F.A.S.T. AI Screening
                  MedifirstCard(
                    backgroundColor: MedifirstColors.brandSoft,
                    borderColor: MedifirstColors.brandSoftBorder,
                    onTap: () => context.push('/befast'),
                    child: const Row(
                      children: <Widget>[
                        Icon(Icons.face_retouching_natural_rounded, color: MedifirstColors.brandPrimary, size: 28),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Tes Cepat B.E.F.A.S.T. Stroke AI',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: MedifirstColors.brandHover,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Skrining berurutan B → E → F → A → S → T + Golden Window 4,5 jam',
                                style: TextStyle(fontSize: 11.5, color: MedifirstColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios_rounded, size: 15, color: MedifirstColors.brandPrimary),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Berita Kesehatan
                  const Text(
                    'Berita Kesehatan & Kesiapsiagaan',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  MedifirstCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const SeverityBadge(
                          label: 'EDUKASI STROKE',
                          backgroundColor: MedifirstColors.brandPrimary,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Kenali Golden Window 4,5 Jam pada Dugaan Stroke Akut',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Penanganan cepat di IGD dengan fasilitas stroke dapat menyelamatkan jutaan neuron setiap menitnya. Catat jam onset gejala sejak menit pertama.',
                          style: TextStyle(fontSize: 12, color: MedifirstColors.textMuted, height: 1.4),
                        ),
                        const SizedBox(height: 6),
                        TextButton(
                          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero),
                          onPressed: () {
                            widget.state.selectTopic('stroke');
                            context.push('/topik');
                          },
                          child: const Text('Baca Panduan Pertolongan Stroke →'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const SafetyDisclaimerText(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniVital extends StatelessWidget {
  const _MiniVital({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: MedifirstColors.bgCanvas,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: MedifirstColors.borderDefault),
        ),
        child: Column(
          children: <Widget>[
            Text(
              label,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: MedifirstColors.textMuted,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
