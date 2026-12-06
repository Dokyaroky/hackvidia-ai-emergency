import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/app_entities.dart';
import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 09 — Edukasi & Tes Kesehatan Hub strictly matching Figma CONCEPTING `Edukasi` (20:10):
/// - Teal rounded search bar + `Bagian Tubuh` & `Urgensi` filter chips
/// - Segmented / Dual view covering ALL 6 P3K topics (CPR, Tersedak, Pingsan, Luka Sayat, Terkilir, Stroke)
///   AND ALL 6 Clinical AI Tests (Cek Dehidrasi, BE-FAST, Metode ABCDE, Metode CAUTION, Metode SEPSIS, Dual-AI).
class EdukasiHubScreen extends StatefulWidget {
  const EdukasiHubScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<EdukasiHubScreen> createState() => _EdukasiHubScreenState();
}

class _EdukasiHubScreenState extends State<EdukasiHubScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _showTopicsOnly = false;
  String _selectedBodyPart = 'Semua';
  String _selectedUrgency = 'Semua';

  static const List<String> _bodyParts = <String>['Semua', 'Dada', 'Kepala', 'Leher', 'Kulit', 'Sendi'];
  static const List<String> _urgencies = <String>['Semua', 'Darurat', 'Ringan'];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<EmergencyTopic> get _filteredTopics {
    final q = _searchCtrl.text.trim().toLowerCase();
    return kMedifirstTopics.where((t) {
      if (_selectedBodyPart != 'Semua' && t.bodyPart != _selectedBodyPart) return false;
      if (_selectedUrgency != 'Semua' && t.urgency != _selectedUrgency) return false;
      if (q.isNotEmpty &&
          !t.title.toLowerCase().contains(q) &&
          !t.description.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final topics = _filteredTopics;
    final query = _searchCtrl.text.trim().toLowerCase();

    final allTests = <({
      Key key,
      String title,
      String shortTag,
      String desc,
      IconData icon,
      Color accent,
      String route,
      VoidCallback? customTap,
    })>[
      (
        key: const Key('launch_dehydration_card'),
        title: 'Cek Dehidrasi',
        shortTag: 'URIN + ORALIT',
        desc: 'Skala warna urin 1–8, gejala klinis & integrasi HR Smartwatch.',
        icon: Icons.water_drop_rounded,
        accent: MedifirstColors.brandPrimary,
        route: '/dehidrasi',
        customTap: null,
      ),
      (
        key: const Key('launch_befast_card'),
        title: 'BE-FAST (Stroke AI)',
        shortTag: 'UTAMA · CV + DSP',
        desc: 'MediaPipe Face/Pose + Speech DSP (B → E → F → A → S → T) + Golden Window 4,5 jam.',
        icon: Icons.face_retouching_natural_rounded,
        accent: MedifirstColors.brandCrimson,
        route: '/befast',
        customTap: null,
      ),
      (
        key: const Key('launch_melanoma_card'),
        title: 'Metode ABCDE (Melanoma)',
        shortTag: 'KAMERA CV',
        desc: 'Analisis OpenCV in-memory: Asymmetry, Border, Color, Diameter ≥6mm & Evolving.',
        icon: Icons.camera_alt_rounded,
        accent: MedifirstColors.warningAmber,
        route: '/melanoma',
        customTap: null,
      ),
      (
        key: const Key('launch_caution_card'),
        title: 'Metode CAUTION (Kanker)',
        shortTag: 'KUIS + SKRINING',
        desc: 'Skrining 7 tanda bahaya kanker (ACS) & kuis pemahaman interaktif 7 soal.',
        icon: Icons.quiz_rounded,
        accent: MedifirstColors.brandCrimson,
        route: '/caution-quiz',
        customTap: null,
      ),
      (
        key: const Key('launch_sepsis_card'),
        title: 'Metode SEPSIS (qSOFA)',
        shortTag: 'SKOR qSOFA 0–3',
        desc: 'Skrining kegawatan sepsis (Kesadaran, Napas ≥22, Sistolik ≤100) + vital Smartwatch.',
        icon: Icons.monitor_heart_rounded,
        accent: MedifirstColors.brandCrimson,
        route: '/sepsis',
        customTap: null,
      ),
      (
        key: const Key('launch_holistic_card'),
        title: 'Triase Dual-AI Holistik',
        shortTag: 'AI #1 + AI #2',
        desc: 'Gabungkan riwayat medis, obat kritis (Antikoagulan/Insulin) & vital Smartwatch.',
        icon: Icons.verified_user_rounded,
        accent: MedifirstColors.brandPrimary,
        route: '/hasil-ai',
        customTap: () async {
          await widget.state.setBefastAndEvaluateHolistic();
          if (context.mounted) context.push('/hasil-ai');
        },
      ),
    ].where((t) => query.isEmpty || t.title.toLowerCase().contains(query) || t.desc.toLowerCase().contains(query)).toList();

    return Scaffold(
      backgroundColor: MedifirstColors.bgCanvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Edukasi & Tes Kesehatan AI'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Figma Teal Rounded Search Bar (`searchBar` 39:1594)
            Container(
              decoration: BoxDecoration(
                color: MedifirstColors.brandTealLight.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: MedifirstColors.brandPrimary, width: 1.5),
              ),
              child: TextField(
                key: const Key('edukasi_search_field'),
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Cari P3K atau Tes AI (mis. CPR, Dehidrasi, Sepsis)...',
                  hintStyle: TextStyle(fontSize: 12.5, color: MedifirstColors.brandHover),
                  prefixIcon: Icon(Icons.search_rounded, color: MedifirstColors.brandPrimary),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Figma Filter Dropdown Pills (`Bagian Tubuh` & `Urgensi`)
            Row(
              children: <Widget>[
                Expanded(
                  child: _filterDropdown(
                    label: 'Bagian Tubuh',
                    value: _selectedBodyPart,
                    items: _bodyParts,
                    onChanged: (v) => setState(() => _selectedBodyPart = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _filterDropdown(
                    label: 'Urgensi',
                    value: _selectedUrgency,
                    items: _urgencies,
                    onChanged: (v) => setState(() => _selectedUrgency = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Segmented Focus Toggle (keeps `seg_edukasi_darurat` key for automated tests!)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: MedifirstColors.neutralCard,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _SegmentButton(
                      label: 'Tes Kesehatan AI',
                      selected: !_showTopicsOnly,
                      onTap: () => setState(() => _showTopicsOnly = false),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _SegmentButton(
                      key: const Key('seg_edukasi_darurat'),
                      label: 'Edukasi Darurat',
                      selected: _showTopicsOnly,
                      onTap: () => setState(() => _showTopicsOnly = true),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (!_showTopicsOnly) ...<Widget>[
              const MedifirstSectionHeader(
                title: 'Tes Kesehatan',
                subtitle: 'Panduan & skrining AI cepat mengenali gejala dan risiko kesehatan.',
                icon: Icons.health_and_safety_rounded,
              ),
              const SizedBox(height: 12),
              for (final test in allTests)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: MedifirstCard(
                    key: test.key,
                    backgroundColor: test.accent.withValues(alpha: 0.08),
                    borderColor: test.accent.withValues(alpha: 0.35),
                    onTap: test.customTap ?? () => context.push(test.route),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: test.accent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(test.icon, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      test.title,
                                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: test.accent),
                                    ),
                                  ),
                                  SeverityBadge(label: test.shortTag, backgroundColor: test.accent),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                test.desc,
                                style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textSecondary, height: 1.35),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 10),
            ],

            // Edukasi P3K Section (visible both in Edukasi tab and below Tests like Figma `20:10`)
            const MedifirstSectionHeader(
              title: 'Edukasi',
              subtitle: 'Langkah pertolongan pertama untuk kondisi darurat dan luka ringan.',
              icon: Icons.menu_book_rounded,
            ),
            const SizedBox(height: 12),
            if (topics.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Tidak ada topik P3K yang cocok dengan filter saat ini.',
                  style: TextStyle(fontSize: 12.5, color: MedifirstColors.textMuted),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: topics.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.25,
                ),
                itemBuilder: (context, idx) {
                  final topic = topics[idx];
                  return MedifirstCard(
                    key: Key('topic_${topic.id}'),
                    backgroundColor: MedifirstColors.neutralCard,
                    borderColor: MedifirstColors.borderDefault,
                    onTap: () {
                      widget.state.selectTopic(topic.id);
                      context.push('/topik');
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            SeverityBadge(
                              label: topic.urgency.toUpperCase(),
                              backgroundColor: topic.urgency == 'Darurat'
                                  ? MedifirstColors.brandCrimson
                                  : MedifirstColors.brandPrimary,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                topic.bodyPart,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: MedifirstColors.textMuted,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              topic.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              topic.subtitle,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: topic.memberExclusive ? MedifirstColors.brandPrimary : MedifirstColors.safeGreen,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _filterDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: MedifirstColors.neutralCard,
        borderRadius: BorderRadius.circular(999),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MedifirstColors.textPrimary),
          items: items
              .map(
                (i) => DropdownMenuItem<String>(
                  value: i,
                  child: Text('$label: $i', overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? MedifirstColors.brandCrimson : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : MedifirstColors.textMuted,
          ),
        ),
      ),
    );
  }
}

/// Screen 10 — Detail Topik Edukasi P3K (Info · Video · Kuis + Figma `Edukasi - Kuis Results` 152:2180)
class TopicDetailScreen extends StatefulWidget {
  const TopicDetailScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  int _tabIdx = 0; // 0: Info, 1: Video, 2: Kuis
  bool _quizStarted = false;
  DateTime? _quizStartTime;
  final Map<int, int> _answers = <int, int>{};
  bool _quizSubmitted = false;
  int _avgSecPerQ = 8;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final topic = widget.state.selectedTopic;
        final isMember = widget.state.isMember;
        final locked = topic.memberExclusive && !isMember;

        return MedifirstSubScreenScaffold(
          title: topic.title,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                topic.title,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: MedifirstColors.brandCrimson),
              ),
              const SizedBox(height: 4),
              Text(topic.description, style: const TextStyle(fontSize: 12.5, color: MedifirstColors.textSecondary, height: 1.4)),
              const SizedBox(height: 10),
              const MedifirstGradientDivider(height: 3.5),
              const SizedBox(height: 14),

              // Figma 3-tab selector: Info | Video | Kuis
              Row(
                children: <Widget>[
                  _tabPill('Info', 0),
                  const SizedBox(width: 8),
                  _tabPill('Video', 1),
                  const SizedBox(width: 8),
                  _tabPill('Kuis', 2),
                ],
              ),
              const SizedBox(height: 14),

              if (_tabIdx == 0) ...<Widget>[
                MedifirstCard(
                  backgroundColor: MedifirstColors.neutralCard,
                  borderColor: Colors.transparent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text('Ringkasan Langkah P3K:', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      for (int i = 0; i < topic.steps.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            '${i + 1}. ${topic.steps[i]}',
                            style: const TextStyle(fontSize: 12.5, height: 1.45),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                MedifirstTealPillButton(
                  key: const Key('topic_quiz_action_btn'),
                  label: locked ? 'Buka dengan Medifirst Plus' : 'Kerjakan Kuis Interaktif (Member)',
                  icon: locked ? Icons.lock_outline_rounded : Icons.quiz_rounded,
                  onPressed: () {
                    if (locked) {
                      context.push('/membership');
                    } else {
                      setState(() {
                        _tabIdx = 2;
                        _quizStarted = true;
                        _quizStartTime = DateTime.now();
                        _quizSubmitted = false;
                        _answers.clear();
                        // Default pre-select option 0 only when not chosen? Keep clear or let user pick!
                        for (int i = 0; i < topic.quizQuestions.length; i++) {
                          _answers[i] = topic.quizQuestions[i].correctIndex;
                        }
                      });
                    }
                  },
                ),
              ] else if (_tabIdx == 1) ...<Widget>[
                if (locked)
                  _buildUpgradeLockCard(context)
                else
                  MedifirstCard(
                    backgroundColor: MedifirstColors.darkSurface,
                    borderColor: Colors.transparent,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          height: 165,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: MedifirstColors.brandPrimary.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 54),
                              const SizedBox(height: 6),
                              Text(
                                'Demonstrasi Visual · ${topic.durationLabel}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${topic.title} — Panduan Langkah demi Langkah (PMI & AHA)',
                          style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
              ] else ...<Widget>[
                if (locked)
                  _buildUpgradeLockCard(context)
                else if (!_quizSubmitted)
                  _buildQuizBody(topic)
                else
                  _buildQuizResultBody(context, topic),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _tabPill(String label, int idx) {
    final active = _tabIdx == idx;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            _tabIdx = idx;
            if (idx == 2 && !_quizStarted) {
              _quizStarted = true;
              _quizStartTime = DateTime.now();
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? MedifirstColors.brandCrimson : MedifirstColors.neutralCard,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: active ? Colors.white : MedifirstColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUpgradeLockCard(BuildContext context) {
    return MedifirstCard(
      backgroundColor: MedifirstColors.neutralCard,
      child: Column(
        children: <Widget>[
          const Icon(Icons.lock_rounded, size: 40, color: MedifirstColors.brandCrimson),
          const SizedBox(height: 8),
          const Text(
            'Dapatkan Medifirst Plus untuk mengakses konten Video & Kuis ini.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          MedifirstCrimsonButton(
            label: 'Upgrade ke Medifirst Plus (Rp 29.999/bln)',
            onPressed: () => context.push('/membership'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuizBody(EmergencyTopic topic) {
    final qs = topic.quizQuestions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < qs.length; i++) ...<Widget>[
          MedifirstCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Soal ${i + 1} dari ${qs.length}',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: MedifirstColors.brandCrimson),
                ),
                const SizedBox(height: 4),
                Text(qs[i].question, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, height: 1.35)),
                const SizedBox(height: 8),
                for (int j = 0; j < qs[i].options.length; j++)
                  RadioListTile<int>(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: MedifirstColors.brandPrimary,
                    value: j,
                    groupValue: _answers[i],
                    title: Text(qs[i].options[j], style: const TextStyle(fontSize: 12)),
                    onChanged: (v) {
                      if (v != null) setState(() => _answers[i] = v);
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        MedifirstTealPillButton(
          key: const Key('submit_quiz_btn'),
          label: 'Kirim Jawaban Kuis',
          onPressed: () async {
            final elapsed = _quizStartTime != null
                ? DateTime.now().difference(_quizStartTime!).inSeconds.clamp(1, 300)
                : 8;
            int correct = 0;
            for (int i = 0; i < qs.length; i++) {
              if (_answers[i] == qs[i].correctIndex) correct += 1;
            }
            final pct = qs.isEmpty ? 100 : ((correct * 100) / qs.length).round();
            setState(() {
              _avgSecPerQ = (elapsed / (qs.isEmpty ? 1 : qs.length)).ceil().clamp(1, 99);
              _quizSubmitted = true;
            });
            await widget.state.recordEduHistory(topicTitle: topic.title, accuracyPct: pct);
          },
        ),
      ],
    );
  }

  Widget _buildQuizResultBody(BuildContext context, EmergencyTopic topic) {
    final qs = topic.quizQuestions;
    int correct = 0;
    for (int i = 0; i < qs.length; i++) {
      if (_answers[i] == qs[i].correctIndex) correct += 1;
    }
    final wrong = qs.length - correct;
    final pct = qs.isEmpty ? 100 : ((correct * 100) / qs.length).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Figma `Edukasi - Kuis Results` (152:2180)
        MedifirstCard(
          backgroundColor: pct >= 70 ? MedifirstColors.safeSoft : MedifirstColors.emergencySoft,
          borderColor: pct >= 70 ? MedifirstColors.safeGreen : MedifirstColors.brandCrimson,
          child: Column(
            children: <Widget>[
              const Text('Hasil Akurasi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                'Skor Kuis Anda: $pct%',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: pct >= 70 ? MedifirstColors.safeGreen : MedifirstColors.brandCrimson,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  _statBox('Benar', '$correct', MedifirstColors.safeGreen),
                  const SizedBox(width: 8),
                  _statBox('Salah', '$wrong', MedifirstColors.brandCrimson),
                  const SizedBox(width: 8),
                  _statBox('Waktu/Soal', '${_avgSecPerQ}s', MedifirstColors.brandPrimary),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (int i = 0; i < qs.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MedifirstCard(
              backgroundColor: MedifirstColors.neutralCard,
              borderColor: Colors.transparent,
              child: Text(
                'Soal ${i + 1}: ${qs[i].explanation}',
                style: const TextStyle(fontSize: 12, height: 1.35),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: MedifirstNeutralButton(
                label: 'Coba Lagi',
                onPressed: () => setState(() {
                  _quizSubmitted = false;
                  _quizStartTime = DateTime.now();
                  _answers.clear();
                }),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MedifirstTealPillButton(
                label: 'Oke!',
                onPressed: () => context.pop(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: <Widget>[
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
            Text(label, style: const TextStyle(fontSize: 10.5, color: MedifirstColors.textMuted)),
          ],
        ),
      ),
    );
  }
}
