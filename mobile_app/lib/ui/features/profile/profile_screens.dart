import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/app_entities.dart';
import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 15 — Profil Pengguna strictly matching Figma `profil.png` (`185:5693`):
/// - Pure `#FFFFFF` canvas (NO AppBar)
/// - Large centered circular user avatar (`128×128`)
/// - Centered large Gradient Username (`#9F0608 → #246F8A`) + Gradient Divider Line
/// - Ultra-clean full-width chevron menu rows (`Lihat Profil`, `Riwayat Obrolan`, `Riwayat Peringatan SOS`,
///   `Riwayat Edukasi`, `Riwayat Tes`, `Status Keanggotaan`, `Model AI & Perangkat`)
/// - Full-width solid Crimson `#9F0608` `Keluar` button
class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = state.profile;
        return Scaffold(
          backgroundColor: MedifirstColors.bgCanvas,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  // Large Centered Circular Profile Avatar (`profil.png`)
                  Container(
                    width: 128,
                    height: 128,
                    decoration: BoxDecoration(
                      color: MedifirstColors.brandSoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: MedifirstColors.brandSoftBorder, width: 3),
                    ),
                    child: const Icon(Icons.person_rounded, size: 78, color: MedifirstColors.brandPrimary),
                  ),
                  const SizedBox(height: 16),

                  // Exact Figma Centered Gradient Username + Gradient Underline
                  MedifirstGradientText(
                    p.fullName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const MedifirstGradientDivider(height: 3.0),
                  const SizedBox(height: 14),

                  // Exact Figma Clean Chevron Menu List
                  _chevronRow('Lihat Profil', onTap: () => _openProfilDetailPage(context)),
                  _chevronRow('Riwayat Obrolan', onTap: () => _openChatHistorySheet(context)),
                  _chevronRow('Riwayat Peringatan SOS', onTap: () => _openSosHistorySheet(context)),
                  _chevronRow('Riwayat Edukasi', onTap: () => _openEduHistorySheet(context)),
                  _chevronRow('Riwayat Tes', onTap: () => _openTestHistorySheet(context)),
                  _chevronRow('Status Keanggotaan', onTap: () => context.push('/membership')),
                  _chevronRow('Model AI & Perangkat', onTap: () => _openModelRegistrySheet(context)),
                  const SizedBox(height: 22),

                  // Exact Figma Full-Width Solid Crimson `Keluar` Button
                  MedifirstCrimsonButton(
                    label: 'Keluar',
                    onPressed: () => context.go('/login'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _chevronRow(String title, {required VoidCallback onTap}) {
    return Column(
      children: <Widget>[
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 2),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: MedifirstColors.textPrimary,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 24, color: MedifirstColors.textMuted),
              ],
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1, color: Color(0xFFF0F0F0)),
      ],
    );
  }

  /// Opens full Figma `Profil - profil` (`134:3222` / `profil_detail.png`) sub-page
  void _openProfilDetailPage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ProfilDetailSubPage(state: state),
      ),
    );
  }

  void _openChatHistorySheet(BuildContext context) {
    final msgs = state.medicoMessages;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const MedifirstGradientText('Riwayat Obrolan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const MedifirstGradientDivider(height: 2.5),
            const SizedBox(height: 12),
            for (final m in msgs.reversed.take(5))
              MedifirstHistoryCard(
                title: m.isUser ? 'Pertanyaan Anda' : 'Medico AI',
                timestampLabel: m.timeLabel,
                subtitle: m.text,
                badgeColor: m.isUser ? MedifirstColors.brandPrimary : MedifirstColors.brandCrimson,
                icon: m.isUser ? Icons.person_outline_rounded : Icons.smart_toy_outlined,
              ),
          ],
        ),
      ),
    );
  }

  void _openSosHistorySheet(BuildContext context) {
    final list = state.sosHistory;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const MedifirstGradientText('Riwayat Peringatan SOS', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const MedifirstGradientDivider(height: 2.5),
            const SizedBox(height: 12),
            if (list.isEmpty)
              const Text('Belum ada riwayat peringatan SOS.', style: TextStyle(fontSize: 13, color: MedifirstColors.textMuted))
            else
              for (final s in list.take(6))
                MedifirstHistoryCard(
                  title: s.summary,
                  timestampLabel: s.timestamp,
                  subtitle: s.location,
                  badgeLabel: s.statusLabel,
                  badgeColor: MedifirstColors.brandCrimson,
                  icon: Icons.sos_rounded,
                ),
          ],
        ),
      ),
    );
  }

  void _openEduHistorySheet(BuildContext context) {
    final list = state.eduHistory;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const MedifirstGradientText('Riwayat Edukasi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const MedifirstGradientDivider(height: 2.5),
            const SizedBox(height: 12),
            if (list.isEmpty)
              const Text('Belum ada kuis edukasi yang diselesaikan.', style: TextStyle(fontSize: 13, color: MedifirstColors.textMuted))
            else
              for (final e in list.take(6))
                MedifirstHistoryCard(
                  title: e.topicTitle,
                  timestampLabel: e.timestamp,
                  subtitle: e.statusLabel,
                  badgeLabel: '${e.accuracyPct}%',
                  badgeColor: MedifirstColors.brandPrimary,
                  icon: Icons.school_outlined,
                ),
          ],
        ),
      ),
    );
  }

  void _openTestHistorySheet(BuildContext context) {
    final list = state.testHistory;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const MedifirstGradientText('Riwayat Tes Kesehatan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const MedifirstGradientDivider(height: 2.5),
            const SizedBox(height: 12),
            if (list.isEmpty)
              const Text('Belum ada riwayat tes kesehatan AI.', style: TextStyle(fontSize: 13, color: MedifirstColors.textMuted))
            else
              for (final t in list.take(6))
                MedifirstHistoryCard(
                  title: t.testName,
                  timestampLabel: t.timestamp,
                  subtitle: t.verdict,
                  badgeLabel: t.isHighRisk ? 'TINGGI' : 'PANTAU',
                  badgeColor: t.isHighRisk ? MedifirstColors.brandCrimson : MedifirstColors.safeGreen,
                  icon: Icons.monitor_heart_outlined,
                ),
          ],
        ),
      ),
    );
  }

  void _openModelRegistrySheet(BuildContext context) {
    state.fetchModels();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => ListenableBuilder(
        listenable: state,
        builder: (_, __) {
          final models = state.trainedModels;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const MedifirstGradientText('Model AI & Perangkat', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const MedifirstGradientDivider(height: 2.5),
                const SizedBox(height: 12),
                for (final m in models)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text('${m.key} (${m.fileSizeKb.toStringAsFixed(0)} KB)', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        SeverityBadge(
                          label: m.loaded ? 'SIAP' : 'FALLBACK',
                          backgroundColor: m.loaded ? MedifirstColors.safeGreen : MedifirstColors.warningAmber,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                MedifirstTealPillButton(
                  label: 'Muat Ulang Model AI',
                  darkTeal: true,
                  onPressed: () => state.fetchModels(reload: true),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Exact Figma `Profil - profil` (`134:3222` / `profil_detail.png`) Full Sub-Screen:
/// Crimson back bar, centered Gradient `Profil` + gradient divider, Email/Password gray pill boxes,
/// `Riwayat Medis` with black underline, Tinggi badan, Berat Badan, Golongan darah, Riwayat alergi,
/// Penyakit bawaan, Kontak Darurat, plus Obat Kritis AI #2 & Edit button.
class _ProfilDetailSubPage extends StatelessWidget {
  const _ProfilDetailSubPage({required this.state});

  final MedifirstAppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = state.profile;
        return MedifirstSubScreenScaffold(
          title: 'Profil',
          activeNavTab: 3,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Center(
                child: MedifirstGradientText(
                  'Profil',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 8),
              const MedifirstGradientDivider(height: 3),
              const SizedBox(height: 18),

              _fieldBox('Email', p.email),
              _fieldBox('Password', '••••••••'),
              const SizedBox(height: 10),

              const Text(
                'Riwayat Medis',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: MedifirstColors.textPrimary),
              ),
              const SizedBox(height: 6),
              Container(height: 1.5, color: MedifirstColors.textPrimary),
              const SizedBox(height: 14),

              _fieldBox('Tinggi badan', '${p.heightCm.round()} cm'),
              _fieldBox('Berat Badan', '${p.weightKg.round()} kg (BMI ${p.bmi.toStringAsFixed(1)})'),
              _fieldBox('Golongan darah', p.bloodType),
              _fieldBox('Riwayat alergi', p.drugAllergies.isEmpty ? 'Tidak ada' : p.drugAllergies.join(', ')),
              _fieldBox('Penyakit bawaan', p.activeConditions.isEmpty ? 'Tidak ada' : p.activeConditions.join(', ')),
              _fieldBox('Kontak Darurat', p.emergencyContact.isEmpty ? '-' : p.emergencyContact),
              if (p.activeMedications.isNotEmpty)
                _fieldBox('Obat Kritis (AI #2)', p.activeMedications.join(', ')),
              const SizedBox(height: 12),

              MedifirstTealPillButton(
                label: 'Ubah Profil Medis',
                darkTeal: true,
                onPressed: () => context.push('/register'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _fieldBox(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: MedifirstColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: MedifirstColors.neutralPill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              value,
              style: const TextStyle(fontSize: 13.5, color: MedifirstColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Screen 16 — Status Keanggotaan strictly matching Figma `keanggotaan.png` (`141:4388`) & Checkout (`152:1885`):
/// - Solid Crimson `#9F0608` back bar + persistent Figma bottom nav bar
/// - Top White Card with crisp Crimson `#9F0608` 2px border (`Standar`)
/// - Two Signature Solid Sky-Teal `#5FABC6` Cards (`Medifirst Plus (tahunan) Rp 249.000` & `Medifirst Plus (bulanan) Rp 29.999`)
/// - Payment Bottom Sheet with Crimson `#9F0608` 3px top rounded border (`Metode Pembayaran`: `QRIS` | `Transfer Bank`)
class MembershipScreen extends StatefulWidget {
  const MembershipScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<MembershipScreen> createState() => _MembershipScreenState();
}

class _MembershipScreenState extends State<MembershipScreen> {
  void _openPaymentSheet(BuildContext context, {required String planTitle, required String priceLabel}) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: MedifirstColors.brandCrimson, width: 3),
            left: BorderSide(color: MedifirstColors.brandCrimson, width: 3),
            right: BorderSide(color: MedifirstColors.brandCrimson, width: 3),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Metode Pembayaran',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: MedifirstColors.textPrimary),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: MedifirstColors.borderDefault),
            _payRow(ctx, 'QRIS', planTitle, priceLabel),
            const Divider(height: 1, color: MedifirstColors.borderDefault),
            _payRow(ctx, 'Transfer Bank', planTitle, priceLabel),
            const Divider(height: 1, color: MedifirstColors.borderDefault),
          ],
        ),
      ),
    );
  }

  Widget _payRow(BuildContext sheetCtx, String method, String planTitle, String priceLabel) {
    return InkWell(
      onTap: () {
        Navigator.of(sheetCtx).pop();
        _confirmActivation(context, method: method, planTitle: planTitle, priceLabel: priceLabel);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                method,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: MedifirstColors.textPrimary),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: MedifirstColors.textMuted),
          ],
        ),
      ),
    );
  }

  void _confirmActivation(
    BuildContext context, {
    required String method,
    required String planTitle,
    required String priceLabel,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: <Widget>[
            Icon(Icons.fingerprint_rounded, color: MedifirstColors.brandPrimary, size: 28),
            SizedBox(width: 8),
            Expanded(child: Text('Konfirmasi Pembayaran', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          ],
        ),
        content: Text('$planTitle\nTotal: $priceLabel via $method\n\nAktifkan Medifirst Plus sekarang?'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: MedifirstColors.brandPrimary),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await widget.state.setMembershipPlan(MembershipPlan.member);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$planTitle aktif ($method)!')),
                );
              }
            },
            child: const Text('Konfirmasi'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final isPlus = widget.state.isMember;
        return MedifirstSubScreenScaffold(
          title: 'Status Keanggotaan',
          activeNavTab: 3,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // 1. Exact Figma `Standar` White Card with Crimson `#9F0608` 2px Border
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => widget.state.setMembershipPlan(MembershipPlan.basic),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: !isPlus ? MedifirstColors.brandCrimson : MedifirstColors.borderStrong,
                      width: !isPlus ? 2.2 : 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Expanded(
                            child: Text('Standar', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                          ),
                          if (!isPlus)
                            const SeverityBadge(label: 'AKTIF', backgroundColor: MedifirstColors.brandCrimson),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Pilihan standar dengan fitur-fitur dasar saja.',
                        style: TextStyle(fontSize: 13, color: MedifirstColors.textPrimary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 2. Exact Figma Sky-Teal `Medifirst Plus (tahunan)` Card (`Rp 249.000`)
              _plusTierCard(
                title: 'Medifirst Plus (tahunan)',
                price: 'Rp 249.000',
                active: isPlus,
                onTap: () => _openPaymentSheet(
                  context,
                  planTitle: 'Medifirst Plus (Tahunan)',
                  priceLabel: 'Rp 249.000',
                ),
              ),
              const SizedBox(height: 18),

              // 3. Exact Figma Sky-Teal `Medifirst Plus (bulanan)` Card (`Rp 29.999`)
              _plusTierCard(
                title: 'Medifirst Plus (bulanan)',
                price: 'Rp 29.999',
                active: false,
                onTap: () => _openPaymentSheet(
                  context,
                  planTitle: 'Medifirst Plus (Bulanan)',
                  priceLabel: 'Rp 29.999',
                ),
              ),
              const SizedBox(height: 16),

              const MedifirstCard(
                backgroundColor: MedifirstColors.safeSoft,
                borderColor: MedifirstColors.safeGreen,
                child: Text(
                  'Seluruh fitur penyelamatan nyawa (SOS radius 1 km, Smartwatch BLE AI, semua Tes Kesehatan AI, & Mode Darurat Medico) GRATIS 100% selamanya.',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: MedifirstColors.safeGreen, height: 1.4),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _plusTierCard({
    required String title,
    required String price,
    required bool active,
    required VoidCallback onTap,
  }) {
    const bullets = <String>[
      'Akses kuis dan video lebih lanjut tentang edukasi kesehatan',
      'Diskon pelatihan dan kegiatan yang diselenggarakan Medifirst',
      'Unlimited Medico chat token',
    ];
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        decoration: BoxDecoration(
          color: MedifirstColors.brandTealLight,
          borderRadius: BorderRadius.circular(14),
          border: active ? Border.all(color: MedifirstColors.brandPrimary, width: 2.5) : null,
          boxShadow: const <BoxShadow>[
            BoxShadow(color: Color(0x1E000000), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                if (active)
                  const SeverityBadge(label: 'AKTIF', backgroundColor: MedifirstColors.brandPrimary),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Pilihan berbayar dengan fitur-fitur unggul seperti:',
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
            const SizedBox(height: 16),
            for (final b in bullets)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      width: 11,
                      height: 11,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        b,
                        style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                price,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
