import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/sos_alarm_controller.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';

/// Beranda Screen strictly aligned to Figma CONCEPTING `Home` (131:3813):
/// - User header + Medifirst mascot badge + avatar
/// - Real BLE Smartwatch Card (STRICT `Tidak Terhubung` when unpaired; Teal hero card when connected!)
/// - Live AI #2 Status Pill
/// - Giant Crimson SOS Hero Button (1-tap + 3s hold ring)
/// - Mode Siaga Nakes 1 km Card (real GPS + Android background auto-ring indicator)
/// - Quick-Launch AI Screening Tiles (BE-FAST, Melanoma ABCDE, CAUTION, Dehidrasi, SEPSIS)
/// - Berita Kesehatan (NewsCard)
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
      triggerSource: 'Tombol SOS Beranda',
      notes: 'Pengguna mengaktifkan SOS darurat radius 1 km dari Beranda Medifirst.',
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
        final swStatus = widget.state.smartwatchStatus;
        final liveHr = widget.state.liveSmartwatchHr?.round();
        final liveSpo2 = widget.state.liveSmartwatchSpo2?.round();
        final liveAiStatus = widget.state.liveWearableAiResult?['status'] as String?;

        return Scaffold(
          backgroundColor: MedifirstColors.bgCanvas,
          appBar: AppBar(
            backgroundColor: Colors.white,
            leadingWidth: 52,
            leading: Padding(
              padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: MedifirstColors.brandSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: MedifirstColors.brandSoftBorder),
                ),
                child: Image.asset('assets/medifirst_icon.png', fit: BoxFit.contain),
              ),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  p.fullName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: MedifirstColors.brandCrimsonDark,
                  ),
                ),
                Text(
                  'Gol. ${p.bloodType} · ${widget.state.isMember ? "Medifirst Plus" : "Standar"}',
                  style: const TextStyle(fontSize: 11, color: MedifirstColors.textMuted),
                ),
              ],
            ),
            actions: <Widget>[
              IconButton(
                tooltip: 'Refresh AI #2',
                onPressed: widget.state.refreshHomeHolistic,
                icon: const Icon(Icons.refresh_rounded, color: MedifirstColors.brandPrimary),
              ),
              IconButton(
                tooltip: 'Mode Siaga Nakes',
                onPressed: () => context.push('/sos-nakes'),
                icon: const Icon(Icons.medical_services_outlined, color: MedifirstColors.brandCrimson),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: widget.state.refreshHomeHolistic,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // 1. Real BLE Smartwatch Card (Figma `smartwatch` — strictly `Tidak Terhubung` until paired!)
                  MedifirstSmartwatchCard(
                    key: const Key('smartwatch_summary_card'),
                    status: swStatus,
                    deviceName: widget.state.smartwatchDeviceName,
                    heartRateBpm: liveHr,
                    spo2Pct: liveSpo2,
                    batteryPct: widget.state.liveSmartwatchBattery,
                    lastSyncLabel: widget.state.liveSmartwatchLastSync,
                    aiStatusLabel: liveAiStatus == 'CRITICAL_SOS'
                        ? 'ANOMALI!'
                        : (liveAiStatus == 'WARNING' ? 'Pantau' : 'Normal'),
                    errorMessage: widget.state.smartwatchError,
                    onTapCard: () => context.push('/smartwatch'),
                    onConnectPressed: widget.state.connectSmartwatchBle,
                  ),
                  const SizedBox(height: 12),

                  // 2. Live AI #2 Status Pill
                  MedifirstCard(
                    backgroundColor: (hol?.suggestSos ?? false)
                        ? MedifirstColors.emergencySoft
                        : MedifirstColors.brandSoft,
                    borderColor: (hol?.suggestSos ?? false)
                        ? MedifirstColors.brandCrimson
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
                              ? MedifirstColors.brandCrimson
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
                                      ? 'AI #2: ${hol.readableTriage} · ${p.activeConditions.isEmpty ? "Profil Aktif" : p.activeConditions.take(2).join(", ")}'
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

                  // 3. Giant Crimson SOS Hero Button (Figma `sosButton`)
                  GiantSosButton(
                    onPressed: _activateSos,
                    isLoading: widget.state.sosLoading,
                  ),
                  const SizedBox(height: 16),

                  // 4. Real-Time Cross-Device 1 km Standby Card
                  _buildResponderStandbyCard(context),
                  const SizedBox(height: 14),

                  // 5. Quick Launch Clinical AI Screenings
                  const Text(
                    'Tes Kesehatan Cepat (AI)',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  MedifirstCard(
                    backgroundColor: MedifirstColors.brandSoft,
                    borderColor: MedifirstColors.brandSoftBorder,
                    onTap: () => context.push('/befast'),
                    child: const Row(
                      children: <Widget>[
                        Icon(Icons.face_retouching_natural_rounded, color: MedifirstColors.brandPrimary, size: 26),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Tes Cepat B.E.F.A.S.T. Stroke AI',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: MedifirstColors.brandHover,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Kamera MediaPipe + Suara DSP (B → E → F → A → S → T)',
                                style: TextStyle(fontSize: 11, color: MedifirstColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios_rounded, size: 14, color: MedifirstColors.brandPrimary),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _quickTestChip(
                          key: const Key('beranda_melanoma_card'),
                          icon: Icons.camera_alt_rounded,
                          title: 'Melanoma ABCDE',
                          subtitle: 'Kamera kulit CV',
                          color: MedifirstColors.warningAmber,
                          bg: MedifirstColors.warningSoft,
                          onTap: () => context.push('/melanoma'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _quickTestChip(
                          key: const Key('beranda_caution_card'),
                          icon: Icons.quiz_rounded,
                          title: 'Kuis C.A.U.T.I.O.N.',
                          subtitle: '7 tanda kanker',
                          color: MedifirstColors.brandCrimson,
                          bg: MedifirstColors.emergencySoft,
                          onTap: () => context.push('/caution-quiz'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _quickTestChip(
                          key: const Key('beranda_dehydration_card'),
                          icon: Icons.water_drop_rounded,
                          title: 'Cek Dehidrasi',
                          subtitle: 'Urin & Oralit WHO',
                          color: MedifirstColors.brandPrimary,
                          bg: MedifirstColors.brandSoft,
                          onTap: () => context.push('/dehidrasi'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _quickTestChip(
                          key: const Key('beranda_sepsis_card'),
                          icon: Icons.monitor_heart_rounded,
                          title: 'Metode SEPSIS',
                          subtitle: 'Skor qSOFA (0–3)',
                          color: MedifirstColors.brandCrimson,
                          bg: MedifirstColors.emergencySoft,
                          onTap: () => context.push('/sepsis'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 6. Berita Kesehatan (Figma NewsCard)
                  const Text(
                    'Berita Kesehatan & Kesiapsiagaan',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  MedifirstCard(
                    backgroundColor: MedifirstColors.neutralCard,
                    borderColor: Colors.transparent,
                    onTap: () {
                      widget.state.selectTopic('stroke');
                      context.push('/topik');
                    },
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SeverityBadge(
                          label: 'KEMENKES RI · GOLDEN WINDOW',
                          backgroundColor: MedifirstColors.brandCrimson,
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Kenali Tanda Serangan Jantung & Stroke Sebelum Terlambat!',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Masa emas 4–6 menit henti jantung & 4,5 jam stroke akut menentukan keselamatan korban. Baca panduan P3K singkat →',
                          style: TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted, height: 1.4),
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

  Widget _quickTestChip({
    required Key key,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return MedifirstCard(
      key: key,
      backgroundColor: bg,
      borderColor: color.withValues(alpha: 0.32),
      padding: const EdgeInsets.all(11),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 5),
          Text(title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 1),
          Text(subtitle, style: const TextStyle(fontSize: 10.5, color: MedifirstColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildResponderStandbyCard(BuildContext context) {
    final armed = widget.state.isResponderStandbyArmed;
    final ringing = widget.state.isAlarmRinging;
    final gpsOk = widget.state.gpsAcquired;
    final demoBypass = widget.state.localDemoRadiusBypass;
    final isAndroidApk = widget.state.bleController.isNativeAndroidHost;
    final mode = widget.state.soundMode;

    return MedifirstCard(
      key: const Key('nakes_standby_card'),
      backgroundColor: ringing
          ? MedifirstColors.emergencySoft
          : (armed ? MedifirstColors.safeSoft : MedifirstColors.neutralCard),
      borderColor: ringing
          ? MedifirstColors.brandCrimson
          : (armed ? MedifirstColors.safeGreen : MedifirstColors.borderDefault),
      borderWidth: (ringing || armed) ? 1.5 : 1.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                ringing
                    ? Icons.notifications_active_rounded
                    : (armed ? Icons.radar_rounded : Icons.notifications_off_outlined),
                color: ringing
                    ? MedifirstColors.brandCrimson
                    : (armed ? MedifirstColors.safeGreen : MedifirstColors.textMuted),
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ringing
                      ? 'ALARM SOS 1 KM BERBUNYI!'
                      : (armed ? 'Siaga Penolong Radius 1 km: AKTIF' : 'Mode Siaga Penolong (Radius 1 km)'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: ringing
                        ? MedifirstColors.brandCrimson
                        : (armed ? MedifirstColors.safeGreen : MedifirstColors.textPrimary),
                  ),
                ),
              ),
              Switch(
                key: const Key('nakes_standby_switch'),
                value: armed,
                activeThumbColor: MedifirstColors.safeGreen,
                onChanged: (val) => widget.state.setResponderStandby(val),
              ),
            ],
          ),
          Text(
            isAndroidApk
                ? 'APK Android Aktif: Layanan latar belakang tetap memantau SOS radius 1 km & berbunyi otomatis meski aplikasi ditutup.'
                : (gpsOk
                    ? 'GPS Aktif: Perangkat ini otomatis berbunyi jika ada SOS dari perangkat lain dalam radius 1 km.'
                    : 'GPS belum terdeteksi di browser ini — izinkan lokasi untuk filter radius 1 km, atau aktifkan Demo Radius Lokal di bawah.'),
            style: const TextStyle(fontSize: 11, color: MedifirstColors.textSecondary, height: 1.35),
          ),
          if (!gpsOk && !isAndroidApk) ...<Widget>[
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Demo Radius Lokal (khusus laptop tanpa GPS)',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: MedifirstColors.brandPrimary),
                  ),
                ),
                Switch(
                  value: demoBypass,
                  activeThumbColor: MedifirstColors.brandPrimary,
                  onChanged: widget.state.setLocalDemoRadiusBypass,
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              OutlinedButton.icon(
                key: const Key('test_alarm_btn'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  minimumSize: Size.zero,
                ),
                onPressed: ringing ? widget.state.stopAlarmSound : widget.state.testAlarmPreview,
                icon: Icon(
                  ringing ? Icons.stop_circle_outlined : Icons.volume_up_rounded,
                  size: 15,
                  color: ringing ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
                ),
                label: Text(ringing ? 'Matikan Alarm' : 'Uji Suara Alarm', style: const TextStyle(fontSize: 11.5)),
              ),
              ChoiceChip(
                label: const Text('Audio MP3', style: TextStyle(fontSize: 10.5)),
                selected: mode == SosSoundMode.youtubeShort,
                onSelected: (_) => widget.state.setSoundMode(SosSoundMode.youtubeShort),
              ),
              ChoiceChip(
                label: const Text('Sirene', style: TextStyle(fontSize: 10.5)),
                selected: mode == SosSoundMode.localSiren,
                onSelected: (_) => widget.state.setSoundMode(SosSoundMode.localSiren),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
