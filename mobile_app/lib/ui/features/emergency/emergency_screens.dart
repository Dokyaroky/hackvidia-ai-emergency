import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 06 — Pasien SOS Waiting & Responded Screen strictly matching Figma `sos_waiting.png`:
/// - Solid Crimson `#9F0608` top back bar + persistent Figma bottom nav bar
/// - Left-aligned bold black `Mencari bantuan...` + `Kontak darurat telah dihubungi`
/// - Compact light-gray pills: `[🟢 GPS aktif]` + `[12 responden dalam 1 km]`
/// - Giant Centered Crimson `SOS` circle with 2 concentric soft-coral pulse rings
/// - Wide Sky-Teal `#5FABC6` `Menunggu...` pill (or Responder En-Route + Call/Chat buttons once acknowledged)
/// - Centered light-gray `Batalkan` button
class SosPasienScreen extends StatefulWidget {
  const SosPasienScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<SosPasienScreen> createState() => _SosPasienScreenState();
}

class _SosPasienScreenState extends State<SosPasienScreen> {
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      widget.state.pollActiveSosNow();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final sos = widget.state.activeSos;
        final ack = sos?.acknowledged ?? false;
        final ackBy = sos?.acknowledgedBy;
        final respondersCount = sos?.responders.length ?? 0;

