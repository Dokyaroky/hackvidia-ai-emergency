import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 18 — C.A.U.T.I.O.N. Cancer Warning Signs Screening & Interactive 7-Question Quiz
class CancerCautionQuizScreen extends StatefulWidget {
  const CancerCautionQuizScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<CancerCautionQuizScreen> createState() => _CancerCautionQuizScreenState();
}

class _CancerCautionQuizScreenState extends State<CancerCautionQuizScreen> {
  bool _loadingCatalog = true;
  bool _submitting = false;
  bool _knowledgeTab = false;
  String? _error;

  List<Map<String, dynamic>> _screeningItems = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _knowledgeQuestions = <Map<String, dynamic>>[];

  // Screening answers: code ('C'..'N') -> 0 (Tidak), 1 (Baru <2 mgg), 2 (Menetap >=2 mgg)
  final Map<String, int> _screeningResponses = <String, int>{
    'C': 0,
    'A': 0,
    'U': 0,
    'T': 0,
    'I': 0,
    'O': 0,
    'N': 0,
  };
  bool _familyCancerHistory = false;
  Map<String, dynamic>? _screeningResult;

  // Knowledge quiz answers: questionId -> selected option index
  final Map<String, int> _knowledgeAnswers = <String, int>{};
  Map<String, dynamic>? _knowledgeResult;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _loadingCatalog = true;
      _error = null;
    });
    try {
      final data = await widget.state.repository.apiService.fetchCautionQuizCatalog();
      if (!mounted) return;
      setState(() {
        _screeningItems = (data['screening_items'] as List<dynamic>? ?? <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .toList();
        _knowledgeQuestions = (data['knowledge_questions'] as List<dynamic>? ?? <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .toList();
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat kuis C.A.U.T.I.O.N.: $e');
    } finally {
      if (mounted) setState(() => _loadingCatalog = false);
    }
  }

  Future<void> _submitScreening() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final res = await widget.state.repository.apiService.evaluateCautionQuiz(
        mode: 'screening',
        responses: _screeningResponses,
        age: widget.state.profile.age,
        familyCancerHistory: _familyCancerHistory,
      );
      final flaggedCount = (res['flagged_count'] as num?)?.toInt() ?? 0;
      await widget.state.addActivity(
        'Skrining Gejala Kanker C.A.U.T.I.O.N. ($flaggedCount/7 tanda dilaporkan)',
      );
      if (mounted) setState(() => _screeningResult = res);
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal mengevaluasi skrining: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _submitKnowledgeQuiz() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final res = await widget.state.repository.apiService.evaluateCautionQuiz(
        mode: 'knowledge',
        responses: _knowledgeAnswers,
      );
      final pct = (res['score_pct'] as num?)?.toInt() ?? 0;
      await widget.state.addActivity('Kuis Pengetahuan Kanker C.A.U.T.I.O.N. · Skor $pct%');
      if (mounted) setState(() => _knowledgeResult = res);
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memeriksa jawaban kuis: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MedifirstSubScreenScaffold(
      title: 'Metode CAUTION',
      activeNavTab: 1,
      scrollable: !_loadingCatalog,
      body: _loadingCatalog
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Metode CAUTION',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: MedifirstColors.brandCrimson,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Kenali 7 Tanda Bahaya Kanker (ACS)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: MedifirstColors.brandCrimson),
                ),
                const SizedBox(height: 10),
                const MedifirstGradientDivider(height: 5.5),
                const SizedBox(height: 14),

                // Intro Banner
                const MedifirstCard(
                  backgroundColor: MedifirstColors.neutralCard,
                  borderColor: MedifirstColors.borderDefault,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Kenali 7 Tanda Bahaya Kanker (C.A.U.T.I.O.N.)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: MedifirstColors.brandHover,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Acuan American Cancer Society: evaluasi gejala dini pribadi dan uji pemahaman tanda bahaya kanker melalui kuis interaktif.',
                        style: TextStyle(fontSize: 11.5, color: MedifirstColors.textSecondary, height: 1.35),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 2-Mode Segmented Toggle
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: MedifirstColors.neutralCard,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _ModeTab(
                          key: const Key('caution_tab_screening'),
                          label: 'Skrining Gejala (7)',
                            selected: !_knowledgeTab,
                            onTap: () => setState(() => _knowledgeTab = false),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _ModeTab(
                            key: const Key('caution_tab_knowledge'),
                            label: 'Kuis Pemahaman (7)',
                            selected: _knowledgeTab,
                            onTap: () => setState(() => _knowledgeTab = true),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (_error != null) ...<Widget>[
                    MedifirstCard(
                      backgroundColor: MedifirstColors.emergencySoft,
                      borderColor: MedifirstColors.emergencyBorder,
                      child: Text(
                        _error!,
                        style: const TextStyle(fontSize: 12, color: MedifirstColors.emergencyDarkText),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (!_knowledgeTab)
                    _buildScreeningTab(context)
                  else
                    _buildKnowledgeQuizTab(context),

                  const SizedBox(height: 12),
                  const SafetyDisclaimerText(),
                ],
              ),
    );
  }

  Widget _buildScreeningTab(BuildContext context) {
    final res = _screeningResult;
    final triage = res?['triage_level'] as String? ?? '';
    final isHigh = triage == 'HIGH_PRIORITY_ONCOLOGY_SCREENING';
    final isMod = triage == 'MODERATE_DOCTOR_CHECK';
    final details = (res?['flagged_details'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        <Map<String, dynamic>>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final item in _screeningItems) ...<Widget>[
          _buildScreeningItemCard(item),
          const SizedBox(height: 8),
        ],
        MedifirstCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: CheckboxListTile(
            key: const Key('caution_family_history_cb'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            value: _familyCancerHistory,
            onChanged: (v) => setState(() => _familyCancerHistory = v ?? false),
            title: const Text(
              'Ada riwayat kanker pada keluarga dekat (orang tua / saudara kandung)',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            key: const Key('caution_submit_screening_btn'),
            onPressed: _submitting ? null : _submitScreening,
            icon: _submitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.fact_check_rounded),
            label: Text(_submitting ? 'Mengevaluasi...' : 'Analisis Hasil Skrining C.A.U.T.I.O.N.'),
          ),
        ),

        if (res != null) ...<Widget>[
          const SizedBox(height: 16),
          MedifirstCard(
            key: const Key('caution_screening_result_card'),
            backgroundColor: isHigh
                ? MedifirstColors.emergencySoft
                : isMod
                    ? MedifirstColors.warningSoft
                    : MedifirstColors.safeSoft,
            borderColor: isHigh
                ? MedifirstColors.emergencyRed
                : isMod
                    ? MedifirstColors.warningAmber
                    : MedifirstColors.safeGreen,
            borderWidth: 1.6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    SeverityBadge(
                      label: 'SKOR GEJALA: ${res['symptom_score']}/100',
                      backgroundColor: isHigh
                          ? MedifirstColors.emergencyRed
                          : isMod
                              ? MedifirstColors.warningAmber
                              : MedifirstColors.safeGreen,
                    ),
                    Text(
                      '${res['flagged_count']}/7 Tanda',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  (res['headline'] as String?) ?? '',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: isHigh
                        ? MedifirstColors.emergencyDarkText
                        : isMod
                            ? MedifirstColors.warningAmber
                            : MedifirstColors.safeGreen,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  (res['recommended_action'] as String?) ?? '',
                  style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary, height: 1.4),
                ),
              ],
            ),
          ),

          if (res['recommend_melanoma_scan'] == true) ...<Widget>[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('caution_to_melanoma_btn'),
                style: ElevatedButton.styleFrom(backgroundColor: MedifirstColors.emergencyRed),
                onPressed: () => context.push('/melanoma'),
                icon: const Icon(Icons.camera_alt_rounded),
                label: const Text('Huruf O Terdeteksi → Cek Kamera Melanoma ABCDE'),
              ),
            ),
          ],

          for (final d in details) ...<Widget>[
            const SizedBox(height: 8),
            MedifirstCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '${d['code']} — ${d['title']}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Rujukan: ${d['specialist']}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: MedifirstColors.brandPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    (d['guidance'] as String?) ?? '',
                    style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/konsultasi'),
              icon: const Icon(Icons.medical_services_outlined),
              label: const Text('Jadwalkan Konsultasi Dokter Spesialis →'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildScreeningItemCard(Map<String, dynamic> item) {
    final code = (item['code'] as String?) ?? '';
    final level = _screeningResponses[code] ?? 0;
    return MedifirstCard(
      backgroundColor: level == 2
          ? MedifirstColors.emergencySoft
          : level == 1
              ? MedifirstColors.warningSoft
              : MedifirstColors.bgSurface,
      borderColor: level == 2
          ? MedifirstColors.emergencyBorder
          : level == 1
              ? MedifirstColors.warningBorder
              : MedifirstColors.borderDefault,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 15,
                backgroundColor: level == 2
                    ? MedifirstColors.emergencyRed
                    : level == 1
                        ? MedifirstColors.warningAmber
                        : MedifirstColors.brandPrimary,
                child: Text(
                  code,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      (item['title'] as String?) ?? '',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      (item['acronym'] as String?) ?? '',
                      style: const TextStyle(fontSize: 10.5, color: MedifirstColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            (item['question'] as String?) ?? '',
            style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary, height: 1.35),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              ChoiceChip(
                key: Key('caution_${code}_0'),
                label: const Text('Tidak Ada', style: TextStyle(fontSize: 11)),
                selected: level == 0,
                onSelected: (_) => setState(() => _screeningResponses[code] = 0),
              ),
              ChoiceChip(
                key: Key('caution_${code}_1'),
                label: const Text('Baru (<2 Mgg)', style: TextStyle(fontSize: 11)),
                selected: level == 1,
                onSelected: (_) => setState(() => _screeningResponses[code] = 1),
              ),
              ChoiceChip(
                key: Key('caution_${code}_2'),
                label: const Text('Menetap (≥2 Mgg)', style: TextStyle(fontSize: 11)),
                selected: level == 2,
                selectedColor: MedifirstColors.emergencySoft,
                onSelected: (_) => setState(() => _screeningResponses[code] = 2),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKnowledgeQuizTab(BuildContext context) {
    final res = _knowledgeResult;
    final breakdown = (res?['breakdown'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        <Map<String, dynamic>>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            const Text(
              'Uji Pemahaman C.A.U.T.I.O.N.',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
            ),
            SeverityBadge(
              label: '${_knowledgeAnswers.length}/${_knowledgeQuestions.length} Terjawab',
              backgroundColor: MedifirstColors.brandPrimary,
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (int idx = 0; idx < _knowledgeQuestions.length; idx++) ...<Widget>[
          _buildKnowledgeQuestionCard(idx, _knowledgeQuestions[idx]),
          const SizedBox(height: 10),
        ],
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            key: const Key('caution_submit_knowledge_btn'),
            onPressed: _submitting ? null : _submitKnowledgeQuiz,
            icon: const Icon(Icons.school_rounded),
            label: Text(_submitting ? 'Memeriksa...' : 'Submit Jawaban Kuis C.A.U.T.I.O.N.'),
          ),
        ),

        if (res != null) ...<Widget>[
          const SizedBox(height: 16),
          MedifirstCard(
            key: const Key('caution_knowledge_result_card'),
            backgroundColor: ((res['score_pct'] as num?) ?? 0) >= 70
                ? MedifirstColors.safeSoft
                : MedifirstColors.warningSoft,
            borderColor: ((res['score_pct'] as num?) ?? 0) >= 70
                ? MedifirstColors.safeGreen
                : MedifirstColors.warningAmber,
            borderWidth: 1.6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Skor Kuis Anda: ${res['score_pct']}% (${res['correct_count']}/${res['total_questions']} Benar)',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  (res['badge'] as String?) ?? '',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: MedifirstColors.brandHover,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (final b in breakdown)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MedifirstCard(
                backgroundColor: (b['is_correct'] == true)
                    ? MedifirstColors.safeSoft
                    : MedifirstColors.emergencySoft,
                borderColor: (b['is_correct'] == true)
                    ? MedifirstColors.safeBorder
                    : MedifirstColors.emergencyBorder,
                padding: const EdgeInsets.all(11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${b['is_correct'] == true ? "✓" : "✕"} Huruf ${b['code']} — ${b['correct_option']}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: (b['is_correct'] == true)
                            ? MedifirstColors.safeGreen
                            : MedifirstColors.emergencyDarkText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      (b['explanation'] as String?) ?? '',
                      style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildKnowledgeQuestionCard(int idx, Map<String, dynamic> q) {
    final qid = (q['id'] as String?) ?? 'q_$idx';
    final code = (q['code'] as String?) ?? '';
    final options = (q['options'] as List<dynamic>? ?? <dynamic>[]).map((e) => e.toString()).toList();
    final selected = _knowledgeAnswers[qid];

    return MedifirstCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '${idx + 1}. [$code] ${q['question']}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          RadioGroup<int>(
            groupValue: selected,
            onChanged: (v) {
              if (v != null) setState(() => _knowledgeAnswers[qid] = v);
            },
            child: Column(
              children: <Widget>[
                for (int i = 0; i < options.length; i++)
                  RadioListTile<int>(
                    key: Key('know_${qid}_$i'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: i,
                    title: Text(options[i], style: const TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? MedifirstColors.brandPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : MedifirstColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
