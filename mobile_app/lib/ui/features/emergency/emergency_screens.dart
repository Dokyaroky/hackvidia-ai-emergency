import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/gps_helper.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 06 — Pasien SOS Active (Figma `Home - SOS waiting` 20:76 & `responded` 20:81)
/// + 1 km Radar Map + Real-Time Nakes Ack + Call & Cross-Device Emergency Chat.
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
          triggerSource: 'SOS Pasien',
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
          backgroundColor: MedifirstColors.bgCanvas,
          appBar: AppBar(
            backgroundColor: (sos?.acknowledged ?? false)
                ? MedifirstColors.safeGreen
                : MedifirstColors.brandCrimson,
            foregroundColor: Colors.white,
            title: Text(
              sos != null ? 'SOS AKTIF · #${sos.eventId}' : 'Mengaktifkan SOS...',
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
            ),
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
                      // Status Header matching Figma `Home - SOS (waiting)` / `(responded)`
                      if (sos.acknowledged) ...<Widget>[
                        MedifirstCard(
                          backgroundColor: MedifirstColors.safeSoft,
                          borderColor: MedifirstColors.safeGreen,
                          borderWidth: 1.6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  const Icon(Icons.check_circle_rounded, color: MedifirstColors.safeGreen, size: 24),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Bantuan sedang menuju lokasi Anda!\n${sos.acknowledgedBy ?? "Nakes Medifirst"} telah merespons.',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: MedifirstColors.safeGreen,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: MedifirstTealPillButton(
                                      label: 'Call',
                                      icon: Icons.call_rounded,
                                      onPressed: () => context.push('/sos-call'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: MedifirstCrimsonButton(
                                      label: 'Chat',
                                      icon: Icons.chat_rounded,
                                      onPressed: () => context.push('/sos-chat'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ] else ...<Widget>[
                        const Text(
                          'Mencari bantuan...',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Kontak darurat & penolong sekitar telah dihubungi',
                          style: TextStyle(fontSize: 12.5, color: MedifirstColors.textMuted),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: MedifirstColors.neutralCard,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  CircleAvatar(radius: 4.5, backgroundColor: MedifirstColors.safeDotGreen),
                                  SizedBox(width: 6),
                                  Text('GPS aktif', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: MedifirstColors.neutralCard,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Radius 1 km · Penolong & Puskesmas',
                                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ],

                      if (ringing) ...<Widget>[
                        MedifirstCard(
                          backgroundColor: MedifirstColors.emergencySoft,
                          borderColor: MedifirstColors.brandCrimson,
                          child: Row(
                            children: <Widget>[
                              const Icon(Icons.volume_up_rounded, color: MedifirstColors.brandCrimson),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Alarm SOS Aktif (Audio Terintegrasi)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: MedifirstColors.emergencyDarkText,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: widget.state.stopAlarmSound,
                                child: const Text('Matikan', style: TextStyle(color: MedifirstColors.brandCrimson)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // 1 km Radar Map Visual
                      MedifirstCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Lokasi Siaran: ${sos.locationLabel}',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 185,
                              width: double.infinity,
                              child: EmergencyRadarMap(locationLabel: sos.locationLabel),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Nearby Responders List
                      if (sos.responders.isNotEmpty) ...<Widget>[
                        const Text(
                          'Penolong & Nakes Terdekat (≤ 1 km)',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        for (final r in sos.responders)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: MedifirstCard(
                              backgroundColor: MedifirstColors.neutralCard,
                              borderColor: Colors.transparent,
                              child: Row(
                                children: <Widget>[
                                  const CircleAvatar(
                                    backgroundColor: MedifirstColors.brandPrimary,
                                    child: Icon(Icons.medical_services_rounded, color: Colors.white, size: 18),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(r.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                                        Text(
                                          '${r.role} · ${r.distanceMeters} m · ±${r.etaMinutes.round()} menit',
                                          style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SeverityBadge(label: 'DISIAGAKAN', backgroundColor: MedifirstColors.brandCrimson),
                                ],
                              ),
                            ),
                          ),
                      ],

                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: MedifirstTealPillButton(
                              label: 'Chat Darurat',
                              icon: Icons.chat_bubble_outline_rounded,
                              onPressed: () => context.push('/sos-chat'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: MedifirstCrimsonButton(
                              label: 'Panggil 119',
                              icon: Icons.phone_in_talk_rounded,
                              onPressed: () => context.push('/sos-call'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('switch_to_nakes_btn'),
                          onPressed: () => context.push('/sos-nakes'),
                          icon: const Icon(Icons.medical_services_rounded, color: MedifirstColors.brandPrimary),
                          label: const Text('Lihat Tampilan Nakes / Penolong →'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      MedifirstNeutralButton(
                        label: 'Batalkan & Matikan SOS di Semua Perangkat',
                        onPressed: () async {
                          await widget.state.clearActiveSos();
                          if (context.mounted) context.go('/beranda');
                        },
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

/// Screen 07 — Mode Siaga Nakes / Penolong (Figma `Alert` 20:2 & `Alert Acc` 144:5348)
/// Shows real Haversine distance in meters, crimson Medical ID card + critical medication guardrails.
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
        final hrRaw = ps?['heart_rate_bpm'];
        final hrLabel = hrRaw != null ? '$hrRaw BPM (Smartwatch)' : 'Smartwatch tidak terhubung';
        final hasAnticoag = (ps?['anticoagulants'] as bool?) ?? p.anticoagulants;
        final hasInsulin = (ps?['insulin_or_sulfonylurea'] as bool?) ?? p.insulinOrSulfonylurea;
        final allergies = ps?['drug_allergies'] is List
            ? (ps!['drug_allergies'] as List<dynamic>).map((e) => e.toString()).toList()
            : p.drugAllergies;
        final conditions = ps?['conditions'] is List
            ? (ps!['conditions'] as List<dynamic>).map((e) => e.toString()).toList()
            : p.activeConditions;
        final contact = (ps?['emergency_contact'] as String?) ?? p.emergencyContact;
        final distM = state.incomingSosDistanceM;
        final etaMin = state.incomingSosEtaMin;
        final distLabel = distM != null ? '$distM m · ±${etaMin ?? 2} menit' : 'Radius ≤ 1 km';

        return Scaffold(
          backgroundColor: MedifirstColors.bgCanvas,
          appBar: AppBar(
            backgroundColor: ringing ? MedifirstColors.emergencyRed : MedifirstColors.brandCrimson,
            foregroundColor: Colors.white,
            title: Text(
              ringing ? 'ALARM SOS MASUK!' : 'Mode Nakes / Penolong (1 km)',
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
            ),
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
                                'SUARA ALARM AKTIF (Audio Terintegrasi)',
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

                // Reusable Figma Crimson Medical ID Card (`Alert Acc` 144:5348)
                MedifirstMedicalIdCard(
                  patientTitle: 'Ada seseorang dalam keadaan darurat!\n$patientName ($patientAge thn) · $distLabel',
                  heartRateLabel: hrLabel,
                  bloodType: bloodType,
                  allergies: allergies.join(', '),
                  conditions: conditions.join(', '),
                  medications: <String>[
                    if (hasAnticoag) 'Antikoagulan',
                    if (hasInsulin) 'Insulin/Sulfonilurea',
                  ],
                  emergencyContact: contact,
                  crimsonTheme: true,
                ),
                const SizedBox(height: 12),

                // Critical Medication Clinical Guardrails (AI #2)
                if (hasAnticoag || hasInsulin || allergies.isNotEmpty)
                  MedifirstCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Peringatan Keamanan Klinis (AI #2)',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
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
                      ],
                    ),
                  ),
                const SizedBox(height: 12),

                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => openGoogleMapsRoute(sos?.lat ?? -6.8915, sos?.lng ?? 107.6107),
                        icon: const Icon(Icons.directions_rounded, size: 17, color: MedifirstColors.brandPrimary),
                        label: const Text('Rute Maps', style: TextStyle(fontSize: 12.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/sos-chat'),
                        icon: const Icon(Icons.chat_rounded, size: 17, color: MedifirstColors.brandCrimson),
                        label: const Text('Chat Pasien', style: TextStyle(fontSize: 12.5)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: MedifirstNeutralButton(
                        label: 'Tolak',
                        onPressed: () {
                          state.stopAlarmSound();
                          context.go('/beranda');
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: MedifirstCrimsonButton(
                        key: const Key('nakes_confirm_btn'),
                        label: 'Bantu & Konfirmasi →',
                        icon: Icons.check_circle_rounded,
                        onPressed: () async {
                          await state.acknowledgeActiveSos();
                          if (context.mounted) context.push('/p3k');
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Screen 08 — Panduan Aksi P3K Darurat & Timeline Respons
class AksiP3kScreen extends StatelessWidget {
  const AksiP3kScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final sos = state.activeSos;
        return MedifirstSubScreenScaffold(
          title: 'Aksi P3K & Timeline Darurat',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const MedifirstCard(
                backgroundColor: MedifirstColors.safeSoft,
                borderColor: MedifirstColors.safeGreen,
                child: Row(
                  children: <Widget>[
                    Icon(Icons.health_and_safety_rounded, color: MedifirstColors.safeGreen, size: 24),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Anda terdaftar sebagai Penolong Aktif. Ikuti langkah P3K aman sambil menunggu tim Puskesmas / PSC 119 tiba.',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MedifirstColors.safeGreen),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Langkah P3K Anti-Panik di Lokasi:',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final step in const <String>[
                '1. Pastikan lingkungan aman (3A) dan cek kesadaran serta pernapasan korban.',
                '2. Jika tidak bernapas normal: segera mulai kompresi dada CPR 100–120x/menit sedalam 5–6 cm.',
                '3. Jika dugaan stroke (B.E.F.A.S.T.): catat jam onset gejala dan JANGAN beri makan/minum/obat lewat mulut.',
                '4. Sampaikan Medical ID (alergi & obat rutin seperti antikoagulan/insulin) ke tim medis saat tiba.',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: MedifirstCard(
                    backgroundColor: MedifirstColors.neutralCard,
                    borderColor: Colors.transparent,
                    child: Text(step, style: const TextStyle(fontSize: 12.5, height: 1.4)),
                  ),
                ),
              if (sos != null && sos.timeline.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                const Text('Timeline Kejadian Real-Time:', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                for (final t in sos.timeline)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $t', style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary)),
                  ),
              ],
              const SizedBox(height: 14),
              MedifirstTealPillButton(
                label: 'Buka Chat Darurat Pasien/Nakes',
                icon: Icons.chat_rounded,
                onPressed: () => context.push('/sos-chat'),
              ),
              const SizedBox(height: 8),
              MedifirstNeutralButton(
                label: 'Selesai & Kembali ke Beranda',
                onPressed: () => context.go('/beranda'),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Figma `Emergency Call` (144:4850) — Live call screen with timer & PSC 119 quick dial.
class EmergencyCallScreen extends StatefulWidget {
  const EmergencyCallScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<EmergencyCallScreen> createState() => _EmergencyCallScreenState();
}

class _EmergencyCallScreenState extends State<EmergencyCallScreen> {
  Timer? _timer;
  int _seconds = 0;
  bool _muted = false;
  bool _speaker = true;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds += 1);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _formatted {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final responder = widget.state.activeSos?.acknowledgedBy ?? 'Perawat Rina · PSC 119 / Nakes';
    return Scaffold(
      backgroundColor: MedifirstColors.brandCrimsonDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: <Widget>[
              const SizedBox(height: 24),
              Text(
                _formatted,
                style: const TextStyle(color: Color(0xFFFFDCDC), fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 36),
              Container(
                width: 112,
                height: 112,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.14),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
                ),
                child: Image.asset('assets/medifirst_icon.png', fit: BoxFit.contain),
              ),
              const SizedBox(height: 20),
              Text(
                responder,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'Responden Darurat Medifirst · Radius 1 km',
                style: TextStyle(color: Color(0xFFFFDCDC), fontSize: 13),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: <Widget>[
                  _callBtn(
                    icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                    label: _muted ? 'Bisu' : 'Mikrofon',
                    bg: _muted ? Colors.white : Colors.white.withValues(alpha: 0.18),
                    fg: _muted ? MedifirstColors.brandCrimson : Colors.white,
                    onTap: () => setState(() => _muted = !_muted),
                  ),
                  _callBtn(
                    icon: Icons.call_end_rounded,
                    label: 'Tutup',
                    bg: MedifirstColors.emergencyRed,
                    fg: Colors.white,
                    onTap: () => context.pop(),
                  ),
                  _callBtn(
                    icon: _speaker ? Icons.volume_up_rounded : Icons.volume_down_rounded,
                    label: 'Speaker',
                    bg: _speaker ? Colors.white : Colors.white.withValues(alpha: 0.18),
                    fg: _speaker ? MedifirstColors.brandCrimson : Colors.white,
                    onTap: () => setState(() => _speaker = !_speaker),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _callBtn({
    required IconData icon,
    required String label,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: CircleAvatar(radius: 30, backgroundColor: bg, child: Icon(icon, color: fg, size: 26)),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

/// Figma `Emergency Chat` (177:4791) — Real-time cross-device Patient <-> Responder emergency chat.
class EmergencyChatScreen extends StatefulWidget {
  const EmergencyChatScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<EmergencyChatScreen> createState() => _EmergencyChatScreenState();
}

class _EmergencyChatScreenState extends State<EmergencyChatScreen> {
  final TextEditingController _ctrl = TextEditingController();
  List<Map<String, dynamic>> _messages = <Map<String, dynamic>>[];
  Timer? _pollTimer;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadChat();
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) => _loadChat());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _loadChat() async {
    try {
      final msgs = await widget.state.repository.apiService.fetchSosChat();
      if (mounted) setState(() => _messages = msgs);
    } catch (_) {}
  }

  Future<void> _send([String? quick]) async {
    final text = (quick ?? _ctrl.text).trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    if (quick == null) _ctrl.clear();
    try {
      final msgs = await widget.state.repository.apiService.sendSosChatMessage(
        sender: widget.state.profile.fullName,
        role: 'patient',
        message: text,
      );
      if (mounted) setState(() => _messages = msgs);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MedifirstColors.bgCanvas,
      appBar: AppBar(
        backgroundColor: MedifirstColors.brandCrimson,
        foregroundColor: Colors.white,
        title: const Text(
          'Obrolan Darurat SOS (Real-Time)',
          style: TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Row(
              children: <String>[
                'Saya di dekat lobi / pintu masuk',
                'Korban masih sadar tapi lemas',
                'Butuh tandu / oksigen segera',
              ]
                  .map(
                    (q) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        label: Text(q, style: const TextStyle(fontSize: 11)),
                        onPressed: () => _send(q),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Text(
                      'Kirim lokasi detail atau kondisi korban ke penolong sekitar.',
                      style: TextStyle(fontSize: 12.5, color: MedifirstColors.textMuted),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _messages.length,
                    itemBuilder: (_, idx) {
                      final m = _messages[idx];
                      final roleStr = (m['role'] as String?) ?? 'medico';
                      final role = roleStr == 'patient'
                          ? MedifirstChatSenderRole.user
                          : (roleStr == 'responder'
                              ? MedifirstChatSenderRole.responder
                              : MedifirstChatSenderRole.medico);
                      return MedifirstChatBubble(
                        senderName: (m['sender'] as String?) ?? 'Medifirst',
                        message: (m['message'] as String?) ?? '',
                        timeLabel: (m['time'] as String?) ?? '',
                        role: role,
                      );
                    },
                  ),
          ),
          MedifirstChatInputBar(
            controller: _ctrl,
            hintText: 'Tulis pesan darurat ke penolong...',
            loading: _sending,
            onSend: () => _send(),
          ),
        ],
      ),
    );
  }
}
