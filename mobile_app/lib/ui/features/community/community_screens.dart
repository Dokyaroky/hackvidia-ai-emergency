import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/app_entities.dart';
import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 13 — Komunitas Medifirst strictly matching Figma `komunitas.png`, `kegiatan.png`, & `chat_medico.png`:
/// - NO heavy AppBar! Directly at top: Figma's 3 Browser-Style Top Tabs (`Komunitas` | `Kegiatan` | `Chat Medico`)
///   with solid Crimson `#9F0608` active tab, light-gray `#D9D9D9` inactive tabs, and crisp 2.5px Crimson bottom line.
/// - Tab 0 (`Komunitas`): Flat crisp white feed with hairline separators, circular avatars, teal `NAKES` badge,
///   clean outline interaction icons (`👍 💬 ↪ ✈`), and floating Medical Teal `#246F8A` circular pencil FAB.
/// - Tab 1 (`Kegiatan`): Crisp elevated white rounded event cards with left square rounded thumbnail & registration tap.
/// - Tab 2 (`Chat Medico`): Pure white chat stream with Medifirst mascot + Crimson Medico bubbles + Teal user bubbles
///   + soft-gray `#E5E5E5` composer bar + compact Mode Darurat & 8/day Standar quota bar.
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(ctx).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Buat Post Komunitas',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Bagikan pengalaman P3K atau pertanyaan edukasi kesehatan...',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: MedifirstNeutralButton(
                    label: 'Buang',
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
                const SizedBox(width: 12),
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
          floatingActionButton: _tabIdx == 0
              ? FloatingActionButton(
                  backgroundColor: MedifirstColors.brandPrimary,
                  foregroundColor: Colors.white,
                  shape: const CircleBorder(),
                  onPressed: () => _openNewPostDialog(context),
                  child: const Icon(Icons.edit_outlined, size: 24),
                )
              : null,
          body: SafeArea(
            child: Column(
              children: <Widget>[
                // Exact Figma 3 Browser-Style Top Tabs (`tabKomunitas` 94:1446)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: <Widget>[
                      _topTab('Komunitas', 0, const Key('tab_komunitas_forum')),
                      _topTab('Kegiatan', 1, const Key('tab_komunitas_kegiatan')),
                      _topTab('Chat Medico', 2, const Key('tab_komunitas_medico')),
                    ],
                  ),
                ),
                Container(height: 2.5, color: MedifirstColors.brandCrimson),
                Expanded(
                  child: _tabIdx == 0
                      ? _buildForumTab(context)
                      : (_tabIdx == 1 ? _buildEventsTab(context) : _buildMedicoChatTab(context)),
                ),
              ],
            ),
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
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: active ? MedifirstColors.brandCrimson : MedifirstColors.neutralInput,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: active
                ? null
                : Border.all(color: Colors.white.withValues(alpha: 0.4), width: 0.6),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? Colors.white : MedifirstColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  /// Tab 0 — Flat Crisp White Forum Feed matching `komunitas.png`
  Widget _buildForumTab(BuildContext context) {
    final posts = widget.state.communityPosts;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 86),
      itemCount: posts.length + 1,
      separatorBuilder: (_, __) => const Divider(height: 24, color: MedifirstColors.borderDefault),
      itemBuilder: (context, index) {
        if (index == 0) {
          // Subtle Konsultasi Dokter Spesialis CTA Bar
          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => context.push('/konsultasi'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: MedifirstColors.brandSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MedifirstColors.brandSoftBorder),
              ),
              child: const Row(
                children: <Widget>[
                  Icon(Icons.medical_services_rounded, color: MedifirstColors.brandPrimary, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Konsultasi Dokter Spesialis · Lampirkan AI #2 & Medical ID',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: MedifirstColors.brandHover,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: MedifirstColors.brandPrimary),
                ],
              ),
            ),
          );
        }

        final post = posts[index - 1];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 20,
                  backgroundColor: post.verifiedNakes ? MedifirstColors.brandSoft : MedifirstColors.neutralInput,
                  child: Text(
                    post.author.substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      color: post.verifiedNakes ? MedifirstColors.brandPrimary : MedifirstColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    post.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
                if (post.verifiedNakes)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: MedifirstColors.brandPrimary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.verified_rounded, color: Colors.white, size: 13),
                        SizedBox(width: 4),
                        Text(
                          'NAKES',
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 4),
                const Icon(Icons.more_vert_rounded, size: 18, color: MedifirstColors.textMuted),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              post.body,
              style: const TextStyle(fontSize: 13.5, height: 1.42, color: MedifirstColors.textPrimary),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                InkWell(
                  onTap: () => widget.state.toggleLikePost(post.id),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        post.likedByMe ? Icons.thumb_up_rounded : Icons.thumb_up_alt_outlined,
                        size: 18,
                        color: post.likedByMe ? MedifirstColors.brandCrimson : MedifirstColors.textPrimary,
                      ),
                      const SizedBox(width: 5),
                      Text('${post.likes}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                const Icon(Icons.chat_bubble_outline_rounded, size: 18, color: MedifirstColors.textPrimary),
                const SizedBox(width: 5),
                Text('${post.commentsCount}', style: const TextStyle(fontSize: 12.5)),
                const SizedBox(width: 18),
                const Icon(Icons.reply_rounded, size: 18, color: MedifirstColors.textPrimary),
                if (post.verifiedNakes) ...<Widget>[
                  const SizedBox(width: 18),
                  GestureDetector(
                    onTap: () => context.push('/konsultasi'),
                    child: const Icon(Icons.send_outlined, size: 17, color: MedifirstColors.brandPrimary),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }

  /// Tab 1 — Elevated White Event Cards matching `kegiatan.png` (`106:1753`)
  Widget _buildEventsTab(BuildContext context) {
    final icons = <IconData>[
      Icons.bloodtype_rounded,
      Icons.medical_services_rounded,
      Icons.favorite_rounded,
      Icons.health_and_safety_rounded,
    ];
    final tints = <Color>[
      const Color(0xFFFDE8E8),
      const Color(0xFFE0F2FE),
      const Color(0xFFECFDF5),
      const Color(0xFFFEF3C7),
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 26),
      itemCount: kMedifirstEvents.length,
      itemBuilder: (context, idx) {
        final ev = kMedifirstEvents[idx];
        final reg = widget.state.isEventRegistered(ev.id);
        final tint = tints[idx % tints.length];
        final ic = icons[idx % icons.length];

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => widget.state.toggleEventRegistration(ev.id, ev.title),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: reg ? MedifirstColors.brandPrimary : MedifirstColors.borderDefault,
                  width: reg ? 1.6 : 1,
                ),
                boxShadow: const <BoxShadow>[
                  BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 96,
                    height: 98,
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      ic,
                      size: 42,
                      color: idx.isEven ? MedifirstColors.brandCrimson : MedifirstColors.brandPrimary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          ev.title,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, height: 1.22),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'oleh ${ev.organizer}',
                          style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          ev.dateAndPlace,
                          style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted, height: 1.3),
                        ),
                        if (reg) ...<Widget>[
                          const SizedBox(height: 6),
                          const SeverityBadge(label: 'TERDAFTAR ✓', backgroundColor: MedifirstColors.safeGreen),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Tab 2 — Pure White Chat Medico Stream matching `chat_medico.png` (`177:4718`)
  Widget _buildMedicoChatTab(BuildContext context) {
    final msgs = widget.state.medicoMessages;
    final emergMode = widget.state.medicoEmergencyMode;
    final rem = widget.state.medicoQuotaRemaining;
    final isPlus = widget.state.isMember;
    final quotaBlocked = !isPlus && !emergMode && rem <= 0;

    return Column(
      children: <Widget>[
        // Slim Quota & Emergency Mode Control Bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          color: emergMode ? MedifirstColors.emergencySoft : MedifirstColors.neutralCard,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  emergMode
                      ? 'Mode Darurat Anti-Panik · Unlimited'
                      : (isPlus ? 'Medifirst Plus · Unlimited Token' : 'Standar · Sisa $rem/8 pesan hari ini'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: emergMode ? MedifirstColors.brandCrimson : MedifirstColors.brandHover,
                  ),
                ),
              ),
              const Text('Darurat', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              Switch(
                key: const Key('medico_emergency_switch'),
                value: emergMode,
                activeThumbColor: MedifirstColors.brandCrimson,
                onChanged: widget.state.setMedicoEmergencyMode,
              ),
            ],
          ),
        ),

        // Quick Prompt Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
          child: Row(
            children: <String>[
              'Kaki terkilir harus diapakan?',
              'Cara CPR orang dewasa',
              'Pertolongan tersedak',
              'Tanda stroke BE-FAST',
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

        // Pure White Chat Stream with Exact Figma Crimson/Teal Bubbles (newest pinned at bottom)
        Expanded(
          child: ListView.builder(
            reverse: true,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: MedifirstCrimsonButton(
              label: 'Kuota 8 Pesan Habis — Upgrade Medifirst Plus',
              onPressed: () => context.push('/membership'),
            ),
          ),

        MedifirstChatInputBar(
          inputKey: const Key('medico_chat_input'),
          sendKey: const Key('medico_chat_send_btn'),
          controller: _medicoCtrl,
          hintText: emergMode ? 'Jelaskan kondisi korban sekarang...' : 'Tanya Medico...',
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

/// Screen 14 — Konsultasi Dokter Spesialis (Figma Sub-Screen Shell)
class KonsultasiDokterScreen extends StatefulWidget {
  const KonsultasiDokterScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<KonsultasiDokterScreen> createState() => _KonsultasiDokterScreenState();
}

class _KonsultasiDokterScreenState extends State<KonsultasiDokterScreen> {
  String _selectedSpec = 'Semua';

  @override
  Widget build(BuildContext context) {
    final specs = <String>['Semua', 'Saraf', 'Jantung', 'Kulit', 'Umum'];
    final doctors = kMedifirstDoctors.where((d) {
      if (_selectedSpec == 'Semua') return true;
      return d.specialtyLabel.toLowerCase().contains(_selectedSpec.toLowerCase());
    }).toList();

    return MedifirstSubScreenScaffold(
      title: 'Konsultasi Dokter',
      activeNavTab: 2,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const MedifirstGradientText(
            'Konsultasi Dokter',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const MedifirstGradientDivider(height: 3),
          const SizedBox(height: 14),
          MedifirstCard(
            backgroundColor: MedifirstColors.brandSoft,
            borderColor: MedifirstColors.brandSoftBorder,
            child: Text(
              'Lampiran Otomatis: Medical ID (${widget.state.profile.fullName}, Gol. ${widget.state.profile.bloodType}) + Ringkasan Triase AI #2.',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MedifirstColors.brandHover),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: specs
                .map(
                  (s) => ChoiceChip(
                    label: Text(s, style: const TextStyle(fontSize: 12)),
                    selected: _selectedSpec == s,
                    onSelected: (_) => setState(() => _selectedSpec = s),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          for (final doc in doctors)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MedifirstCard(
                backgroundColor: Colors.white,
                borderColor: MedifirstColors.borderDefault,
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: MedifirstColors.brandPrimary,
                      child: Text(
                        doc.name.split(' ').last.substring(0, 1),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(doc.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                          Text(
                            '${doc.specialtyLabel} · ${doc.experienceLabel}',
                            style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textMuted),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            doc.feeLabel,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MedifirstColors.brandPrimary),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MedifirstColors.brandPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      onPressed: () {
                        widget.state.addActivity('Sesi konsultasi dibuka dengan ${doc.name}');
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Ringkasan AI #2 & Medical ID dikirim ke ${doc.name}.')),
                        );
                      },
                      child: const Text('Chat', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
