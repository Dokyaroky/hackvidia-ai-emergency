import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/app_entities.dart';
import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 15 — Profil strictly matching Figma CONCEPTING `Profil` (70:795):
/// Avatar + Gradient Name + Gradient Divider + Chevron Menu Rows:
/// Lihat Profil · Riwayat Obrolan · Riwayat Peringatan SOS · Riwayat Edukasi · Riwayat Tes · Status Keanggotaan · Model AI · Keluar
class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key, required this.state});

  final MedifirstAppState state;

  void _showQrMedicalId(BuildContext context) {
    final p = state.profile;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text('QR Medical ID Darurat (IGD / Nakes)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Container(
              width: 126,
              height: 126,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MedifirstColors.brandCrimson, width: 2),
              ),
              child: const Icon(Icons.qr_code_2_rounded, size: 106, color: MedifirstColors.darkSurface),
            ),
            const SizedBox(height: 12),
            Text(
              '${p.fullName} · ${p.age.round()} thn · Gol. ${p.bloodType}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            Text(
              'TB ${p.heightCm.round()} cm · BB ${p.weightKg.round()} kg (BMI ${p.bmi.toStringAsFixed(1)})',
              style: const TextStyle(fontSize: 12, color: MedifirstColors.textMuted),
            ),
            const SizedBox(height: 6),
            if (p.activeMedications.isNotEmpty)
              Text(
                'Obat Kritis: ${p.activeMedications.join(", ")}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: MedifirstColors.brandCrimson, fontWeight: FontWeight.w700),
              ),
            Text(
              'Alergi: ${p.drugAllergies.isEmpty ? "Tidak ada" : p.drugAllergies.join(", ")}',
              style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary),
            ),
            const SizedBox(height: 14),
            MedifirstTealPillButton(label: 'Tutup', onPressed: () => Navigator.of(ctx).pop()),
          ],
        ),
      ),
    );
  }

  void _showDetailProfileSheet(BuildContext context) {
    final p = state.profile;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text('Lihat Profil & Riwayat Medis', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              const MedifirstGradientDivider(height: 3),
              const SizedBox(height: 12),
              _infoRow('Nama Lengkap', p.fullName),
              _infoRow('Email', p.email),
              _infoRow('Usia / Jenis Kelamin', '${p.age.round()} thn · ${p.sex == "male" ? "Laki-laki" : "Perempuan"}'),
              _infoRow('Tinggi / Berat Badan', '${p.heightCm.round()} cm · ${p.weightKg.round()} kg (BMI ${p.bmi.toStringAsFixed(1)})'),
              _infoRow('Golongan Darah', p.bloodType),
              _infoRow('Riwayat Alergi', p.drugAllergies.isEmpty ? 'Tidak ada' : p.drugAllergies.join(', ')),
              _infoRow('Penyakit Bawaan', p.activeConditions.isEmpty ? 'Tidak ada' : p.activeConditions.join(', ')),
              _infoRow('Obat Rutin Kritis', p.activeMedications.isEmpty ? 'Tidak ada' : p.activeMedications.join(', ')),
              _infoRow('Kontak Darurat', p.emergencyContact),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _showQrMedicalId(context);
                      },
                      icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                      label: const Text('QR Medical ID'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        context.push('/register');
                      },
                      icon: const Icon(Icons.edit_rounded, size: 17),
                      label: const Text('Edit Profil'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        state.applyDemoPersona(highRiskSenior: true);
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Persona Lansia (68th)', style: TextStyle(fontSize: 11.5)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        state.applyDemoPersona(highRiskSenior: false);
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Persona Dewasa (23th)', style: TextStyle(fontSize: 11.5)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHistorySheet(BuildContext context, String title, Widget content) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              const MedifirstGradientDivider(height: 3),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(controller: scrollCtrl, child: content),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showModelRegistryModal(BuildContext context) async {
    await state.fetchModels();
    if (!context.mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => ListenableBuilder(
        listenable: state,
        builder: (ctx, _) {
          final models = state.trainedModels;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('Model AI Registry (Production Ready)', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(
                    'Backend API: ${state.repository.apiService.baseUrl}',
                    style: const TextStyle(fontSize: 11, color: MedifirstColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  if (models.isEmpty)
                    Text(state.lastError ?? 'Memuat status model...')
                  else
                    for (final m in models)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: MedifirstCard(
                          backgroundColor: MedifirstColors.neutralCard,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(m.key, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                                  Text('${m.fileSizeKb.toStringAsFixed(1)} KB',
                                      style: const TextStyle(fontSize: 11, color: MedifirstColors.textMuted)),
                                ],
                              ),
                              SeverityBadge(
                                label: m.loaded ? 'READY' : 'FALLBACK',
                                backgroundColor: m.loaded ? MedifirstColors.safeGreen : MedifirstColors.warningAmber,
                              ),
                            ],
                          ),
                        ),
                      ),
                  const SizedBox(height: 6),
                  const Text(
                    'Mesin AI Klinis Aktif Lainnya: MediaPipe Face/Pose, OpenCV Melanoma ABCDE, SciPy Speech DSP, BLE IsolationForest, Cek Dehidrasi, Metode SEPSIS (qSOFA), & Medico RAG.',
                    style: TextStyle(fontSize: 11, color: MedifirstColors.textMuted, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  MedifirstTealPillButton(
                    label: 'Reload Model AI',
                    icon: Icons.refresh_rounded,
                    onPressed: () => state.fetchModels(reload: true),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: MedifirstColors.textMuted)),
          const SizedBox(height: 2),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(color: MedifirstColors.neutralCard, borderRadius: BorderRadius.circular(10)),
            child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _menuTile({
    required Key key,
    required String title,
    String? trailingBadge,
    required VoidCallback onTap,
  }) {
    return Column(
      children: <Widget>[
        ListTile(
          key: key,
          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          title: Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (trailingBadge != null) ...<Widget>[
                SeverityBadge(label: trailingBadge, backgroundColor: MedifirstColors.brandPrimary),
                const SizedBox(width: 6),
              ],
              const Icon(Icons.chevron_right_rounded, color: MedifirstColors.textMuted),
            ],
          ),
          onTap: onTap,
        ),
        const Divider(height: 1, color: MedifirstColors.borderDefault),
      ],
    );
  }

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
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
              child: Column(
                children: <Widget>[
                  // Figma Centered Profile Avatar + Name + Gradient Underline (`70:795`)
                  Container(
                    width: 96,
                    height: 96,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: MedifirstColors.brandSoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: MedifirstColors.brandPrimary, width: 2.5),
                    ),
                    child: Image.asset('assets/medifirst_icon.png', fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 12),
                  ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => MedifirstColors.brandGradient.createShader(bounds),
                    child: Text(
                      p.fullName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Gol. ${p.bloodType} · ${state.isMember ? "Medifirst Plus" : "Standar (Gratis)"}',
                    style: const TextStyle(fontSize: 12, color: MedifirstColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  const MedifirstGradientDivider(height: 3),
                  const SizedBox(height: 10),

                  _menuTile(
                    key: const Key('profil_lihat_btn'),
                    title: 'Lihat Profil & Medical ID',
                    onTap: () => _showDetailProfileSheet(context),
                  ),
                  _menuTile(
                    key: const Key('profil_qr_btn'),
                    title: 'QR Medical ID Darurat',
                    onTap: () => _showQrMedicalId(context),
                  ),
                  _menuTile(
                    key: const Key('profil_riwayat_obrolan_btn'),
                    title: 'Riwayat Obrolan (Medico)',
                    trailingBadge: '${state.medicoMessages.length}',
                    onTap: () => _showHistorySheet(
                      context,
                      'Riwayat Obrolan Medico',
                      Column(
                        children: state.medicoMessages
                            .map(
                              (m) => MedifirstHistoryCard(
                                title: m.sender,
                                timestampLabel: m.timeLabel,
                                subtitle: m.text,
                                icon: Icons.chat_rounded,
                                badgeLabel: m.emergencyMode ? 'DARURAT' : null,
                                badgeColor: m.isUser ? MedifirstColors.brandPrimary : MedifirstColors.brandCrimson,
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                  _menuTile(
                    key: const Key('profil_riwayat_sos_btn'),
                    title: 'Riwayat Peringatan SOS',
                    trailingBadge: '${state.sosHistory.length}',
                    onTap: () => _showHistorySheet(
                      context,
                      'Riwayat Peringatan SOS',
                      state.sosHistory.isEmpty
                          ? const Text('Belum ada riwayat panggilan SOS dibuat atau diterima.', style: TextStyle(fontSize: 12.5))
                          : Column(
                              children: state.sosHistory
                                  .map(
                                    (s) => MedifirstHistoryCard(
                                      title: s.direction == 'sent' ? 'Panggilan Dibuat (#${s.eventId})' : 'Panggilan Diterima (#${s.eventId})',
                                      timestampLabel: '${s.timestamp} · ${s.location}',
                                      subtitle: s.summary,
                                      icon: Icons.sos_rounded,
                                      badgeLabel: s.statusLabel.toUpperCase(),
                                      badgeColor: s.direction == 'sent' ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
                                    ),
                                  )
                                  .toList(),
                            ),
                    ),
                  ),
                  _menuTile(
                    key: const Key('profil_riwayat_edu_btn'),
                    title: 'Riwayat Edukasi',
                    trailingBadge: '${state.eduHistory.length}',
                    onTap: () => _showHistorySheet(
                      context,
                      'Riwayat Edukasi P3K',
                      Column(
                        children: state.eduHistory
                            .map(
                              (e) => MedifirstHistoryCard(
                                title: e.topicTitle,
                                timestampLabel: e.timestamp,
                                subtitle: 'Status: ${e.statusLabel}',
                                icon: Icons.menu_book_rounded,
                                badgeLabel: e.accuracyPct > 0 ? '${e.accuracyPct}%' : 'SIAP',
                                badgeColor: MedifirstColors.safeGreen,
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                  _menuTile(
                    key: const Key('profil_riwayat_tes_btn'),
                    title: 'Riwayat Tes Kesehatan AI',
                    trailingBadge: '${state.testHistory.length}',
                    onTap: () => _showHistorySheet(
                      context,
                      'Riwayat Tes Kesehatan AI',
                      state.testHistory.isEmpty
                          ? const Text('Belum ada riwayat tes AI. Coba BE-FAST, Dehidrasi, SEPSIS, ABCDE, atau CAUTION di tab Edukasi.', style: TextStyle(fontSize: 12.5))
                          : Column(
                              children: state.testHistory
                                  .map(
                                    (t) => MedifirstHistoryCard(
                                      title: t.testName,
                                      timestampLabel: t.timestamp,
                                      subtitle: t.verdict,
                                      icon: Icons.health_and_safety_rounded,
                                      badgeLabel: t.isHighRisk ? 'PERHATIAN' : 'SELESAI',
                                      badgeColor: t.isHighRisk ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
                                    ),
                                  )
                                  .toList(),
                            ),
                    ),
                  ),
                  _menuTile(
                    key: const Key('profil_keanggotaan_btn'),
                    title: 'Status Keanggotaan',
                    trailingBadge: state.isMember ? 'PLUS' : 'STANDAR',
                    onTap: () => context.push('/membership'),
                  ),
                  _menuTile(
                    key: const Key('profil_model_registry_btn'),
                    title: 'Model AI Registry',
                    onTap: () => _showModelRegistryModal(context),
                  ),
                  const SizedBox(height: 18),

                  // Figma Crimson `Keluar` Button (`70:795`)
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
}

/// Screen 16 — Status Keanggotaan (`Standar` vs `Medifirst Plus Rp 29.999/bln & Rp 249.999/thn`)
/// Includes Figma Payment Method Sheet (`QRIS` / `Transfer Bank`) & Biometric Confirmation!
class MembershipScreen extends StatefulWidget {
  const MembershipScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<MembershipScreen> createState() => _MembershipScreenState();
}

class _MembershipScreenState extends State<MembershipScreen> {
  String _selectedPayment = 'QRIS';

  void _openCheckoutSheet(BuildContext context, String planLabel, String priceLabel) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Metode Pembayaran · $planLabel', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              Text(priceLabel, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: MedifirstColors.brandCrimson)),
              const SizedBox(height: 12),
              for (final m in const <String>['QRIS', 'Transfer Bank'])
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  activeColor: MedifirstColors.brandPrimary,
                  value: m,
                  groupValue: _selectedPayment,
                  title: Text(m, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => _selectedPayment = v);
                  },
                ),
              const SizedBox(height: 10),
              MedifirstCrimsonButton(
                key: const Key('confirm_biometric_pay_btn'),
                label: 'Konfirmasi Sidik Jari & Aktifkan Plus',
                icon: Icons.fingerprint_rounded,
                onPressed: () async {
                  await widget.state.setMembershipPlan(MembershipPlan.member);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Medifirst Plus ($planLabel) aktif via $_selectedPayment!')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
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
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const MedifirstCard(
                backgroundColor: MedifirstColors.safeSoft,
                borderColor: MedifirstColors.safeGreen,
                child: Text(
                  'Seluruh fitur penyelamatan nyawa (SOS radius 1 km, Smartwatch AI, semua Tes Kesehatan AI, & Mode Darurat Medico) GRATIS 100% selamanya.',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MedifirstColors.safeGreen, height: 1.4),
                ),
              ),
              const SizedBox(height: 14),

              // Standar (Gratis)
              MedifirstCard(
                backgroundColor: !isPlus ? MedifirstColors.brandSoft : MedifirstColors.neutralCard,
                borderColor: !isPlus ? MedifirstColors.brandPrimary : MedifirstColors.borderDefault,
                borderWidth: !isPlus ? 1.8 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        const Text('Standar (Gratis)', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
                        if (!isPlus) const SeverityBadge(label: 'AKTIF', backgroundColor: MedifirstColors.brandPrimary),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'SOS 1 km tanpa batas · Semua Tes AI · Medico 8 pesan/hari (Mode Darurat tanpa batas) · Info teks P3K.',
                      style: TextStyle(fontSize: 12, color: MedifirstColors.textSecondary, height: 1.4),
                    ),
                    if (isPlus) ...<Widget>[
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () => widget.state.setMembershipPlan(MembershipPlan.basic),
                        child: const Text('Beralih ke Standar (Gratis)'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Medifirst Plus Bulanan (Rp 29.999)
              MedifirstCard(
                backgroundColor: isPlus ? MedifirstColors.emergencySoft : Colors.white,
                borderColor: MedifirstColors.brandCrimson,
                borderWidth: 1.8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        const Text('Medifirst Plus (Bulanan)', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: MedifirstColors.brandCrimson)),
                        if (isPlus) const SeverityBadge(label: 'AKTIF', backgroundColor: MedifirstColors.brandCrimson),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text('Rp 29.999 / bulan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    const Text(
                      '• Akses penuh Video Demonstrasi HD & Kuis Interaktif P3K\n'
                      '• Unlimited Medico AI 24/7\n'
                      '• Diskon 20% pelatihan & sertifikasi P3K (K3)\n'
                      '• Voucher potongan Rp 10.000 telekonsultasi dokter',
                      style: TextStyle(fontSize: 12, color: MedifirstColors.textSecondary, height: 1.45),
                    ),
                    const SizedBox(height: 12),
                    MedifirstCrimsonButton(
                      key: const Key('upgrade_plus_monthly_btn'),
                      label: isPlus ? 'Perpanjang Bulanan (Rp 29.999)' : 'Pilih Medifirst Plus Bulanan',
                      onPressed: () => _openCheckoutSheet(context, 'Bulanan', 'Rp 29.999 / bulan'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Medifirst Plus Tahunan (Rp 249.999)
              MedifirstCard(
                backgroundColor: MedifirstColors.brandSoft,
                borderColor: MedifirstColors.brandPrimary,
                borderWidth: 1.5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text('Medifirst Plus (Tahunan)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: MedifirstColors.brandHover)),
                        SeverityBadge(label: 'HEMAT 30%', backgroundColor: MedifirstColors.brandPrimary),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text('Rp 249.999 / tahun', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    MedifirstTealPillButton(
                      label: 'Pilih Paket Tahunan (Rp 249.999)',
                      onPressed: () => _openCheckoutSheet(context, 'Tahunan', 'Rp 249.999 / tahun'),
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