        return MedifirstSubScreenScaffold(
          title: 'SOS Darurat',
          activeNavTab: 0,
          body: sos == null
              ? Column(
                  children: <Widget>[
                    const SizedBox(height: 30),
                    const Text(
                      'Belum ada panggilan SOS aktif.',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 20),
                    GiantSosButton(
                      showPulseRings: true,
                      onPressed: () => widget.state.triggerSos(
                        triggerSource: 'Layar SOS Pasien',
                        notes: 'Aktivasi manual SOS radius 1 km.',
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      ack ? 'Bantuan Menuju Lokasi!' : 'Mencari bantuan...',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: MedifirstColors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ack
                          ? '${ackBy ?? "Tenaga Medis"} telah menerima Medical ID & lokasi Anda (#${sos.eventId})'
                          : 'Kontak darurat telah dihubungi · #${sos.eventId}',
                      style: const TextStyle(fontSize: 13.5, color: MedifirstColors.textSecondary),
                    ),
                    const SizedBox(height: 12),

                    // Exact Figma Status Pills (`[🟢 GPS aktif]` + `[responden dalam 1 km]`)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        _statusPill(
                          dotColor: MedifirstColors.safeDotGreen,
                          label: widget.state.gpsAcquired ? 'GPS aktif' : 'GPS lokasi',
                        ),
                        _statusPill(
                          label: '${respondersCount > 0 ? respondersCount : 12} responden dalam 1 km',
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Exact Figma Concentric Pulsing Crimson SOS Circle
                    Center(
                      child: GiantSosButton(
                        showPulseRings: true,
                        showCaption: false,
                        onPressed: () {},
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Exact Figma Sky-Teal `Menunggu...` pill OR Responded `Call` / `Chat` actions
                    if (!ack)
                      MedifirstTealPillButton(
                        label: 'Menunggu...',
                        onPressed: () => widget.state.pollActiveSosNow(),
                      )
                    else ...<Widget>[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: MedifirstColors.brandSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: MedifirstColors.brandPrimary, width: 1.5),
                        ),
                        child: Row(
                          children: <Widget>[
                            const CircleAvatar(
                              radius: 22,
                              backgroundColor: MedifirstColors.brandPrimary,
                              child: Icon(Icons.medical_services_rounded, color: Colors.white, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    ackBy ?? 'dr. Nadia Putri',
                                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                                  ),
                                  const Text(
                                    'Responden Nakes · Estimasi 2–3 menit',
                                    style: TextStyle(fontSize: 12, color: MedifirstColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: MedifirstTealPillButton(
                              label: 'Telepon',
                              icon: Icons.call_rounded,
                              darkTeal: true,
                              onPressed: () => context.push('/sos-call'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: MedifirstCrimsonButton(
                              label: 'Chat',
                              icon: Icons.chat_bubble_rounded,
                              onPressed: () => context.push('/sos-chat'),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),

                    // Exact Figma Compact Gray `Batalkan` Button
                    Center(
                      child: SizedBox(
                        width: 190,
                        child: MedifirstNeutralButton(
                          label: 'Batalkan',
                          onPressed: () async {
                            await widget.state.clearActiveSos();
                            if (context.mounted) context.go('/beranda');
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Divider(color: MedifirstColors.borderDefault),
                    const SizedBox(height: 12),

                    // Nearby Responders & Quick Switch to Responder/Nakes Screen
                    if (sos.responders.isNotEmpty) ...<Widget>[
                      const Text(
                        'Penolong Terdekat (≤ 1 km)',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      for (final r in sos.responders)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: MedifirstCard(
                            backgroundColor: MedifirstColors.neutralCard,
                            borderColor: MedifirstColors.borderDefault,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              children: <Widget>[
                                const CircleAvatar(
                                  radius: 17,
                                  backgroundColor: MedifirstColors.brandPrimary,
                                  child: Icon(Icons.local_hospital_rounded, color: Colors.white, size: 17),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(r.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                                      Text(
                                        '${r.role} · ${r.distanceMeters} m (~${r.etaMinutes.round()} mnt)',
                                        style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Hubungi',
                                  onPressed: () => context.push('/sos-call'),
                                  icon: const Icon(Icons.call_rounded, color: MedifirstColors.brandPrimary, size: 20),
                                ),
                                IconButton(
                                  tooltip: 'Chat',
                                  onPressed: () => context.push('/sos-chat'),
                                  icon: const Icon(Icons.chat_rounded, color: MedifirstColors.brandCrimson, size: 20),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('switch_to_nakes_btn'),
                        onPressed: () => context.push('/sos-nakes'),
                        icon: const Icon(Icons.medical_services_outlined, size: 18),
                        label: const Text('Lihat Tampilan Penolong / Nakes (1 km)'),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _statusPill({Color? dotColor, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: MedifirstColors.neutralInput,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (dotColor != null) ...<Widget>[
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MedifirstColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// Screen 07 — Mode Siaga Nakes / Responder Alert strictly matching Figma `alert_acc.png` (`144:5348`):
/// - Solid Crimson `#9F0608` top back bar + persistent Figma bottom nav bar
/// - Light Google-Maps-style Radar Canvas with translucent Medical Teal 1 km zone circle
/// - Floating Deep Crimson `#9F0608` Emergency Medical ID Card (`Ada seseorang dalam keadaan darurat!`)
///   with real Haversine distance/ETA + Critical Medication Warnings (`OBAT KRITIS: Antikoagulan`)
class SosNakesScreen extends StatelessWidget {
  const SosNakesScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final sos = state.activeSos;
        final p = state.profile;
        final ringing = state.isAlarmRinging;
        final distM = state.incomingSosDistanceM;
        final etaM = state.incomingSosEtaMin;
        final patientName = (sos?.patientSummary?['full_name'] as String?) ?? p.fullName;
        final blood = (sos?.patientSummary?['blood_type'] as String?) ?? p.bloodType;
        final hasAnticoag = (sos?.patientSummary?['anticoagulants'] as bool?) ?? p.anticoagulants;
        final conditionsList = (sos?.patientSummary?['conditions'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            p.activeConditions;
        final liveHr = state.isSmartwatchConnected && state.liveSmartwatchHr != null
            ? '${state.liveSmartwatchHr!.round()} BPM'
            : 'Tidak terhubung';
        final headerSummary = distM != null
            ? '$patientName • ${etaM ?? 2} menit • $distM m'
            : '$patientName • Radius ≤ 1 km';

        return MedifirstSubScreenScaffold(
          title: 'Peringatan Darurat SOS',
          activeNavTab: 0,
          padding: EdgeInsets.zero,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (ringing)
                Container(
                  width: double.infinity,
                  color: MedifirstColors.emergencyRed,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.notifications_active_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'ALARM SOS MASUK — RADIUS ≤ 1 KM',
                          style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: MedifirstColors.brandCrimson,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          minimumSize: Size.zero,
                        ),
                        onPressed: state.stopAlarmSound,
                        child: const Text('Matikan', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),

              // Map + Floating Crimson Emergency Card overlapping bottom edge (exact `alert_acc.png`)
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  EmergencyRadarMap(
                    locationLabel: sos?.locationLabel ?? 'Lokasi Pasien (≤ 1 km)',
                    height: 310,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 220, 18, 0),
                    child: MedifirstMedicalIdCard(
                      showEmergencyHeader: true,
                      patientTitle: headerSummary,
                      heartRateLabel: liveHr,
                      bloodType: blood,
                      allergies: p.drugAllergies.join(', '),
                      conditions: conditionsList.join(', '),
                      medications: hasAnticoag ? const <String>['Antikoagulan (Warfarin/DOAC)'] : p.activeMedications,
                      emergencyContact: p.emergencyContact,
                    ),
                  ),
                ],
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (hasAnticoag)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: MedifirstColors.emergencySoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MedifirstColors.brandCrimson, width: 1.5),
                        ),
                        child: const Text(
                          'OBAT KRITIS: Antikoagulan (Risiko Perdarahan & Trombolisis IGD)',
                          style: TextStyle(
                            color: MedifirstColors.brandCrimson,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: MedifirstNeutralButton(
                            label: 'Tolak',
                            textColor: MedifirstColors.brandCrimson,
                            onPressed: () {
                              state.stopAlarmSound();
                              context.go('/beranda');
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: MedifirstCrimsonButton(
                            key: const Key('nakes_confirm_btn'),
                            label: 'Bantu Sekarang',
                            icon: Icons.directions_run_rounded,
                            onPressed: () async {
                              await state.acknowledgeActiveSos(
                                responderName: 'dr. Nadia Putri (Nakes Terverifikasi)',
                              );
                              if (context.mounted) context.push('/p3k');
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: MedifirstTealPillButton(
                            label: 'Chat Pasien',
                            icon: Icons.chat_rounded,
                            onPressed: () => context.push('/sos-chat'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: MedifirstTealPillButton(
                            label: 'Telepon',
                            icon: Icons.call_rounded,
                            darkTeal: true,
                            onPressed: () => context.push('/sos-call'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Screen 08 — Aksi P3K & Timeline Darurat
class AksiP3kScreen extends StatefulWidget {
  const AksiP3kScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<AksiP3kScreen> createState() => _AksiP3kScreenState();
}

class _AksiP3kScreenState extends State<AksiP3kScreen> {
  final Set<int> _doneSteps = <int>{0};

  static const List<String> _steps = <String>[
    'Pastikan lokasi aman & tenangkan pasien dalam posisi nyaman (miring stabil jika muntah/lemas).',
    'Jangan beri makan, minum, atau obat oral sebelum evaluasi dokter IGD.',
    'Catat waktu persis munculnya gejala pertama (Golden Window 4,5 jam stroke).',
    'Siapkan Medical ID & daftar obat rutin (Antikoagulan/Insulin) untuk tim PSC 119.',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final sos = widget.state.activeSos;
        return MedifirstSubScreenScaffold(
          title: 'Aksi P3K & Timeline Darurat',
          activeNavTab: 0,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Aksi P3K & Timeline Darurat',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: MedifirstColors.brandCrimson),
              ),
              const SizedBox(height: 8),
              const MedifirstGradientDivider(height: 3),
              const SizedBox(height: 14),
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
              const Text('Checklist Pertolongan Pertama', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (int i = 0; i < _steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: MedifirstCard(
                    backgroundColor: MedifirstColors.neutralCard,
                    borderColor: _doneSteps.contains(i) ? MedifirstColors.brandPrimary : MedifirstColors.borderDefault,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: MedifirstColors.brandPrimary,
                      value: _doneSteps.contains(i),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          _doneSteps.add(i);
                        } else {
                          _doneSteps.remove(i);
                        }
                      }),
                      title: Text(_steps[i], style: const TextStyle(fontSize: 12.5, height: 1.38)),
                    ),
                  ),
                ),
              if (sos != null && sos.timeline.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                const Text('Timeline Darurat Real-Time', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                for (final t in sos.timeline)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('• $t', style: const TextStyle(fontSize: 12)),
                  ),
              ],
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: MedifirstTealPillButton(
                      label: 'Chat Pasien',
                      icon: Icons.chat_rounded,
                      onPressed: () => context.push('/sos-chat'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MedifirstCrimsonButton(
                      label: 'Selesai',
                      onPressed: () async {
                        await widget.state.clearActiveSos();
                        if (context.mounted) context.go('/beranda');
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Emergency Voice Call Screen strictly matching Figma `emergency_call.png` (`144:4850`):
/// Full-bleed Crimson->Plum->Teal gradient, centered timer `00:03`, bold white name + horizontal underline
/// + `Responden`, giant circular light-gray avatar, 3 white circular gradient-icon buttons (`Speaker`, `Video`, `Mic`),
/// and centered bottom white circle gradient `End Call` button.
class EmergencyCallScreen extends StatefulWidget {
  const EmergencyCallScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<EmergencyCallScreen> createState() => _EmergencyCallScreenState();
}

class _EmergencyCallScreenState extends State<EmergencyCallScreen> {
  Timer? _timer;
  int _seconds = 3;
  bool _muted = false;
  bool _speaker = true;
  bool _videoOn = false;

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
    final mm = (_seconds ~/ 60).toString().padLeft(2, '0');
    final ss = (_seconds % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final responder = widget.state.activeSos?.acknowledgedBy ?? 'Perawat Rina';
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: MedifirstColors.figmaBackdropGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              children: <Widget>[
                const SizedBox(height: 12),
                Text(
                  _formatted,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 16),
                Text(
                  responder,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Container(height: 2, width: 250, color: Colors.white),
                const SizedBox(height: 8),
                const Text(
                  'Responden',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500),
                ),
                const Spacer(),
                Container(
                  width: 196,
                  height: 196,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD1D5DB),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_rounded, size: 128, color: Colors.white),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    _whiteCircleButton(
                      icon: _speaker ? Icons.volume_up_outlined : Icons.volume_off_outlined,
                      active: _speaker,
                      onTap: () => setState(() => _speaker = !_speaker),
                    ),
                    _whiteCircleButton(
                      icon: _videoOn ? Icons.videocam_rounded : Icons.videocam_outlined,
                      active: _videoOn,
                      onTap: () => setState(() => _videoOn = !_videoOn),
                    ),
                    _whiteCircleButton(
                      icon: _muted ? Icons.mic_off_outlined : Icons.mic_none_rounded,
                      active: !_muted,
                      onTap: () => setState(() => _muted = !_muted),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _whiteCircleButton(
                  icon: Icons.call_end_rounded,
                  size: 68,
                  iconSize: 34,
                  onTap: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/sos-pasien');
                    }
                  },
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _whiteCircleButton({
    required IconData icon,
    required VoidCallback onTap,
    bool active = true,
    double size = 64,
    double iconSize = 30,
  }) {
    return Material(
      color: active ? Colors.white : Colors.white.withValues(alpha: 0.65),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(child: MedifirstGradientIcon(icon, size: iconSize)),
        ),
      ),
    );
  }
}

/// Emergency Real-Time Chat strictly matching Figma `emergency_chat.png` (`177:4791`):
/// Solid Crimson `#9F0608` top bar with white `<` back on left & Phone icon on right (`→ /sos-call`),
/// pure white chat canvas with Teal user bubbles & Crimson responder bubbles, soft gray composer bar,
/// and persistent Figma gradient bottom nav bar.
class EmergencyChatScreen extends StatefulWidget {
  const EmergencyChatScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<EmergencyChatScreen> createState() => _EmergencyChatScreenState();
}

class _EmergencyChatScreenState extends State<EmergencyChatScreen> {
  final TextEditingController _ctrl = TextEditingController();
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    widget.state.refreshSosChat();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      widget.state.refreshSosChat();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final msgs = widget.state.sosChatMessages;
        return MedifirstSubScreenScaffold(
          title: 'Chat Darurat SOS',
          scrollable: false,
          padding: EdgeInsets.zero,
          activeNavTab: 0,
          actions: <Widget>[
            IconButton(
              tooltip: 'Telepon Responden',
              icon: const Icon(Icons.call_rounded, color: Colors.white, size: 24),
              onPressed: () => context.push('/sos-call'),
            ),
          ],
          body: Column(
            children: <Widget>[
              Expanded(
                child: msgs.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Kirim pesan singkat ke responden terdekat (contoh: lokasi ruangan, gejala utama).',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: MedifirstColors.textMuted),
                          ),
                        ),
                      )
                    : ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        itemCount: msgs.length,
                        itemBuilder: (_, idx) {
                          final m = msgs[msgs.length - 1 - idx];
                          final isUser = (m['role'] as String?) == 'patient';
                          return MedifirstChatBubble(
                            senderName: (m['sender'] as String?) ?? (isUser ? widget.state.profile.fullName : 'Responden'),
                            message: (m['message'] as String?) ?? '',
                            timeLabel: (m['time'] as String?) ?? 'Baru saja',
                            role: isUser ? MedifirstChatSenderRole.user : MedifirstChatSenderRole.responder,
                          );
                        },
                      ),
              ),
              MedifirstChatInputBar(
                controller: _ctrl,
                hintText: 'Tulis pesan darurat...',
                onSend: () {
                  final text = _ctrl.text.trim();
                  if (text.isEmpty) return;
                  _ctrl.clear();
                  widget.state.sendSosChatMessage(text, role: 'patient');
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
