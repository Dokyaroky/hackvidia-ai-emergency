import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/app_entities.dart';
import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 09 — Edukasi Hub (Segmented: Tes Kesehatan AI vs Edukasi Darurat P3K)
class EdukasiHubScreen extends StatefulWidget {
  const EdukasiHubScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<EdukasiHubScreen> createState() => _EdukasiHubScreenState();
}

class _EdukasiHubScreenState extends State<EdukasiHubScreen> {
  bool _showTopics = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edukasi & Tes Kesehatan AI')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Segmented Toggle matching flowchart decision diamond
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: MedifirstColors.borderDefault,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _SegmentButton(
                      label: 'Tes Kesehatan AI',
                      selected: !_showTopics,
                      onTap: () => setState(() => _showTopics = false),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _SegmentButton(
                      key: const Key('seg_edukasi_darurat'),
                      label: 'Edukasi Darurat',
                      selected: _showTopics,
                      onTap: () => setState(() => _showTopics = true),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (!_showTopics) ...<Widget>[
              const Text(
                'Pilih Jenis Tes Kesehatan (AI #1 & AI #2)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              MedifirstCard(
                key: const Key('launch_befast_card'),
                backgroundColor: MedifirstColors.brandSoft,
                borderColor: MedifirstColors.brandSoftBorder,
                onTap: () => context.push('/befast'),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Tes B.E.F.A.S.T. Berurutan (AI)',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: MedifirstColors.brandHover,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        SeverityBadge(label: 'UTAMA', backgroundColor: MedifirstColors.brandPrimary),
                      ],
                    ),
                    SizedBox(height: 5),
                    Text(
                      'MediaPipe Face/Pose + Speech DSP (B → E → F → A → S → T) + Golden Window 4,5 jam',
                      style: TextStyle(fontSize: 12, color: MedifirstColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              MedifirstCard(
                key: const Key('launch_melanoma_card'),
                backgroundColor: MedifirstColors.warningSoft,
                borderColor: MedifirstColors.warningBorder,
                onTap: () => context.push('/melanoma'),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Deteksi Melanoma ABCDE (Kamera AI)',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: MedifirstColors.warningAmber,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        SeverityBadge(label: 'KAMERA CV', backgroundColor: MedifirstColors.warningAmber),
                      ],
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Analisis foto/kamera tahi lalat dengan OpenCV: Asymmetry, Border, Color, Diameter ≥6mm & Evolving.',
                      style: TextStyle(fontSize: 12, color: MedifirstColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              MedifirstCard(
                key: const Key('launch_caution_card'),
                backgroundColor: MedifirstColors.emergencySoft,
                borderColor: MedifirstColors.emergencyBorder,
                onTap: () => context.push('/caution-quiz'),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Kuis Kanker C.A.U.T.I.O.N.',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: MedifirstColors.emergencyDarkText,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        SeverityBadge(label: 'KUIS + SKRINING', backgroundColor: MedifirstColors.emergencyRed),
                      ],
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Skrining 7 tanda bahaya kanker (ACS C.A.U.T.I.O.N.) & Kuis Pemahaman interaktif 7 soal.',
                      style: TextStyle(fontSize: 12, color: MedifirstColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              MedifirstCard(
                onTap: () async {
                  await widget.state.setBefastAndEvaluateHolistic();
                  if (context.mounted) context.push('/hasil-ai');
                },
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Analisis Holistik AI #2 & Riwayat Medis',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Gabungkan vital smartwatch + riwayat penyakit, obat rutin & alergi Anda.',
                      style: TextStyle(fontSize: 12, color: MedifirstColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              MedifirstCard(
                onTap: () => context.push('/smartwatch'),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Deteksi Anomali Smartwatch (IsolationForest)',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Uji 5 skenario HR/SpO₂ termasuk penyaringan false alarm olahraga.',
                      style: TextStyle(fontSize: 12, color: MedifirstColors.textMuted),
                    ),
                  ],
                ),
              ),
            ] else ...<Widget>[
              const Text(
                'Pilih Topik Darurat (Edukasi P3K)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: kMedifirstTopics.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.45,
                ),
                itemBuilder: (context, idx) {
                  final topic = kMedifirstTopics[idx];
                  return MedifirstCard(
                    key: Key('topic_${topic.id}'),
                    onTap: () {
                      widget.state.selectTopic(topic.id);
                      context.push('/topik');
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          topic.title,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          topic.subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: topic.memberExclusive
                                ? MedifirstColors.brandPrimary
                                : MedifirstColors.safeGreen,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 12),
            const SafetyDisclaimerText(),
          ],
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
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : MedifirstColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Screen 10 — Topik Darurat Terpilih (CPR Video + Basic vs Member Interactive Quiz Gate)
class TopicDetailScreen extends StatefulWidget {
  const TopicDetailScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  bool _playing = false;

  void _openInteractiveQuiz(BuildContext context, EmergencyTopic topic) {
    int q1 = 1;
    int q2 = 1;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Kuis Interaktif · ${topic.title}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              const Text(
                '1. Berapa kecepatan kompresi dada CPR yang dianjurkan?',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              RadioGroup<int>(
                groupValue: q1,
                onChanged: (v) => setModalState(() => q1 = v ?? 1),
                child: const Column(
                  children: <Widget>[
                    RadioListTile<int>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: 1,
                      title: Text('100–120 kali per menit (kedalaman 5–6 cm)', style: TextStyle(fontSize: 12.5)),
                    ),
                    RadioListTile<int>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: 0,
                      title: Text('40–60 kali per menit', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '2. Apa yang TIDAK boleh diberikan pada dugaan stroke akut?',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              RadioGroup<int>(
                groupValue: q2,
                onChanged: (v) => setModalState(() => q2 = v ?? 1),
                child: const Column(
                  children: <Widget>[
                    RadioListTile<int>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: 1,
                      title: Text('Makanan, minuman, atau obat lewat mulut', style: TextStyle(fontSize: 12.5)),
                    ),
                    RadioListTile<int>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: 0,
                      title: Text('Bantuan menghubungi PSC 119', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('submit_quiz_btn'),
                  onPressed: () {
                    final score = ((q1 + q2) * 50);
                    widget.state.addActivity('Kuis Edukasi (${topic.title}) · Skor $score%');
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Skor Kuis Anda: $score% · Tercatat di Aktivitas Profil!'),
                        backgroundColor: MedifirstColors.safeGreen,
                      ),
                    );
                  },
                  child: const Text('Submit Jawaban Kuis'),
                ),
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
        final topic = widget.state.selectedTopic;
        final isMember = widget.state.isMember;
        return Scaffold(
          appBar: AppBar(title: Text('Topik Darurat: ${topic.title}')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  height: 172,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: MedifirstColors.darkSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Align(
                        alignment: Alignment.topLeft,
                        child: SeverityBadge(
                          label: isMember
                              ? 'Video Demonstrasi · ${topic.durationLabel} (Member Full)'
                              : 'Preview 30 Detik · Paket Basic',
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: MedifirstColors.brandPrimary,
                          minimumSize: const Size(54, 54),
                        ),
                        onPressed: () => setState(() => _playing = !_playing),
                        icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 30),
                      ),
                      Text(
                        _playing
                            ? (isMember
                                ? 'Memutar video demonstrasi penuh...'
                                : 'Memutar preview 30 detik (Paket Basic)...')
                            : (isMember
                                ? 'Akses Medifirst Member aktif — video penuh & kuis terbuka.'
                                : 'Upgrade ke Medifirst Member untuk video penuh & kuis interaktif.'),
                        style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                MedifirstCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Ringkasan Langkah Darurat',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      for (int i = 0; i < topic.steps.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '${i + 1}. ${topic.steps[i]}',
                            style: const TextStyle(fontSize: 12.5, height: 1.45),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                MedifirstCard(
                  backgroundColor: isMember ? MedifirstColors.safeSoft : MedifirstColors.warningSoft,
                  borderColor: isMember ? MedifirstColors.safeBorder : MedifirstColors.warningBorder,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        isMember ? 'Status: Medifirst Member Aktif ✓' : 'Status: Paket Basic (Gratis)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: isMember ? MedifirstColors.safeGreen : MedifirstColors.warningAmber,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isMember
                            ? 'Pengguna Member dapat menonton video demonstrasi penuh & mengerjakan Kuis Interaktif.'
                            : 'Pengguna Basic hanya dapat menonton preview 30 detik. Upgrade untuk membuka Kuis Interaktif.',
                        style: const TextStyle(fontSize: 12, color: MedifirstColors.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          key: const Key('topic_quiz_action_btn'),
                          onPressed: () {
                            if (isMember) {
                              _openInteractiveQuiz(context, topic);
                            } else {
                              context.push('/membership');
                            }
                          },
                          child: Text(
                            isMember
                                ? 'Kerjakan Kuis Interaktif (Member)'
                                : 'Upgrade ke Member untuk Kuis',
                          ),
                        ),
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
