import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/app_entities.dart';
import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 13 — Komunitas Medifirst (Konsultasi CTA, Moderated Posts, Event Medis)
class KomunitasScreen extends StatelessWidget {
  const KomunitasScreen({super.key, required this.state});

  final MedifirstAppState state;

  void _openNewPostDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.viewInsetsOf(ctx).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Buat Post Komunitas (Termoderasi)',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Bagikan pengalaman kesiapsiagaan P3K atau pertanyaan edukasi...',
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Catatan: Post tidak diperbolehkan memuat resep obat atau diagnosis pribadi.',
              style: TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  state.addCommunityPost(ctrl.text);
                  Navigator.of(ctx).pop();
                },
                child: const Text('Kirim Post'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Komunitas Medifirst'),
            actions: <Widget>[
              IconButton(
                tooltip: 'Buat Post',
                onPressed: () => _openNewPostDialog(context),
                icon: const Icon(Icons.edit_note_rounded),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Decision Diamond CTA: Pengguna ingin konsultasi? -> Screen 14
                MedifirstCard(
                  key: const Key('open_konsultasi_card'),
                  backgroundColor: MedifirstColors.brandPrimary,
                  borderColor: Colors.transparent,
                  onTap: () => context.push('/konsultasi'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Ingin Konsultasi dengan Dokter?',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Lampiran otomatis profil medis & ringkasan AI #2 Anda ke dokter spesialis.',
                        style: TextStyle(color: Color(0xFFE0F2FE), fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Buka Konsultasi Dokter →',
                          style: TextStyle(
                            color: MedifirstColors.brandPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                const Text(
                  'Event Medis di Sekitar Anda',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                for (final ev in kMedifirstEvents)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MedifirstCard(
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(ev.title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                Text(
                                  ev.dateAndPlace,
                                  style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
                                ),
                                Text(
                                  '${ev.organizer} · ${ev.socialHandle}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: MedifirstColors.brandPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Membuka akun penyelenggara ${ev.socialHandle}...'),
                                ),
                              );
                            },
                            child: const Text('Ikuti'),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 10),
                const Text(
                  'Post dari Pengguna Medifirst',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                for (final post in state.communityPosts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MedifirstCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(post.author, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                              if (post.verifiedNakes)
                                const SeverityBadge(
                                  label: 'NAKES TERVERIFIKASI',
                                  backgroundColor: MedifirstColors.safeSoft,
                                  textColor: MedifirstColors.safeGreen,
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(post.body, style: const TextStyle(fontSize: 12.5, height: 1.45)),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () => state.toggleLikePost(post.id),
                                icon: Icon(
                                  post.likedByMe ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  size: 16,
                                  color: post.likedByMe
                                      ? MedifirstColors.emergencyRed
                                      : MedifirstColors.brandPrimary,
                                ),
                                label: Text('${post.likes} Suka'),
                              ),
                              const Text(
                                'Ditinjau Moderasi',
                                style: TextStyle(fontSize: 11, color: MedifirstColors.textMuted),
                              ),
                            ],
                          ),
                        ],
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

/// Screen 14 — Konsultasi Dokter (Specialist Filters + Telemedicine Session Sheet)
class KonsultasiDokterScreen extends StatefulWidget {
  const KonsultasiDokterScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<KonsultasiDokterScreen> createState() => _KonsultasiDokterScreenState();
}

class _KonsultasiDokterScreenState extends State<KonsultasiDokterScreen> {
  String _filter = 'all';

  static const Map<String, String> _filters = <String, String>{
    'all': 'Semua',
    'saraf': 'Saraf (Stroke)',
    'jantung': 'Jantung',
    'umum': 'Dokter Umum',
  };

  void _openTelemedChat(DoctorInfo doc) {
    final p = widget.state.profile;
    widget.state.addActivity('Memulai konsultasi telemedisin dengan ${doc.name}');
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Chat Telemedisin · ${doc.name}',
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            MedifirstCard(
              backgroundColor: MedifirstColors.brandSoft,
              borderColor: MedifirstColors.brandSoftBorder,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Ringkasan AI #2 Otomatis Dilampirkan:',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${p.fullName} (${p.age.round()} thn) · ${p.anticoagulants ? "Antikoagulan · " : ""}Alergi: ${p.drugAllergies.join(", ")}',
                    style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${doc.name}: Halo ${p.fullName}, saya sudah menerima ringkasan profil medis Anda. Keluhan apa yang sedang Anda rasakan saat ini?',
              style: const TextStyle(fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 10),
            const Text(
              'Mitra telemedisin berizin sesuai PP No. 28 Tahun 2024.',
              style: TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Tutup Sesi Demo'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final docs = _filter == 'all'
        ? kMedifirstDoctors
        : kMedifirstDoctors.where((d) => d.specialtyKey == _filter).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Konsultasi Dokter')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _filters.entries.map((e) {
                final selected = _filter == e.key;
                return ChoiceChip(
                  label: Text(e.value),
                  selected: selected,
                  selectedColor: MedifirstColors.brandPrimary,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : MedifirstColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _filter = e.key),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            for (final doc in docs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MedifirstCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(doc.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Text(
                        '● Online Sekarang · ${doc.specialtyLabel} · ${doc.experienceLabel}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: MedifirstColors.safeGreen,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text('${doc.feeLabel} / sesi', style: const TextStyle(fontWeight: FontWeight.w800)),
                          ElevatedButton(
                            onPressed: () => _openTelemedChat(doc),
                            child: const Text('Konsultasi'),
                          ),
                        ],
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
}
