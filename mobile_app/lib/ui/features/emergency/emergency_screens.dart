import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/gps_helper.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 06 — Pasien SOS Active + 1 km Radar Map + Real-Time Nakes Ack + YouTube Alarm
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
      widget.state.startPatientAckPolling();
      if (widget.state.activeSos == null && !widget.state.sosLoading) {
        widget.state.triggerSos(
          triggerSource: 'SOS Pasien (Flutter)',
          notes: 'Aktivasi siaga medis darurat radius 1 km.',
        );
      }
    });
  }

  @override
  void dispose() {
    widget.state.stopPatientAckPolling();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final sos = widget.state.activeSos;
        final ringing = widget.state.isAlarmRinging;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: (sos?.acknowledged ?? false)
                ? MedifirstColors.safeGreen
                : MedifirstColors.emergencyRed,
            foregroundColor: Colors.white,
            title: Text(sos != null ? 'SOS AKTIF · #${sos.eventId}' : 'Mengaktifkan SOS...'),
            actions: <Widget>[
              if (ringing)
                IconButton(
                  tooltip: 'Matikan Suara Alarm',
                  onPressed: widget.state.stopAlarmSound,
                  icon: const Icon(Icons.volume_off_rounded),
                ),
            ],
          ),
          body: sos == null
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // Real-Time Responder Confirmation Banner
                      if (sos.acknowledged) ...<Widget>[
                        MedifirstCard(
                          backgroundColor: MedifirstColors.safeSoft,
                          borderColor: MedifirstColors.safeGreen,
                          borderWidth: 1.6,
                          child: Row(
                            children: <Widget>[
                              const Icon(Icons.check_circle_rounded, color: MedifirstColors.safeGreen, size: 24),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'DIKONFIRMASI REAL-TIME!\n${sos.acknowledgedBy ?? "Nakes Medifirst"} sedang menuju lokasi Anda.',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: MedifirstColors.safeGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Live YouTube Alarm Player Control Box (while ringing)
                      if (ringing) ...<Widget>[
                        MedifirstCard(
                          backgroundColor: MedifirstColors.emergencySoft,
                          borderColor: MedifirstColors.emergencyRed,
                          borderWidth: 1.5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  const Expanded(
                                    child: Text(
                                      '🔊 ALARM DARURAT AKTIF (Audio Terintegrasi)',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: MedifirstColors.emergencyDarkText,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: widget.state.stopAlarmSound,
                                    child: const Text(
                                      'Matikan',
                                      style: TextStyle(color: MedifirstColors.emergencyRed, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              widget.state.alarmController.buildYoutubePlayerWidget(),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      EmergencyRadarMap(locationLabel: sos.locationLabel),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => openGoogleMapsRoute(sos.lat, sos.lng),
                          icon: const Icon(Icons.map_rounded, size: 17, color: MedifirstColors.brandPrimary),
                          label: Text(
                            'Buka Lokasi GPS di Google Maps (${sos.lat.toStringAsFixed(4)}, ${sos.lng.toStringAsFixed(4)})',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const MedifirstCard(
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          alignment: WrapAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'LAN/Push Broadcast: Terkirim ✓',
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
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: () async {
                            await widget.state.clearActiveSos();
                            if (context.mounted) context.go('/beranda');
                          },
                          child: const Text(
                            'Batalkan & Matikan SOS di Semua Perangkat',
                            style: TextStyle(color: MedifirstColors.emergencyRed, fontWeight: FontWeight.w700),
                          ),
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

/// Screen 07 — Nakes / Penolong Incoming Emergency Alert + Live YouTube PbVG9IIgqCQ Alarm + Critical Med Card
class SosNakesScreen extends StatelessWidget {
  const SosNakesScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = state.profile;
        final sos = state.activeSos;
        final ps = sos?.patientSummary;
        final ringing = state.isAlarmRinging;

        final patientName = (ps?['full_name'] as String?) ?? p.fullName;
        final patientAge = (ps?['age'] as num?)?.round() ?? p.age.round();
        final bloodType = (ps?['blood_type'] as String?) ?? p.bloodType;
        final hasAnticoag = (ps?['anticoagulants'] as bool?) ?? p.anticoagulants;
        final hasInsulin = (ps?['insulin_or_sulfonylurea'] as bool?) ?? p.insulinOrSulfonylurea;
        final allergies = ps?['drug_allergies'] is List
            ? (ps!['drug_allergies'] as List<dynamic>).map((e) => e.toString()).toList()
            : p.drugAllergies;
        final conditions = ps?['conditions'] is List
            ? (ps!['conditions'] as List<dynamic>).map((e) => e.toString()).toList()
            : p.activeConditions;
        final contact = (ps?['emergency_contact'] as String?) ?? p.emergencyContact;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: ringing ? MedifirstColors.emergencyRed : MedifirstColors.darkSurface,
            foregroundColor: Colors.white,
            title: Text(ringing ? '🚨 ALARM SOS MASUK!' : 'Mode Nakes / Penolong (1 km)'),
            actions: <Widget>[
              if (ringing)
                IconButton(
                  tooltip: 'Matikan Alarm',
                  onPressed: state.stopAlarmSound,
                  icon: const Icon(Icons.volume_off_rounded),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Embedded YouTube PbVG9IIgqCQ Alarm Strip (when ringing)
                if (ringing) ...<Widget>[
                  MedifirstCard(
                    backgroundColor: MedifirstColors.darkSurface,
                    borderColor: MedifirstColors.emergencyRed,
                    borderWidth: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            const Expanded(
                              child: Text(
                                '🚨 SUARA ALARM AKTIF (Audio Terintegrasi)',
                                style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: MedifirstColors.emergencyRed,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                minimumSize: Size.zero,
                              ),
                              onPressed: state.stopAlarmSound,
                              child: const Text('Matikan Alarm', style: TextStyle(fontSize: 11)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        state.alarmController.buildYoutubePlayerWidget(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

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
                        '$patientName · $patientAge Tahun · Gol. $bloodType',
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
                      if (hasAnticoag)
                        const ClinicalAlertBox(
                          title: 'OBAT KRITIS: Antikoagulan',
                          detail: 'Evaluasi trombolisis IGD & risiko perdarahan segera!',
                        ),
                      if (hasInsulin)
                        const ClinicalAlertBox(
                          title: 'Obat Diabetes: Insulin/Sulfonilurea',
                          detail: 'Waspada hipoglikemia — cek gula darah kapiler (GDS).',
                        ),
                      if (allergies.isNotEmpty)
                        ClinicalAlertBox(
                          title: 'Alergi Obat Terdaftar',
                          detail: allergies.join(', '),
                        ),
                      const SizedBox(height: 10),
                      Text(
                        'Riwayat Penyakit: ${conditions.isEmpty ? "Tidak ada" : conditions.join(", ")}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Kontak Keluarga: $contact',
                        style: const TextStyle(fontSize: 12, color: MedifirstColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => openGoogleMapsRoute(
                      sos?.lat ?? -6.8915,
                      sos?.lng ?? 107.6107,
                    ),
                    icon: const Icon(Icons.directions_rounded, color: MedifirstColors.brandPrimary),
                    label: const Text('Buka Rute Navigasi Google Maps →'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    key: const Key('nakes_confirm_btn'),
                    style: ElevatedButton.styleFrom(backgroundColor: MedifirstColors.safeGreen),
                    onPressed: () async {
                      await state.acknowledgeActiveSos();
                      if (context.mounted) context.push('/p3k');
                    },
                    child: const Text('Konfirmasi Respons & Matikan Alarm →'),
                  ),
                ),
                if (!ringing) ...<Widget>[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: state.testAlarmPreview,
                      icon: const Icon(Icons.volume_up_rounded),
                      label: const Text('Uji Suara Alarm Darurat (MP3 Terintegrasi)'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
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
