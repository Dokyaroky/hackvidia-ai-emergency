import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/app_entities.dart';
import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 15 — Profil, Profil Medis Darurat, QR Medical ID, Aktivitas & Model AI Registry
class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key, required this.state});

  final MedifirstAppState state;

  void _showQrMedicalId(BuildContext context) {
    final p = state.profile;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text(
              'QR Medical ID Darurat (Untuk Nakes / IGD)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Container(
              width: 128,
              height: 128,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MedifirstColors.darkSurface, width: 2),
              ),
              child: const Icon(Icons.qr_code_2_rounded, size: 108, color: MedifirstColors.darkSurface),
            ),
            const SizedBox(height: 12),
            Text(
              '${p.fullName} · ${p.age.round()} thn · Gol. ${p.bloodType}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Obat Kritis: ${p.activeMedications.join(", ")}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: MedifirstColors.emergencyDarkText, fontWeight: FontWeight.w700),
            ),
            Text(
              'Alergi: ${p.drugAllergies.join(", ")}',
              style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Tutup'),
              ),
            ),
          ],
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: state,
        builder: (ctx, _) {
          final models = state.trainedModels;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Model AI Self-Trained (Google Colab → FastAPI)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Backend API: ${state.repository.apiService.baseUrl}',
                  style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
                ),
                const SizedBox(height: 12),
                if (models.isEmpty)
                  Text(state.lastError ?? 'Memuat status model...')
                else
                  for (final m in models)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: MedifirstCard(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(m.key, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                                Text(
                                  '${m.fileSizeKb.toStringAsFixed(1)} KB',
                                  style: const TextStyle(fontSize: 11, color: MedifirstColors.textMuted),
                                ),
                              ],
                            ),
                            SeverityBadge(
                              label: m.loaded ? 'LOADED ✓' : 'FALLBACK',
                              backgroundColor:
                                  m.loaded ? MedifirstColors.safeGreen : MedifirstColors.warningAmber,
                            ),
                          ],
                        ),
                      ),
                    ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => state.fetchModels(reload: true),
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('Hot-Reload Model .joblib'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = state.profile;
        return Scaffold(
          appBar: AppBar(title: const Text('Profil & Aktivitas')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // User Header Card
                MedifirstCard(
                  child: Row(
                    children: <Widget>[
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: MedifirstColors.brandPrimary,
                        child: Text(
                          p.initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(p.fullName, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                            Text(
                              '${p.age.round()} Tahun · Gol. ${p.bloodType} · ${p.email}',
                              style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
                            ),
                            const SizedBox(height: 4),
                            SeverityBadge(
                              label: state.isMember ? 'MEDIFIRST MEMBER ✓' : 'PAKET BASIC',
                              backgroundColor: state.isMember
                                  ? MedifirstColors.brandPrimary
                                  : MedifirstColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 1-Tap Demo Persona Switcher (Contrast AI #2 Medical History live!)
                MedifirstCard(
                  backgroundColor: MedifirstColors.brandSoft,
                  borderColor: MedifirstColors.brandSoftBorder,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Demo Persona AI #2 (Kontras Riwayat Medis)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: MedifirstColors.brandHover,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Bandingkan hasil AI #2 antara pasien risiko tinggi (Antikoagulan + Stroke/TIA) vs pengguna muda sehat dalam 1 ketukan:',
                        style: TextStyle(fontSize: 11.5, color: MedifirstColors.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: p.anticoagulants
                                    ? MedifirstColors.emergencyRed
                                    : MedifirstColors.brandPrimary,
                                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                              ),
                              onPressed: () => state.applyDemoPersona(highRiskSenior: true),
                              child: const Text(
                                'Budi (68 · Antikoag.)',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11.5),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                              ),
                              onPressed: () => state.applyDemoPersona(highRiskSenior: false),
                              child: const Text(
                                'Rina (23 · Sehat)',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Quick Profile Actions
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/register'),
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('Ubah Medis'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showQrMedicalId(context),
                        icon: const Icon(Icons.qr_code_rounded, size: 17),
                        label: const Text('QR Medis'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('open_models_btn'),
                        onPressed: () => _showModelRegistryModal(context),
                        icon: const Icon(Icons.psychology_outlined, size: 17),
                        label: const Text('Model AI'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        key: const Key('open_membership_btn'),
                        onPressed: () => context.push('/membership'),
                        icon: const Icon(Icons.workspace_premium_rounded, size: 17),
                        label: const Text('Membership'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Aktivitas Pengguna (SOS, Edukasi, Tes AI)
                MedifirstCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Aktivitas Pengguna (SOS · Edukasi · Tes AI)',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      for (final log in state.activityLog.take(8))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text('• ', style: TextStyle(fontWeight: FontWeight.w800)),
                              Expanded(child: Text(log, style: const TextStyle(fontSize: 12))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Logout Decision Diamond
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: MedifirstColors.emergencyRed,
                      backgroundColor: MedifirstColors.emergencySoft,
                      side: const BorderSide(color: MedifirstColors.emergencyBorder),
                    ),
                    onPressed: () => context.go('/login'),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Logout dari Medifirst'),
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

/// Screen 16 — Detail Membership & Metode Pembayaran (Basic vs Medifirst Member)
class MembershipScreen extends StatelessWidget {
  const MembershipScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final isMember = state.isMember;
        return Scaffold(
          appBar: AppBar(title: const Text('Membership & Pembayaran')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MedifirstCard(
                  backgroundColor: MedifirstColors.brandPrimary,
                  borderColor: Colors.transparent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'STATUS PAKET SAAT INI',
                        style: TextStyle(color: Color(0xFFBAE6FD), fontSize: 10.5, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isMember ? 'Medifirst Member (Rp 29.000/bln)' : 'Paket Basic (Gratis)',
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isMember
                            ? 'Akses penuh video demonstrasi CPR/P3K, kuis interaktif & sinkronisasi AI #2 tanpa batas.'
                            : 'SOS darurat & B.E.F.A.S.T. selalu gratis. Video edukasi dibatasi preview 30 detik.',
                        style: const TextStyle(color: Color(0xFFE0F2FE), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                MedifirstCard(
                  borderColor: isMember ? MedifirstColors.brandPrimary : MedifirstColors.borderDefault,
                  borderWidth: isMember ? 2 : 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text('Medifirst Member · Rp 29.000/bulan', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      const Text(
                        '✓ Video demonstrasi CPR, Tersedak & P3K penuh\n✓ Kuis interaktif bersertifikat kesiapsiagaan\n✓ Prioritas antrean telemedisin dokter mitra',
                        style: TextStyle(fontSize: 12.5, height: 1.5),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isMember ? null : () => state.setMembershipPlan(MembershipPlan.member),
                          child: Text(isMember ? 'Paket Aktif Saat Ini ✓' : 'Aktifkan Medifirst Member'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                MedifirstCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text('Paket Basic · Gratis Selamanya', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      const Text(
                        '✓ Tombol SOS 1 km & PSC 119 (selalu gratis)\n✓ Skrining B.E.F.A.S.T. AI & Smartwatch AI\n• Edukasi video: preview 30 detik',
                        style: TextStyle(fontSize: 12.5, height: 1.5),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          key: const Key('switch_basic_plan_btn'),
                          onPressed: !isMember ? null : () => state.setMembershipPlan(MembershipPlan.basic),
                          child: Text(!isMember ? 'Paket Aktif Saat Ini ✓' : 'Ubah ke Paket Basic (Demo Gate)'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const MedifirstCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Metode Pembayaran Terdaftar', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                      SizedBox(height: 4),
                      Text(
                        'QRIS / GoPay / Virtual Account BCA · Auto-renew dapat dibatalkan kapan saja.',
                        style: TextStyle(fontSize: 12, color: MedifirstColors.textMuted),
                      ),
                    ],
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
