import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 06 — Pasien SOS Active + 1 km Radar Map + Nearby Responders ETA
class SosPasienScreen extends StatefulWidget {
  const SosPasienScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<SosPasienScreen> createState() => _SosPasienScreenState();
}

class _SosPasienScreenState extends State<SosPasienScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.state.activeSos == null && !widget.state.sosLoading) {
        widget.state.triggerSos(
          triggerSource: 'SOS Pasien (Flutter)',
          notes: 'Aktivasi siaga medis darurat radius 1 km.',
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final sos = widget.state.activeSos;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: MedifirstColors.emergencyRed,
            foregroundColor: Colors.white,
            title: Text(sos != null ? 'SOS AKTIF · #${sos.eventId}' : 'Mengaktifkan SOS...'),
          ),
          body: sos == null
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      EmergencyRadarMap(locationLabel: sos.locationLabel),
                      const SizedBox(height: 12),
                      const MedifirstCard(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          alignment: WrapAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'FCM Push: Terkirim ✓',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: MedifirstColors.safeGreen),
                            ),
                            Text(
                              'SMS Keluarga: ✓',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: MedifirstColors.brandPrimary),
                            ),
                            Text(
                              'PSC 119: Siaga',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: MedifirstColors.emergencyRed),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      MedifirstCard(
                        backgroundColor: MedifirstColors.safeSoft,
                        borderColor: MedifirstColors.safeBorder,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'RESPONS DITERIMA · PENOLONG MENUJU LOKASI',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: MedifirstColors.safeGreen,
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (final r in sos.responders)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 5),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            r.name,
                                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                                          ),
                                          Text(
                                            '${r.role} · ${r.distanceMeters} m',
                                            style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textSecondary),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SeverityBadge(
                                      label: '${r.etaMinutes} mnt',
                                      backgroundColor: MedifirstColors.safeGreen,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => context.push('/p3k'),
                          icon: const Icon(Icons.healing_rounded),
                          label: const Text('Buka Panduan Aksi P3K Sambil Menunggu'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('switch_to_nakes_btn'),
                          onPressed: () => context.push('/sos-nakes'),
                          icon: const Icon(Icons.medical_services_rounded),
                          label: const Text('Demo: Lihat Tampilan Nakes / Penolong →'),
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

/// Screen 07 — Nakes / Penolong Incoming Emergency Alert + Critical Medication Warning Card
class SosNakesScreen extends StatelessWidget {
  const SosNakesScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  Widget build(BuildContext context) {
    final p = state.profile;
    final sos = state.activeSos;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: MedifirstColors.darkSurface,
        foregroundColor: Colors.white,
        title: const Text('Mode Nakes / Penolong (1 km)'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            MedifirstCard(
              backgroundColor: MedifirstColors.emergencySoft,
              borderColor: MedifirstColors.emergencyRed,
              borderWidth: 1.6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SeverityBadge(
                    label: 'NOTIFIKASI DARURAT MASUK · 180 METER',
                    backgroundColor: MedifirstColors.emergencyRed,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${p.fullName} · ${p.age.round()} Tahun · Gol. ${p.bloodType}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    sos != null
                        ? 'Sumber: ${sos.triggerSource} · ${sos.notes}'
                        : 'Indikasi Darurat Medis — Membutuhkan Pertolongan Pertama Segera.',
                    style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            MedifirstCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Ringkasan Medis Kritis Pasien (Dari AI #2)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  if (p.anticoagulants)
                    const ClinicalAlertBox(
                      title: 'OBAT KRITIS: Antikoagulan',
                      detail: 'Evaluasi trombolisis IGD & risiko perdarahan segera!',
                    ),
                  if (p.insulinOrSulfonylurea)
                    const ClinicalAlertBox(
                      title: 'Obat Diabetes: Insulin/Sulfonilurea',
                      detail: 'Waspada hipoglikemia — cek gula darah kapiler (GDS).',
                    ),
                  if (p.drugAllergies.isNotEmpty)
                    ClinicalAlertBox(
                      title: 'Alergi Obat Terdaftar',
                      detail: p.drugAllergies.join(', '),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    'Riwayat Penyakit: ${p.activeConditions.isEmpty ? "Tidak ada" : p.activeConditions.join(", ")}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kontak Keluarga: ${p.emergencyContact}',
                    style: const TextStyle(fontSize: 12, color: MedifirstColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const Key('nakes_confirm_btn'),
                style: ElevatedButton.styleFrom(backgroundColor: MedifirstColors.safeGreen),
                onPressed: () {
                  state.appendSosTimeline('Nakes/Penolong mengonfirmasi respons & menuju lokasi');
                  state.addActivity('Mode Nakes: Respons dikonfirmasi & panduan P3K dibuka');
                  context.push('/p3k');
                },
                child: const Text('Konfirmasi Respons & Menuju Lokasi →'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Screen 08 — Aksi P3K Checklist & Emergency Timeline Report
class AksiP3kScreen extends StatefulWidget {
  const AksiP3kScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<AksiP3kScreen> createState() => _AksiP3kScreenState();
}

class _AksiP3kScreenState extends State<AksiP3kScreen> {
  final List<bool> _checks = <bool>[true, false, false, false];

  static const List<String> _steps = <String>[
    'Pastikan lokasi aman, periksa kesadaran & jalan napas korban.',
    'Posisikan miring mantap / kepala sedikit terangkat (~30°).',
    'JANGAN beri makan, minum, atau obat apa pun lewat mulut.',
    'Sampaikan waktu onset gejala & riwayat antikoagulan ke tim PSC 119 / IGD.',
  ];

  @override
  Widget build(BuildContext context) {
    final timeline = widget.state.activeSos?.timeline ??
        const <String>[
          '09:41 · SOS diaktifkan (radius 1 km + Puskesmas/PSC 119)',
          '09:41 · dr. Nadia Putri menerima tugas (180 m)',
          '09:42 · Panduan Aksi P3K aktif',
        ];

    return Scaffold(
      appBar: AppBar(title: const Text('Aksi P3K & Timeline Darurat')),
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
                    'Checklist Pertolongan Pertama (P3K)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  for (int i = 0; i < _steps.length; i++)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: _checks[i],
                      onChanged: (v) => setState(() => _checks[i] = v ?? false),
                      title: Text(
                        _steps[i],
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: i == 2 ? MedifirstColors.emergencyDarkText : MedifirstColors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            MedifirstCard(
              backgroundColor: MedifirstColors.bgCanvas,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Emergency Timeline Report (PSC 119)',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  for (final item in timeline)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text('• ', style: TextStyle(fontWeight: FontWeight.w800)),
                          Expanded(child: Text(item, style: const TextStyle(fontSize: 12))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  await widget.state.addActivity('Aksi P3K selesai & serah terima PSC 119 dicatat');
                  if (context.mounted) context.go('/beranda');
                },
                child: const Text('Selesai & Simpan Laporan ke Profil'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
