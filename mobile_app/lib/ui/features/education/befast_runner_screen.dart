import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/widgets/common_widgets.dart';

/// Screen 11 — Sequential B.E.F.A.S.T. Clinical AI Runner (B -> E -> F -> A -> S -> T)
/// Wired directly to FastAPI `/api/befast/session/start`, `/step/{b|e|f|a|s}`, and `/finalize`.
class BefastRunnerScreen extends StatefulWidget {
  const BefastRunnerScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<BefastRunnerScreen> createState() => _BefastRunnerScreenState();
}

class _BefastRunnerScreenState extends State<BefastRunnerScreen> {
  String? _sessionId;
  String _refPhrase = 'Hari ini langit biru dan angin bertiup pelan di taman';
  int _stepIdx = 0; // 0:B, 1:E, 2:F, 3:A, 4:S, 5:T
  bool _busy = false;
  String? _error;

  bool _dizzyReported = false;
  bool _visionReported = false;
  bool _slurReported = false;
  final TextEditingController _transcriptCtrl = TextEditingController();

  static const List<String> _letters = <String>['B', 'E', 'F', 'A', 'S', 'T'];

  @override
  void dispose() {
    _transcriptCtrl.dispose();
    super.dispose();
  }

  Future<void> _startSession() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final started = await widget.state.repository.apiService.startBefastSession();
      setState(() {
        _sessionId = started.sessionId;
        _refPhrase = started.referencePhrase;
        _stepIdx = 0;
        _dizzyReported = false;
        _visionReported = false;
        _slurReported = false;
        _transcriptCtrl.clear();
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitCurrentStep({bool skipWithoutCamera = false}) async {
    if (_sessionId == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = widget.state.repository.apiService;
      if (_stepIdx == 0) {
        if (!skipWithoutCamera || _dizzyReported) {
          await api.submitBalanceStep(
            sessionId: _sessionId!,
            dizzinessReported: _dizzyReported,
          );
        }
      } else if (_stepIdx == 1) {
        if (!skipWithoutCamera || _visionReported) {
          await api.submitEyesStep(
            sessionId: _sessionId!,
            visionSymptomReported: _visionReported,
          );
        }
      } else if (_stepIdx == 2) {
        if (!skipWithoutCamera) {
          await api.submitFaceStep(sessionId: _sessionId!);
        }
      } else if (_stepIdx == 3) {
        if (!skipWithoutCamera) {
          await api.submitArmsStep(sessionId: _sessionId!);
        }
      } else if (_stepIdx == 4) {
        final txt = _transcriptCtrl.text.trim();
        if (!skipWithoutCamera || _slurReported || txt.isNotEmpty) {
          await api.submitSpeechStep(
            sessionId: _sessionId!,
            transcript: txt.isEmpty ? null : txt,
            companionSlurred: _slurReported ? true : null,
          );
        }
      }
      if (mounted) setState(() => _stepIdx = (_stepIdx + 1).clamp(0, 5));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finalizeWithOnset(int? onsetMinutesAgo) async {
    if (_sessionId == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final report = await widget.state.repository.apiService.finalizeBefastSession(
        sessionId: _sessionId!,
        onsetMinutesAgo: onsetMinutesAgo,
      );
      await widget.state.setBefastAndEvaluateHolistic(befastReport: report);
      if (mounted) context.push('/hasil-ai');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tes B.E.F.A.S.T. AI Berurutan'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: MedifirstColors.emergencyRed,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: () async {
                await widget.state.triggerSos(
                  triggerSource: 'SOS Cepat dari B.E.F.A.S.T.',
                  notes: 'Pengguna mengaktifkan SOS selama skrining B.E.F.A.S.T.',
                );
                if (context.mounted) context.push('/sos-pasien');
              },
              child: const Text('SOS', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // 6-letter Stepper
            Row(
              children: List<Widget>.generate(_letters.length, (i) {
                final active = _sessionId != null && i == _stepIdx;
                final done = _sessionId != null && i < _stepIdx;
                return Expanded(
                  child: Container(
                    height: 32,
                    margin: EdgeInsets.only(right: i == 5 ? 0 : 5),
                    decoration: BoxDecoration(
                      color: active
                          ? MedifirstColors.brandPrimary
                          : done
                              ? MedifirstColors.safeSoft
                              : MedifirstColors.borderDefault,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      done ? '${_letters[i]} ✓' : _letters[i],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: active
                            ? Colors.white
                            : done
                                ? MedifirstColors.safeGreen
                                : MedifirstColors.textMuted,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),

            if (_error != null)
              ClinicalAlertBox(title: 'Koneksi Backend', detail: _error!),

            if (_sessionId == null) ...<Widget>[
              MedifirstCard(
                backgroundColor: MedifirstColors.brandSoft,
                borderColor: MedifirstColors.brandSoftBorder,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Skrining Stroke Berurutan B → E → F → A → S → T',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: MedifirstColors.brandHover,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Hasil akhir digabungkan otomatis dengan AI #2 (Riwayat Medis, Antikoagulan, Insulin & Alergi) serta Golden Window 4,5 jam di Langkah T.',
                      style: TextStyle(fontSize: 12.5, height: 1.45, color: MedifirstColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        key: const Key('start_befast_btn'),
                        onPressed: _busy ? null : _startSession,
                        child: Text(_busy ? 'Memulai Sesi...' : 'Mulai Tes B.E.F.A.S.T. Berurutan'),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (_stepIdx < 5) ...<Widget>[
              _buildActiveStepCard(),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('befast_skip_btn'),
                      onPressed: _busy ? null : () => _submitCurrentStep(skipWithoutCamera: true),
                      child: const Text('Lewati / Lanjut →'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      key: const Key('befast_submit_step_btn'),
                      onPressed: _busy ? null : () => _submitCurrentStep(),
                      child: Text(_busy ? 'Memproses...' : 'Kirim Langkah ${_letters[_stepIdx]}'),
                    ),
                  ),
                ],
              ),
            ] else ...<Widget>[
              // Step T — Time / Golden Window Onset Picker
              MedifirstCard(
                backgroundColor: MedifirstColors.warningSoft,
                borderColor: MedifirstColors.warningBorder,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'LANGKAH T · TIME (GOLDEN WINDOW 4,5 JAM)',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: MedifirstColors.warningAmber,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Kapan gejala pertama kali muncul atau pasien terakhir terlihat normal?',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.6,
                      children: <Widget>[
                        ElevatedButton(
                          key: const Key('onset_15_btn'),
                          onPressed: _busy ? null : () => _finalizeWithOnset(15),
                          child: const Text('< 30 menit lalu'),
                        ),
                        ElevatedButton(
                          onPressed: _busy ? null : () => _finalizeWithOnset(90),
                          child: const Text('1 – 2 jam lalu'),
                        ),
                        OutlinedButton(
                          onPressed: _busy ? null : () => _finalizeWithOnset(210),
                          child: const Text('3 – 4 jam lalu'),
                        ),
                        OutlinedButton(
                          onPressed: _busy ? null : () => _finalizeWithOnset(null),
                          child: const Text('Tidak diketahui'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            const SafetyDisclaimerText(),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveStepCard() {
    switch (_stepIdx) {
      case 0:
        return MedifirstCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SeverityBadge(label: 'LANGKAH B · BALANCE', backgroundColor: MedifirstColors.brandPrimary),
              const SizedBox(height: 8),
              const Text(
                'Pemeriksaan Keseimbangan & Kemiringan Tubuh',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Berdiri atau duduk tegak selama 5 detik. MediaPipe Pose menghitung kemiringan bahu dan goyangan lateral.',
                style: TextStyle(fontSize: 12.5, color: MedifirstColors.textMuted),
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: _dizzyReported,
                onChanged: (v) => setState(() => _dizzyReported = v ?? false),
                title: const Text('Pasien merasa pusing berputar / kehilangan keseimbangan mendadak'),
              ),
            ],
          ),
        );
      case 1:
        return MedifirstCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SeverityBadge(label: 'LANGKAH E · EYES', backgroundColor: MedifirstColors.brandPrimary),
              const SizedBox(height: 8),
              const Text(
                'Pelacakan Iris & Gangguan Penglihatan Mendadak',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Ikuti titik Kiri → Tengah → Kanan. MediaPipe Iris mengukur keselarasan tatapan & kelopak mata turun (ptosis).',
                style: TextStyle(fontSize: 12.5, color: MedifirstColors.textMuted),
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                key: const Key('vision_symptom_checkbox'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: _visionReported,
                onChanged: (v) => setState(() => _visionReported = v ?? false),
                title: const Text('Pandangan kabur mendadak / berbayang (ganda)'),
              ),
            ],
          ),
        );
      case 2:
        return const MedifirstCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SeverityBadge(label: 'LANGKAH F · FACE', backgroundColor: MedifirstColors.brandPrimary),
              SizedBox(height: 8),
              Text(
                'Simetri Wajah Netral → Senyum (52 Blendshapes)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 6),
              Text(
                'Tahan wajah netral lalu tersenyum lebar. MediaPipe FaceLandmarker membandingkan sudut mulut kiri & kanan.',
                style: TextStyle(fontSize: 12.5, color: MedifirstColors.textMuted),
              ),
            ],
          ),
        );
      case 3:
        return const MedifirstCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SeverityBadge(label: 'LANGKAH A · ARMS', backgroundColor: MedifirstColors.brandPrimary),
              SizedBox(height: 8),
              Text(
                'Uji Arm Pronator Drift (Tahan 8 Detik)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 6),
              Text(
                'Angkat kedua lengan lurus ke depan sejajar bahu selama 8 detik. AI mengukur kemiringan penurunan lengan secara temporal.',
                style: TextStyle(fontSize: 12.5, color: MedifirstColors.textMuted),
              ),
            ],
          ),
        );
      default:
        return MedifirstCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SeverityBadge(label: 'LANGKAH S · SPEECH', backgroundColor: MedifirstColors.brandPrimary),
              const SizedBox(height: 8),
              const Text(
                'Uji Kelancaran Bicara & Afasia',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: MedifirstColors.brandSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '"$_refPhrase"',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _transcriptCtrl,
                decoration: const InputDecoration(
                  labelText: 'Transkrip ucapan pasien (opsional)',
                  hintText: 'Ketik ulang yang diucapkan pasien...',
                ),
              ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: _slurReported,
                onChanged: (v) => setState(() => _slurReported = v ?? false),
                title: const Text('Pendamping mendengar bicara pelo / sulit dipahami'),
              ),
            ],
          ),
        );
    }
  }
}
