import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/app_entities.dart';
import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 09 — Edukasi & Tes Kesehatan Hub strictly matching Figma `edukasi.png` (`20:10`):
/// - Pure white canvas (NO AppBar)
/// - Top Sky-Teal `#5FABC6` rounded pill Search Bar with `#246F8A` border & white search icon
/// - 2 Light-Gray `#D9D9D9` pill dropdown filters (`Bagian Tubuh v`, `Urgensi v`)
/// - Section 1: Crimson book icon + Gradient `Edukasi` heading + gradient divider + 3-col circular P3K grid + Crimson `+` (`Lebih Banyak`)
/// - Section 2: Crimson heart-scan icon + Gradient `Tes Kesehatan` heading + gradient divider + 3-col circular AI Test grid + Crimson `+` (`Lebih Banyak`)
class EdukasiHubScreen extends StatefulWidget {
  const EdukasiHubScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<EdukasiHubScreen> createState() => _EdukasiHubScreenState();
}

class _EdukasiHubScreenState extends State<EdukasiHubScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedBodyPart = 'Semua';
  String _selectedUrgency = 'Semua';
  bool _showAllTopics = false;
  bool _showAllTests = false;

  static const List<String> _bodyParts = <String>['Semua', 'Dada', 'Kepala', 'Kulit', 'Ekstremitas', 'Seluruh Tubuh'];
  static const List<String> _urgencies = <String>['Semua', 'Darurat', 'Ringan'];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<EmergencyTopic> _filteredTopics() {
    final q = _searchCtrl.text.trim().toLowerCase();
    return kMedifirstTopics.where((t) {
      final matchQuery = q.isEmpty ||
          t.title.toLowerCase().contains(q) ||
          t.subtitle.toLowerCase().contains(q) ||
          t.bodyPart.toLowerCase().contains(q);
      final matchBody = _selectedBodyPart == 'Semua' || t.bodyPart == _selectedBodyPart;
      final matchUrg = _selectedUrgency == 'Semua' || t.urgency == _selectedUrgency;
      return matchQuery && matchBody && matchUrg;
    }).toList();
  }

  static ({IconData icon, Color bg, Color fg}) _styleForTopic(String id) {
    switch (id) {
      case 'cpr':
        return (icon: Icons.favorite_rounded, bg: const Color(0xFFFDE8E8), fg: MedifirstColors.brandCrimson);
      case 'tersedak':
        return (icon: Icons.air_rounded, bg: const Color(0xFFE0F2FE), fg: MedifirstColors.brandPrimary);
      case 'pingsan':
        return (icon: Icons.accessibility_new_rounded, bg: const Color(0xFFFEF3C7), fg: const Color(0xFFB45309));
      case 'luka_sayat':
        return (icon: Icons.healing_rounded, bg: const Color(0xFFFFE4E6), fg: const Color(0xFFBE123C));
      case 'terkilir':
        return (icon: Icons.directions_walk_rounded, bg: const Color(0xFFE0E7FF), fg: const Color(0xFF3730A3));
      default:
        return (icon: Icons.bolt_rounded, bg: const Color(0xFFFEE2E2), fg: MedifirstColors.brandCrimson);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final filtered = _filteredTopics();
        final visibleTopics = _showAllTopics || _searchCtrl.text.isNotEmpty || _selectedBodyPart != 'Semua' || _selectedUrgency != 'Semua'
            ? filtered
            : filtered.take(5).toList();

        final q = _searchCtrl.text.trim().toLowerCase();
        final allTests = <({String id, String label, String route, IconData icon, Color bg, Color fg})>[
          (
            id: 'dehidrasi',
            label: 'Cek\nDehidrasi',
            route: '/dehidrasi',
            icon: Icons.water_drop_rounded,
            bg: const Color(0xFFE0F2FE),
            fg: MedifirstColors.brandPrimary,
          ),
          (
            id: 'befast',
            label: 'BE-FAST',
            route: '/befast',
            icon: Icons.psychology_alt_rounded,
            bg: const Color(0xFFFDE8E8),
            fg: MedifirstColors.brandCrimson,
          ),
          (
            id: 'abcde',
            label: 'Metode\nABCDE',
            route: '/melanoma',
            icon: Icons.camera_alt_rounded,
            bg: const Color(0xFFFEF3C7),
            fg: const Color(0xFF92400E),
          ),
          (
            id: 'caution',
            label: 'Metode\nCAUTION',
            route: '/caution-quiz',
            icon: Icons.fact_check_rounded,
            bg: const Color(0xFFF3E8FF),
            fg: const Color(0xFF6B21A8),
          ),
          (
            id: 'sepsis',
            label: 'Metode\nSEPSIS',
            route: '/sepsis',
            icon: Icons.monitor_heart_rounded,
            bg: const Color(0xFFE0F2FE),
            fg: const Color(0xFF0F766E),
          ),
          (
            id: 'holistic',
            label: 'Dual-AI\nHolistik',
            route: '/hasil-ai',
            icon: Icons.analytics_rounded,
            bg: const Color(0xFFE7F3F7),
            fg: MedifirstColors.brandPrimary,
          ),
          (
            id: 'smartwatch',
            label: 'Smartwatch\nBLE AI',
            route: '/smartwatch',
            icon: Icons.watch_rounded,
            bg: const Color(0xFFECFDF5),
            fg: MedifirstColors.safeGreen,
          ),
        ].where((t) => q.isEmpty || t.label.toLowerCase().contains(q)).toList();

        final visibleTests = _showAllTests || q.isNotEmpty ? allTests : allTests.take(5).toList();

        return Scaffold(
          backgroundColor: MedifirstColors.bgCanvas,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // 1. Exact Figma Sky-Teal Pill Search Bar (`edukasi.png`)
                  Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: MedifirstColors.brandTealLight,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: MedifirstColors.brandPrimary, width: 1.8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.search_rounded, color: Colors.white, size: 24),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                            cursorColor: Colors.white,
                            decoration: const InputDecoration(
                              hintText: 'Cari edukasi atau tes kesehatan...',
                              hintStyle: TextStyle(color: Color(0xFFE6F6FB), fontSize: 13.5),
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        if (_searchCtrl.text.isNotEmpty)
                          GestureDetector(
                            onTap: () => setState(() => _searchCtrl.clear()),
                            child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 2. Exact Figma Light-Gray Pill Dropdown Filters (`Bagian Tubuh v` | `Urgensi v`)
                  Row(
                    children: <Widget>[
                      _filterPill(
                        label: _selectedBodyPart == 'Semua' ? 'Bagian Tubuh' : _selectedBodyPart,
                        options: _bodyParts,
                        onSelected: (v) => setState(() => _selectedBodyPart = v),
                      ),
                      const SizedBox(width: 10),
                      _filterPill(
                        label: _selectedUrgency == 'Semua' ? 'Urgensi' : _selectedUrgency,
                        options: _urgencies,
                        onSelected: (v) => setState(() => _selectedUrgency = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 3. Exact Figma Section 1 — `Edukasi` + 3-Column Circular Grid
                  Container(
                    key: const Key('seg_edukasi_darurat'),
                    child: const MedifirstSectionHeader(
                      icon: Icons.menu_book_rounded,
                      title: 'Edukasi',
                      subtitle: 'Langkah pertolongan pertama untuk kondisi darurat dan luka ringan.',
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildCircularGrid(
                    items: <Widget>[
                      for (final topic in visibleTopics)
                        _circularTile(
                          key: Key('topic_${topic.id}'),
                          label: topic.title.replaceFirst('Luka Sayat', 'Luka\nSayat'),
                          icon: _styleForTopic(topic.id).icon,
                          bg: _styleForTopic(topic.id).bg,
                          fg: _styleForTopic(topic.id).fg,
                          onTap: () {
                            widget.state.selectTopic(topic.id);
                            context.push('/topik');
                          },
                        ),
                      if (!_showAllTopics && filtered.length > 5)
                        _moreCircleTile(
                          label: 'Lebih\nBanyak',
                          onTap: () => setState(() => _showAllTopics = true),
                        ),
                    ],
                  ),
                  const SizedBox(height: 26),

                  // 4. Exact Figma Section 2 — `Tes Kesehatan` + 3-Column Circular Grid
                  const MedifirstSectionHeader(
                    icon: Icons.center_focus_strong_rounded,
                    title: 'Tes Kesehatan',
                    subtitle: 'Panduan singkat mengenali gejala dan risiko kesehatan.',
                  ),
                  const SizedBox(height: 16),
                  _buildCircularGrid(
                    items: <Widget>[
                      for (final t in visibleTests)
                        _circularTile(
                          key: Key('test_${t.id}'),
                          label: t.label,
                          icon: t.icon,
                          bg: t.bg,
                          fg: t.fg,
                          onTap: () => context.push(t.route),
                        ),
                      if (!_showAllTests && allTests.length > 5)
                        _moreCircleTile(
                          label: 'Lebih\nBanyak',
                          onTap: () => setState(() => _showAllTests = true),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _filterPill({
    required String label,
    required List<String> options,
    required ValueChanged<String> onSelected,
  }) {
    return PopupMenuButton<String>(
      onSelected: onSelected,
      itemBuilder: (_) => options
          .map((o) => PopupMenuItem<String>(value: o, child: Text(o, style: const TextStyle(fontSize: 13))))
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: MedifirstColors.neutralInput,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: MedifirstColors.textPrimary),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: MedifirstColors.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildCircularGrid({required List<Widget> items}) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 14,
      crossAxisSpacing: 10,
      childAspectRatio: 0.78,
      children: items,
    );
  }

  Widget _circularTile({
    Key? key,
    required String label,
    required IconData icon,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(color: fg.withValues(alpha: 0.25), width: 1.5),
            ),
            child: Icon(icon, size: 36, color: fg),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: MedifirstColors.textPrimary,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _moreCircleTile({required String label, required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 78,
            height: 78,
            decoration: const BoxDecoration(
              color: MedifirstColors.brandCrimson,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add_rounded, size: 44, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: MedifirstColors.textPrimary,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Screen 10 — Edukasi Detail, Video, Kuis & Hasil Kuis strictly matching Figma `20:20`, `20:50`, `152:2180`.
class TopicDetailScreen extends StatefulWidget {
  const TopicDetailScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  int _tabIdx = 0; // 0: Materi, 1: Video, 2: Kuis
  int _qIdx = 0;
  bool _quizSubmitted = false;
  DateTime? _quizStartTime;
  final Map<int, int> _answers = <int, int>{};

  EmergencyTopic get _topic => kMedifirstTopics.firstWhere(
        (t) => t.id == widget.state.selectedTopicId,
        orElse: () => kMedifirstTopics.first,
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final topic = _topic;
        final locked = topic.memberExclusive && !widget.state.isMember;

        return MedifirstSubScreenScaffold(
          title: topic.title,
          activeNavTab: 1,
          body: _tabIdx == 2 && !locked
              ? (_quizSubmitted ? _buildQuizResultView(context, topic) : _buildQuizQuestionView(topic))
              : _buildInfoOrVideoView(context, topic, locked),
        );
      },
    );
  }

  Widget _buildInfoOrVideoView(BuildContext context, EmergencyTopic topic, bool locked) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Exact Figma `20:20` Giant Crimson Topic Header
        Text(
          topic.title,
          style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            color: MedifirstColors.brandCrimson,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          topic.subtitle,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: MedifirstColors.brandCrimson,
          ),
        ),
        const SizedBox(height: 14),

        // Compact Materi / Video / Kuis Switch
        Row(
          children: <Widget>[
            _modeTab('Materi', 0),
            const SizedBox(width: 8),
            _modeTab('Video', 1),
            const SizedBox(width: 8),
            _modeTab('Kuis', 2),
          ],
        ),
        const SizedBox(height: 18),

        if (_tabIdx == 0) ...<Widget>[
          for (final step in topic.steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 6, right: 10),
                    child: Icon(Icons.circle, size: 6, color: MedifirstColors.textPrimary),
                  ),
                  Expanded(
                    child: Text(
                      step,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.48,
                        color: MedifirstColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          MedifirstTealPillButton(
            key: const Key('topic_quiz_action_btn'),
            label: locked ? 'Buka Video & Kuis (Medifirst Plus)' : 'Kerjakan Kuis Interaktif',
            icon: locked ? Icons.lock_outline_rounded : Icons.quiz_outlined,
            onPressed: () {
              if (locked) {
                context.push('/membership');
              } else {
                setState(() {
                  _tabIdx = 2;
                  _qIdx = 0;
                  _quizSubmitted = false;
                  _quizStartTime = DateTime.now();
                  _answers.clear();
                  for (int i = 0; i < topic.quizQuestions.length; i++) {
                    _answers[i] = topic.quizQuestions[i].correctIndex;
                  }
                });
              }
            },
          ),
        ] else ...<Widget>[
          if (locked)
            _buildUpgradeLockCard(context)
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MedifirstColors.darkSurface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    height: 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: MedifirstColors.brandPrimary.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 58),
                        const SizedBox(height: 6),
                        Text(
                          'Video Demonstrasi · ${topic.durationLabel}',
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${topic.title} — Panduan Resmi PMI & AHA',
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  /// Exact Figma `20:50` Quiz Question View (`Soal N`, question, gradient progress bar, Sky-Teal option pills, `Lanjut`)
  Widget _buildQuizQuestionView(EmergencyTopic topic) {
    final questions = topic.quizQuestions;
    final q = questions[_qIdx.clamp(0, questions.length - 1)];
    final selected = _answers[_qIdx];
    final isLast = _qIdx >= questions.length - 1;
    final progress = (_qIdx + 1) / questions.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Center(
          child: Text(
            'Soal ${_qIdx + 1}',
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: MedifirstColors.brandCrimson,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          q.question,
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w500,
            color: MedifirstColors.textPrimary,
            height: 1.42,
          ),
        ),
        const SizedBox(height: 18),
        MedifirstGradientProgressBar(progress: progress, height: 6.5),
        const SizedBox(height: 28),
        for (int i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => _answers[_qIdx] = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                decoration: BoxDecoration(
                  color: selected == i ? MedifirstColors.brandPrimary : MedifirstColors.brandTealLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected == i ? MedifirstColors.brandHover : Colors.transparent,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  q.options[i],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        Center(
          child: SizedBox(
            width: 196,
            child: MedifirstTealPillButton(
              key: const Key('submit_quiz_btn'),
              label: isLast ? 'Selesai' : 'Lanjut',
              onPressed: () {
                if (!isLast) {
                  setState(() => _qIdx += 1);
                } else {
                  int correct = 0;
                  for (int i = 0; i < questions.length; i++) {
                    if (_answers[i] == questions[i].correctIndex) correct += 1;
                  }
                  final pct = ((correct / questions.length) * 100).round();
                  widget.state.recordEduHistory(topicTitle: topic.title, accuracyPct: pct);
                  setState(() => _quizSubmitted = true);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  /// Exact Figma `152:2180` Quiz Result View (`Hasil`, Large Mascot, `Akurasi` gradient bar + teal `%` pill,
  /// `Statistika Performa` gray box, `Coba Lagi` dark teal pill, `Oke!` gray pill)
  Widget _buildQuizResultView(BuildContext context, EmergencyTopic topic) {
    final questions = topic.quizQuestions;
    int correct = 0;
    for (int i = 0; i < questions.length; i++) {
      if (_answers[i] == questions[i].correctIndex) correct += 1;
    }
    final wrong = questions.length - correct;
    final pct = questions.isEmpty ? 100 : ((correct / questions.length) * 100).round();
    final elapsedSec = _quizStartTime == null
        ? 8
        : DateTime.now().difference(_quizStartTime!).inSeconds.clamp(1, 300);
    final secPerQ = (elapsedSec / (questions.isEmpty ? 1 : questions.length)).ceil();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        const Text(
          'Hasil',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: MedifirstColors.brandCrimson,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 152,
          height: 152,
          child: Image.asset('assets/medifirst_icon.png', fit: BoxFit.contain),
        ),
        const SizedBox(height: 22),

        const Align(
          alignment: Alignment.centerLeft,
          child: Text('Akurasi', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 8),
        MedifirstGradientProgressBar(progress: pct / 100.0, height: 14),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: MedifirstColors.brandPrimary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$pct%',
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Exact Figma `Statistika Performa` Gray Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          decoration: BoxDecoration(
            color: MedifirstColors.neutralCard,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text('Statistika Performa', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: <Widget>[
                  _statItem(Icons.check_rounded, '$correct', 'Benar'),
                  _statItem(Icons.block_rounded, '$wrong', 'Salah'),
                  _statItem(Icons.timer_outlined, '${secPerQ}s', 'Waktu per-soal'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        SizedBox(
          width: 196,
          child: MedifirstTealPillButton(
            label: 'Coba Lagi',
            darkTeal: true,
            pillShape: true,
            onPressed: () => setState(() {
              _qIdx = 0;
              _quizSubmitted = false;
              _quizStartTime = DateTime.now();
            }),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: 196,
          child: MedifirstNeutralButton(
            label: 'Oke!',
            textColor: MedifirstColors.textMuted,
            pillShape: true,
            onPressed: () => context.pop(),
          ),
        ),
      ],
    );
  }

  Widget _statItem(IconData icon, String value, String label) {
    return Column(
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 28, color: MedifirstColors.textPrimary),
            const SizedBox(width: 4),
            Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10.5, color: MedifirstColors.textSecondary)),
      ],
    );
  }

  Widget _modeTab(String label, int idx) {
    final active = _tabIdx == idx;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() {
          _tabIdx = idx;
          if (idx == 2) {
            _qIdx = 0;
            _quizSubmitted = false;
            _quizStartTime = DateTime.now();
            for (int i = 0; i < _topic.quizQuestions.length; i++) {
              _answers[i] = _topic.quizQuestions[i].correctIndex;
            }
          }
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? MedifirstColors.brandCrimson : MedifirstColors.neutralCard,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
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
          const Icon(Icons.lock_outline_rounded, size: 42, color: MedifirstColors.brandCrimson),
          const SizedBox(height: 8),
          const Text('Fitur Eksklusif Medifirst Plus', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text(
            'Upgrade ke Medifirst Plus (Rp 29.999/bulan) untuk akses penuh video & kuis interaktif.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: MedifirstColors.textSecondary),
          ),
          const SizedBox(height: 14),
          MedifirstTealPillButton(
            label: 'Lihat Medifirst Plus',
            darkTeal: true,
            onPressed: () => context.push('/membership'),
          ),
        ],
      ),
    );
  }
}
