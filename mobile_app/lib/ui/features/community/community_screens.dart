import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/app_entities.dart';
import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 13 — Komunitas Medifirst strictly matching Figma CONCEPTING 3-tab structure:
/// Tab 1: `Komunitas` (Forum Diskusi + NAKES badge + Buat Post + CTA Konsultasi Dokter)
/// Tab 2: `Kegiatan` (Donor Darah, Pelatihan P3K/K3, CPR, Seminar Kesehatan)
/// Tab 3: `Chat Medico` (Live Grounded AI RAG Assistant — 8 pesan/hari gratis vs Unlimited Plus & Mode Darurat)
class KomunitasScreen extends StatefulWidget {
  const KomunitasScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<KomunitasScreen> createState() => _KomunitasScreenState();
}

class _KomunitasScreenState extends State<KomunitasScreen> {
  int _tabIdx = 0; // 0: Komunitas, 1: Kegiatan, 2: Chat Medico
  final TextEditingController _medicoCtrl = TextEditingController();

  @override
  void dispose() {
    _medicoCtrl.dispose();
    super.dispose();
  }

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
            Row(
              children: <Widget>[
                Expanded(
                  child: MedifirstNeutralButton(
                    label: 'Buang',
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MedifirstCrimsonButton(
                    label: 'Unggah',
                    onPressed: () {
                      widget.state.addCommunityPost(ctrl.text);
                      Navigator.of(ctx).pop();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: MedifirstColors.bgCanvas,
          appBar: AppBar(
            backgroundColor: Colors.white,
            title: const Text('Komunitas & Medico AI'),
            actions: <Widget>[
              if (_tabIdx == 0)
                IconButton(
                  tooltip: 'Buat Post',
                  onPressed: () => _openNewPostDialog(context),
                  icon: const Icon(Icons.edit_note_rounded, color: MedifirstColors.brandCrimson),
                ),
            ],
          ),
          body: Column(
            children: <Widget>[
              // Figma 3-Tab Top Header (`tabKomunitas` 94:1446)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: Row(
                  children: <Widget>[
                    _topTab('Komunitas', 0, const Key('tab_komunitas_forum')),
                    const SizedBox(width: 4),
                    _topTab('Kegiatan', 1, const Key('tab_komunitas_kegiatan')),
                    const SizedBox(width: 4),
                    _topTab('Chat Medico', 2, const Key('tab_komunitas_medico')),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 2, color: MedifirstColors.brandCrimson),
              Expanded(
                child: _tabIdx == 0
                    ? _buildForumTab(context)
                    : (_tabIdx == 1 ? _buildEventsTab(context) : _buildMedicoChatTab(context)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _topTab(String label, int idx, Key key) {
    final active = _tabIdx == idx;
    return Expanded(
      child: InkWell(
        key: key,
        onTap: () => setState(() => _tabIdx = idx),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? MedifirstColors.brandCrimson : MedifirstColors.neutralCard,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: active ? Colors.white : MedifirstColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForumTab(BuildContext context) {
    final posts = widget.state.communityPosts;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Konsultasi Dokter Spesialis CTA Card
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
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Lampiran otomatis profil medis & ringkasan AI #2 Anda ke dokter spesialis berlisensi.',
                  style: TextStyle(color: Color(0xFFD6EEF6), fontSize: 12),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                  child: const Text(
                    'Buka Konsultasi Dokter →',
                    style: TextStyle(color: MedifirstColors.brandPrimary, fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Forum Diskusi Komunitas',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openNewPostDialog(context),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 17, color: MedifirstColors.brandCrimson),
                label: const Text('Tulis Post', style: TextStyle(color: MedifirstColors.brandCrimson, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final post in posts)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: MedifirstCard(
                backgroundColor: MedifirstColors.neutralCard,
                borderColor: MedifirstColors.borderDefault,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 15,
                          backgroundColor:
                              post.verifiedNakes ? MedifirstColors.brandPrimary : MedifirstColors.brandCrimson,
                          child: Text(
                            post.author.substring(0, 1).toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Flexible(
                                    child: Text(
                                      post.author,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  if (post.verifiedNakes) ...<Widget>[
                                    const SizedBox(width: 6),
                                    const SeverityBadge(label: 'NAKES', backgroundColor: MedifirstColors.brandPrimary),
                                  ],
                                ],
                              ),
                              Text(post.timeAgo, style: const TextStyle(fontSize: 10.5, color: MedifirstColors.textMuted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(post.body, style: const TextStyle(fontSize: 12.5, height: 1.42)),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        InkWell(
                          onTap: () => widget.state.toggleLikePost(post.id),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                post.likedByMe ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
                                size: 16,
                                color: post.likedByMe ? MedifirstColors.brandCrimson : MedifirstColors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Text('${post.likes}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 18),
                        const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: MedifirstColors.textMuted),
                        const SizedBox(width: 4),
                        Text('${post.commentsCount}', style: const TextStyle(fontSize: 12, color: MedifirstColors.textMuted)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEventsTab(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: kMedifirstEvents.length,
      itemBuilder: (_, idx) {
        final ev = kMedifirstEvents[idx];
        final registered = widget.state.isEventRegistered(ev.id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: MedifirstCard(
            backgroundColor: MedifirstColors.neutralCard,
            borderColor: registered ? MedifirstColors.safeGreen : MedifirstColors.borderDefault,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    SeverityBadge(label: ev.category.toUpperCase(), backgroundColor: MedifirstColors.brandPrimary),
                    Text(ev.socialHandle, style: const TextStyle(fontSize: 11, color: MedifirstColors.textMuted)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(ev.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(ev.dateAndPlace, style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary)),
                Text('oleh ${ev.organizer}', style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted)),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: registered ? MedifirstColors.safeGreen : MedifirstColors.brandCrimson,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                    ),
                    onPressed: () => widget.state.toggleEventRegistration(ev.id, ev.title),
                    icon: Icon(registered ? Icons.check_rounded : Icons.event_available_rounded, size: 16),
                    label: Text(registered ? 'Terdaftar' : 'Daftar Kegiatan', style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMedicoChatTab(BuildContext context) {
    final msgs = widget.state.medicoMessages;
    final emergMode = widget.state.medicoEmergencyMode;
    final isPlus = widget.state.isMember;
    final rem = widget.state.medicoQuotaRemaining;
    final quotaBlocked = !isPlus && !emergMode && rem <= 0;

    return Column(
      children: <Widget>[
        // Quota & Mode Darurat Strip
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: emergMode ? MedifirstColors.emergencySoft : MedifirstColors.brandSoft,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      emergMode
                          ? 'Mode Darurat Anti-Panik (Tanpa Batas)'
                          : (isPlus ? 'Medifirst Plus · Unlimited 24/7' : 'Paket Standar · Sisa $rem/8 pesan hari ini'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: emergMode ? MedifirstColors.brandCrimson : MedifirstColors.brandHover,
                      ),
                    ),
                    const Text(
                      'Berbasis RAG pedoman resmi AHA, PMI & Kemenkes RI',
                      style: TextStyle(fontSize: 10, color: MedifirstColors.textMuted),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Text('Darurat', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  Switch(
                    key: const Key('medico_emergency_switch'),
                    value: emergMode,
                    activeThumbColor: MedifirstColors.brandCrimson,
                    onChanged: widget.state.setMedicoEmergencyMode,
                  ),
                ],
              ),
            ],
          ),
        ),

        // Quick Prompt Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: <String>[
              'Kaki terkilir harus diapakan?',
              'Cara CPR orang dewasa',
              'Pertolongan tersedak',
              'Tanda stroke BE-FAST',
              'Luka bakar ringan',
            ]
                .map(
                  (q) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ActionChip(
                      label: Text(q, style: const TextStyle(fontSize: 11)),
                      onPressed: quotaBlocked ? null : () => widget.state.sendMedicoMessage(q),
                    ),
                  ),
                )
                .toList(),
          ),
        ),

        // Chat Stream using Reusable `MedifirstChatBubble` (Figma `177:4718`) — newest pinned at bottom
        Expanded(
          child: ListView.builder(
            reverse: true,
            padding: const EdgeInsets.all(14),
            itemCount: msgs.length,
            itemBuilder: (_, idx) {
              final m = msgs[msgs.length - 1 - idx];
              return MedifirstChatBubble(
                senderName: m.sender,
                message: m.text,
                timeLabel: m.timeLabel,
                role: m.isUser ? MedifirstChatSenderRole.user : MedifirstChatSenderRole.medico,
                sources: m.sources,
                actionLabel: m.suggestSos ? 'Panggil SOS Sekarang' : m.recommendedLabel,
                onActionTap: (m.suggestSos || m.recommendedRoute != null)
                    ? () {
                        if (m.suggestSos) {
                          context.push('/sos-pasien');
                        } else if (m.recommendedRoute != null) {
                          context.push(m.recommendedRoute!);
                        }
                      }
                    : null,
              );
            },
          ),
        ),

        if (quotaBlocked)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: MedifirstCrimsonButton(
              label: 'Kuota 8 Pesan Habis — Upgrade Medifirst Plus',
              onPressed: () => context.push('/membership'),
            ),
          ),

        MedifirstChatInputBar(
          inputKey: const Key('medico_chat_input'),
          sendKey: const Key('medico_chat_send_btn'),
          controller: _medicoCtrl,
          hintText: emergMode ? 'Jelaskan kondisi korban sekarang...' : 'Tanya Medico (P3K, gejala ringan)...',
          enabled: !quotaBlocked,
          loading: widget.state.medicoSending,
          onSend: () {
            final t = _medicoCtrl.text;
            _medicoCtrl.clear();
            widget.state.sendMedicoMessage(t);
          },
        ),
      ],
    );
  }
}

/// Screen 14 — Konsultasi Dokter Spesialis (Auto-attached Medical ID & AI #2 Summary)
class KonsultasiDokterScreen extends StatefulWidget {
  const KonsultasiDokterScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<KonsultasiDokterScreen> createState() => _KonsultasiDokterScreenState();
}

class _KonsultasiDokterScreenState extends State<KonsultasiDokterScreen> {
  String _selectedSpec = 'semua';
  DoctorInfo? _bookedDoctor;

  @override
  Widget build(BuildContext context) {
    final p = widget.state.profile;
    final hol = widget.state.holisticResult;
    final filtered = _selectedSpec == 'semua'
        ? kMedifirstDoctors
        : kMedifirstDoctors.where((d) => d.specialtyKey == _selectedSpec).toList();

    return MedifirstSubScreenScaffold(
      title: 'Konsultasi Dokter Spesialis',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MedifirstCard(
            backgroundColor: MedifirstColors.brandSoft,
            borderColor: MedifirstColors.brandSoftBorder,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Lampiran Otomatis ke Dokter (Medical ID + AI #2):',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: MedifirstColors.brandHover),
                ),
                const SizedBox(height: 4),
                Text(
                  '${p.fullName} (${p.age.round()} thn, Gol. ${p.bloodType}) · Triase AI #2: ${hol?.readableTriage ?? "Siap"}'
                  '${p.activeMedications.isNotEmpty ? "\nObat rutin: ${p.activeMedications.join(", ")}" : ""}',
                  style: const TextStyle(fontSize: 11.5, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: const <({String key, String label})>[
              (key: 'semua', label: 'Semua'),
              (key: 'saraf', label: 'Saraf'),
              (key: 'jantung', label: 'Jantung'),
              (key: 'kulit', label: 'Kulit'),
              (key: 'umum', label: 'Umum'),
            ]
                .map(
                  (s) => ChoiceChip(
                    label: Text(s.label, style: const TextStyle(fontSize: 11.5)),
                    selected: _selectedSpec == s.key,
                    onSelected: (_) => setState(() => _selectedSpec = s.key),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          for (final doc in filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: MedifirstCard(
                backgroundColor: MedifirstColors.neutralCard,
                child: Row(
                  children: <Widget>[
                    const CircleAvatar(
                      radius: 22,
                      backgroundColor: MedifirstColors.brandPrimary,
                      child: Icon(Icons.local_hospital_rounded, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(doc.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                          Text(
                            '${doc.specialtyLabel} · ${doc.experienceLabel}',
                            style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
                          ),
                          Text(
                            '${doc.feeLabel} ${widget.state.isMember ? "(Diskon Plus Rp 10.000)" : ""}',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: MedifirstColors.brandCrimson),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MedifirstColors.brandCrimson,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        minimumSize: Size.zero,
                      ),
                      onPressed: () {
                        setState(() => _bookedDoctor = doc);
                        widget.state.addActivity('Sesi telekonsultasi dimulai dengan ${doc.name}');
                      },
                      child: const Text('Chat', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
          if (_bookedDoctor != null) ...<Widget>[
            const SizedBox(height: 8),
            MedifirstCard(
              backgroundColor: MedifirstColors.safeSoft,
              borderColor: MedifirstColors.safeGreen,
              child: Text(
                'Sesi dengan ${_bookedDoctor!.name} aktif! Ringkasan Medical ID & AI #2 Anda sudah terkirim otomatis.',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MedifirstColors.safeGreen),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
