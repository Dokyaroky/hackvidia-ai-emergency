import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/sos_alarm_controller.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 04 — Beranda strictly matching Figma `CONCEPTING` `Home` (`131:3813` / `home.png`):
/// Above-the-fold layout:
///   1. Clean white top bar: Maroon username on left + circular gray avatar on right + hairline divider
///   2. Medical Teal `#246F8A` Smartwatch Card (STRICTLY honest `Tidak Terhubung` / `-- BPM` when unpaired!)
///   3. Giant Centered Solid Crimson `#9F0608` SOS Circle + "Tahan selama 3 detik untuk mengaktifkan SOS"
///   4. Soft Gray `#F0F0F0` Health News Card (`Kenali Tanda Serangan Jantung Sebelum Terlambat!`)
/// Cleanly below the fold (preserving 100% of live app capabilities):
///   - AI #2 Live Triage Status Pill -> `/hasil-ai`
///   - Mode Siaga 1 km Radar & Alarm control card
///   - Quick-launch horizontal test chips (BE-FAST, Dehidrasi, ABCDE, CAUTION, SEPSIS)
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final holistic = widget.state.holisticResult;
        final isCritical = holistic?.suggestSos ?? false;
        final triageLabel = holistic != null
            ? holistic.triageLevel.replaceAll('_', ' ')
            : (widget.state.holisticLoading ? 'MEMUAT AI #2...' : 'TERPANTAU');

        return Scaffold(
          backgroundColor: MedifirstColors.bgCanvas,
          body: SafeArea(
            child: Column(
              children: <Widget>[
                // 1. Exact Figma Minimalist Top Bar (`NurseJoy88` + Gray Avatar Circle + Hairline)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          widget.state.profile.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: MedifirstColors.brandCrimsonDark,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => context.go('/profil'),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: Color(0xFFD1D5DB),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.person_rounded, color: Colors.white, size: 26),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1, color: MedifirstColors.borderDefault),

                Expanded(
                  child: RefreshIndicator(
                    onRefresh: widget.state.refreshHomeHolistic,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // 2. Exact Figma Medical Teal Smartwatch Card (Zero Fake Data!)
                          MedifirstSmartwatchCard(
                            key: const Key('smartwatch_summary_card'),
                            status: widget.state.smartwatchStatus,
                            deviceName: widget.state.smartwatchDeviceName,
                            heartRateBpm: widget.state.liveSmartwatchHr?.round(),
                            spo2Pct: widget.state.liveSmartwatchSpo2?.round(),
                            batteryPct: widget.state.liveSmartwatchBattery,
                            lastSyncLabel: widget.state.liveSmartwatchLastSync,
                            aiStatusLabel: widget.state.isSmartwatchConnected
                                ? ((widget.state.liveWearableAiResult?['status'] as String?) ?? 'Normal')
                                : null,
                            errorMessage: widget.state.smartwatchError,
                            onTap: () => context.push('/smartwatch'),
                          ),
                          const SizedBox(height: 26),

                          // 3. Exact Figma Giant Solid Crimson SOS Button
                          GiantSosButton(
                            isLoading: widget.state.sosLoading,
                            onPressed: () async {
                              await widget.state.triggerSos(
                                triggerSource: 'Tombol SOS Beranda (Manual)',
                                notes: 'Pengguna menekan tombol darurat SOS di Beranda.',
                              );
                              if (context.mounted) context.push('/sos-pasien');
                            },
                          ),
                          const SizedBox(height: 24),

                          // 4. Exact Figma Soft-Gray Health News Card (`home.png`)
                          _buildFigmaNewsCard(context),
                          const SizedBox(height: 18),

                          // 5. Below-the-fold: Live AI #2 Status Pill (clickable -> Dual-AI Result)
                          InkWell(
                            key: const Key('home_ai2_pill'),
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => context.push('/hasil-ai'),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              decoration: BoxDecoration(
                                color: isCritical ? MedifirstColors.emergencySoft : MedifirstColors.brandSoft,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isCritical ? MedifirstColors.brandCrimson : MedifirstColors.brandSoftBorder,
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    isCritical ? Icons.warning_amber_rounded : Icons.psychology_alt_rounded,
                                    color: isCritical ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'AI #2: $triageLabel',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: isCritical ? MedifirstColors.brandCrimson : MedifirstColors.brandHover,
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded, size: 18, color: MedifirstColors.textMuted),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // 6. Below-the-fold: Mode Siaga 1 km Radar & Auto-Alarm Card
                          _buildSiaga1KmCard(context),
                          const SizedBox(height: 14),

                          // 7. Quick Access Chips to All 5 AI Screening Tests
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: <Widget>[
                                _quickChip(context, 'BE-FAST', Icons.bolt_rounded, '/befast', true),
                                _quickChip(context, 'Dehidrasi', Icons.water_drop_outlined, '/dehidrasi', false),
                                _quickChip(context, 'ABCDE', Icons.camera_alt_outlined, '/melanoma', false),
                                _quickChip(context, 'CAUTION', Icons.fact_check_outlined, '/caution-quiz', false),
                                _quickChip(context, 'SEPSIS', Icons.monitor_heart_outlined, '/sepsis', false),
                              ],
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildFigmaNewsCard(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        widget.state.selectTopic('cpr');
        context.push('/topik');
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: MedifirstColors.neutralCard,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Left square rounded visual thumbnail matching `home.png`
            Container(
              width: 112,
              height: 118,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[Color(0xFFE5E7EB), Color(0xFFD1D5DB)],
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: MedifirstColors.brandCrimson.withValues(alpha: 0.22),
                    ),
                  ),
                  const Icon(Icons.favorite_rounded, color: MedifirstColors.brandCrimson, size: 42),
                ],
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: SizedBox(
                height: 118,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Kenali Tanda Serangan Jantung Sebelum Terlambat!',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: MedifirstColors.textPrimary,
                        height: 1.28,
                      ),
                    ),
                    Text(
                      'Kemenkes RI • 2 jam lalu',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: MedifirstColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickChip(BuildContext context, String label, IconData icon, String route, bool crimson) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        avatar: Icon(icon, size: 15, color: crimson ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary),
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: crimson ? MedifirstColors.brandCrimson : MedifirstColors.brandHover,
          ),
        ),
        backgroundColor: crimson ? MedifirstColors.emergencySoft : MedifirstColors.brandSoft,
        side: BorderSide(color: crimson ? MedifirstColors.emergencyBorder : MedifirstColors.brandSoftBorder),
        onPressed: () => context.push(route),
      ),
    );
  }

  Widget _buildSiaga1KmCard(BuildContext context) {
    final armed = widget.state.isResponderStandbyArmed;
    final ringing = widget.state.isAlarmRinging;
    final gpsOk = widget.state.gpsAcquired;
    final nativeApk = widget.state.isNativeAndroidHost;
    final mode = widget.state.soundMode;

    return MedifirstCard(
      backgroundColor: ringing
          ? MedifirstColors.emergencySoft
          : (armed ? MedifirstColors.neutralCard : MedifirstColors.bgSurface),
      borderColor: ringing ? MedifirstColors.brandCrimson : MedifirstColors.borderDefault,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                ringing ? Icons.notifications_active_rounded : Icons.radar_rounded,
                color: ringing ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      ringing
                          ? 'ALARM SOS 1 KM BERBUNYI!'
                          : (armed ? 'Mode Siaga Radius 1 km: AKTIF' : 'Mode Siaga Radius 1 km'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: ringing ? MedifirstColors.brandCrimson : MedifirstColors.textPrimary,
                      ),
                    ),
                    Text(
                      nativeApk
                          ? 'Background Android aktif: berbunyi meski app ditutup.'
                          : (gpsOk
                              ? 'GPS aktif · Memantau darurat ≤ 1 km via internet.'
                              : 'GPS browser belum terdeteksi — aktifkan GPS / gunakan APK Android.'),
                      style: const TextStyle(fontSize: 11, color: MedifirstColors.textMuted),
                    ),
                  ],
                ),
              ),
              Switch(
                key: const Key('siaga_nakes_switch'),
                value: armed,
                activeThumbColor: MedifirstColors.brandCrimson,
                onChanged: widget.state.setResponderStandby,
              ),
            ],
          ),
          if (!gpsOk && armed && !nativeApk) ...<Widget>[
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Demo Radius Lokal (khusus browser tanpa GPS)',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: MedifirstColors.textSecondary),
                  ),
                ),
                Switch(
                  value: widget.state.localDemoRadiusBypass,
                  activeThumbColor: MedifirstColors.brandPrimary,
                  onChanged: widget.state.setLocalDemoRadiusBypass,
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                ),
                onPressed: ringing ? widget.state.stopAlarmSound : widget.state.testAlarmPreview,
                icon: Icon(
                  ringing ? Icons.stop_circle_outlined : Icons.volume_up_rounded,
                  size: 15,
                  color: ringing ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
                ),
                label: Text(ringing ? 'Matikan Alarm' : 'Uji Suara', style: const TextStyle(fontSize: 11.5)),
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
