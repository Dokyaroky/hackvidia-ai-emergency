import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';
import 'befast_media_controller.dart';

/// Screen 11 — Sequential B.E.F.A.S.T. Clinical AI Runner (B -> E -> F -> A -> S -> T)
/// Features live webcam preview + timed JPEG frame capture (B, E, F, A) and
/// real 16 kHz mono WAV microphone recording (S) wired directly to FastAPI MediaPipe & SciPy DSP.
class BefastRunnerScreen extends StatefulWidget {
  const BefastRunnerScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<BefastRunnerScreen> createState() => _BefastRunnerScreenState();
}

class _BefastRunnerScreenState extends State<BefastRunnerScreen> {
  late final BefastMediaController _media;

  String? _sessionId;
  String _refPhrase = 'Hari ini langit biru dan angin bertiup pelan di taman';
  int _stepIdx = 0; // 0:B, 1:E, 2:F, 3:A, 4:S, 5:T
  bool _busy = false;
  bool _processing = false;
  String? _error;

  String _phaseBanner = 'Siap memindai';
  double _captureProgress = 0.0;
  String _gazeTarget = 'center'; // left | center | right
  double _micLevel = 0.05;

  bool _dizzyReported = false;
  bool _visionReported = false;
  bool _slurReported = false;
  final TextEditingController _transcriptCtrl = TextEditingController();

  static const List<String> _letters = <String>['B', 'E', 'F', 'A', 'S', 'T'];

  @override
  void initState() {
    super.initState();
    _media = createBefastMediaController();
  }

  @override
  void dispose() {
    _media.dispose();
    _transcriptCtrl.dispose();
    super.dispose();
  }

  Future<void> _startSession() async {
    setState(() {
      _busy = true;
      _error = null;
      _captureProgress = 0.0;
    });
    try {
      final started = await widget.state.repository.apiService.startBefastSession();
      await _media.startCamera();
      if (!mounted) return;
      setState(() {
        _sessionId = started.sessionId;
        _refPhrase = started.referencePhrase;
        _stepIdx = 0;
        _dizzyReported = false;
        _visionReported = false;
        _slurReported = false;
        _gazeTarget = 'center';
        _phaseBanner = 'B · Posisikan bahu & wajah dalam bingkai';
        _transcriptCtrl.clear();
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _retryCamera() async {
    await _media.startCamera();
    if (mounted) setState(() {});
  }

  Future<void> _runTimedCaptureAndSubmit() async {
    if (_sessionId == null || _busy) return;
    setState(() {
      _busy = true;
      _processing = false;
      _error = null;
      _captureProgress = 0.0;
    });

    try {
      final api = widget.state.repository.apiService;
      final sid = _sessionId!;

      if (_stepIdx == 0) {
        // STEP B — Balance (5 seconds, 10 frames)
        final frames = <String>[];
        if (_media.isCameraActive) {
          for (int i = 0; i < 10; i++) {
            if (!mounted) return;
            setState(() {
              _phaseBanner = 'B · Tahan postur tegak (${((10 - i) / 2).ceil()} dtk)';
              _captureProgress = (i + 1) / 10;
            });
            final f = _media.captureJpegBase64();
            if (f != null) frames.add(f);
            await Future<void>.delayed(const Duration(milliseconds: 500));
          }
        }
        if (mounted) setState(() => _processing = true);
        await api.submitBalanceStep(
          sessionId: sid,
          dizzinessReported: _dizzyReported,
          framesBase64: frames,
        );
      } else if (_stepIdx == 1) {
        // STEP E — Eyes Gaze Tracking (6 seconds: Left -> Center -> Right)
        final tagged = <Map<String, dynamic>>[];
        if (_media.isCameraActive) {
          const targets = <String>['left', 'center', 'right'];
          const labels = <String>['KIRI', 'TENGAH', 'KANAN'];
          for (int t = 0; t < targets.length; t++) {
            for (int k = 0; k < 4; k++) {
              if (!mounted) return;
              setState(() {
                _gazeTarget = targets[t];
                _phaseBanner = 'E · Ikuti titik ke ${labels[t]}';
                _captureProgress = (t * 4 + k + 1) / 12;
              });
              final f = _media.captureJpegBase64();
              if (f != null) {
                tagged.add(<String, dynamic>{'target': targets[t], 'image_base64': f});
              }
              await Future<void>.delayed(const Duration(milliseconds: 500));
            }
          }
        }
        if (mounted) setState(() => _processing = true);
        await api.submitEyesStep(
          sessionId: sid,
          visionSymptomReported: _visionReported,
          taggedFrames: tagged,
        );
      } else if (_stepIdx == 2) {
        // STEP F — Face Neutral (2s) -> Smile (3s)
        final neutral = <String>[];
        final smile = <String>[];
        if (_media.isCameraActive) {
          for (int i = 0; i < 4; i++) {
            if (!mounted) return;
            setState(() {
              _phaseBanner = 'F · Fase 1: Wajah Netral / Rileks';
              _captureProgress = (i + 1) / 10;
            });
            final f = _media.captureJpegBase64();
            if (f != null) neutral.add(f);
            await Future<void>.delayed(const Duration(milliseconds: 500));
          }
          for (int i = 0; i < 6; i++) {
            if (!mounted) return;
            setState(() {
              _phaseBanner = 'F · Fase 2: TERSENYUM LEBAR Sekarang!';
              _captureProgress = (4 + i + 1) / 10;
            });
            final f = _media.captureJpegBase64();
            if (f != null) smile.add(f);
            await Future<void>.delayed(const Duration(milliseconds: 500));
          }
        }
        if (mounted) setState(() => _processing = true);
        await api.submitFaceStep(
          sessionId: sid,
          neutralFramesBase64: neutral,
          smileFramesBase64: smile,
        );
      } else if (_stepIdx == 3) {
        // STEP A — Arms Pronator Drift (8 seconds, 16 frames)
        final timed = <Map<String, dynamic>>[];
        if (_media.isCameraActive) {
          for (int i = 0; i < 16; i++) {
            if (!mounted) return;
            final tSec = i * 0.5;
            setState(() {
              _phaseBanner = 'A · Tahan Kedua Lengan (${(8 - tSec).ceil()} dtk)';
              _captureProgress = (i + 1) / 16;
            });
            final f = _media.captureJpegBase64();
            if (f != null) {
              timed.add(<String, dynamic>{'t_sec': tSec, 'image_base64': f});
            }
            await Future<void>.delayed(const Duration(milliseconds: 500));
          }
        }
        if (mounted) setState(() => _processing = true);
        await api.submitArmsStep(sessionId: sid, timedFrames: timed);
      } else if (_stepIdx == 4) {
        // STEP S — Speech 6s 16 kHz Mono WAV Microphone Capture + Live Web Speech API STT
        setState(() => _phaseBanner = 'S · Bacakan kalimat sekarang (6 dtk)...');
        final speechCapture = await _media.recordWav16kBase64(
          duration: const Duration(seconds: 6),
          onProgress: (level, prog) {
            if (mounted) {
              setState(() {
                _micLevel = level;
                _captureProgress = prog;
              });
            }
          },
          onTranscript: (liveText) {
            if (mounted) {
              setState(() {
                _transcriptCtrl.text = liveText;
              });
            }
          },
        );
        if (mounted) setState(() => _processing = true);
        final typedOrLive = _transcriptCtrl.text.trim().isNotEmpty
            ? _transcriptCtrl.text.trim()
            : (speechCapture.transcript ?? '');
        await api.submitSpeechStep(
          sessionId: sid,
          wavBase64: (speechCapture.wavBase64 != null && speechCapture.wavBase64!.isNotEmpty)
              ? speechCapture.wavBase64
              : null,
          transcript: typedOrLive.isEmpty ? null : typedOrLive,
          companionSlurred: _slurReported ? true : null,
        );
      }

      if (!mounted) return;
      final next = (_stepIdx + 1).clamp(0, 5);
      if (next == 5) {
        _media.stopAll();
      }
      setState(() {
        _stepIdx = next;
        _captureProgress = 0.0;
        _processing = false;
        _phaseBanner = _defaultBannerForStep(next);
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _processing = false;
        });
      }
    }
  }

  Future<void> _skipOrSaveSymptom() async {
    if (_sessionId == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = widget.state.repository.apiService;
      final sid = _sessionId!;
      if (_stepIdx == 0 && _dizzyReported) {
        await api.submitBalanceStep(sessionId: sid, dizzinessReported: true);
      } else if (_stepIdx == 1 && _visionReported) {
        await api.submitEyesStep(sessionId: sid, visionSymptomReported: true);
      } else if (_stepIdx == 4 && (_slurReported || _transcriptCtrl.text.trim().isNotEmpty)) {
        final txt = _transcriptCtrl.text.trim();
        await api.submitSpeechStep(
          sessionId: sid,
          transcript: txt.isEmpty ? null : txt,
          companionSlurred: _slurReported ? true : null,
        );
      }
      if (!mounted) return;
      final next = (_stepIdx + 1).clamp(0, 5);
      if (next == 5) _media.stopAll();
      setState(() {
        _stepIdx = next;
        _captureProgress = 0.0;
        _phaseBanner = _defaultBannerForStep(next);
      });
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
      _media.stopAll();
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

  String _defaultBannerForStep(int idx) {
    switch (idx) {
      case 0:
        return 'B · Posisikan bahu & wajah dalam bingkai';
      case 1:
        return 'E · Siap melacak iris Kiri → Tengah → Kanan';
      case 2:
        return 'F · Siap memindai wajah netral → senyum';
      case 3:
        return 'A · Angkat kedua lengan lurus ke depan';
      case 4:
        return 'S · Siap merekam suara 16 kHz WAV';
      default:
        return 'T · Pilih waktu awal munculnya gejala';
    }
  }

  String _primaryCtaLabel() {
    switch (_stepIdx) {
      case 0:
        return '▶ Rekam Keseimbangan (5 dtk)';
      case 1:
        return '▶ Mulai Pelacakan Iris (6 dtk)';
      case 2:
        return '▶ Pindai Wajah Netral→Senyum';
      case 3:
        return '▶ Ukur Drift Lengan (8 dtk)';
      case 4:
        return '🎙 Rekam Suara WAV (6 dtk)';
      default:
        return 'Lanjut';
    }
  }

  static const List<String> _stepSubtitles = <String>[
    'Balance (Keseimbangan)',
    'Eyes (Mata)',
    'Face (Wajah)',
    'Arms (Lengan)',
    'Speech (Bicara)',
    'Time (Waktu)',
  ];

  @override
  Widget build(BuildContext context) {
    final stepProg = _sessionId == null ? 0.14 : ((_stepIdx + 1) / 6.0);
    return MedifirstSubScreenScaffold(
      title: 'BE-FAST',
      activeNavTab: 1,
      actions: <Widget>[
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: TextButton(
            style: TextButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: MedifirstColors.brandCrimson,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              minimumSize: Size.zero,
            ),
            onPressed: () async {
              _media.stopAll();
              await widget.state.triggerSos(
                triggerSource: 'SOS Cepat dari B.E.F.A.S.T.',
                notes: 'Pengguna mengaktifkan SOS selama skrining B.E.F.A.S.T.',
              );
              if (context.mounted) context.push('/sos-pasien');
            },
            child: const Text('SOS', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
          ),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'BE-FAST',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: MedifirstColors.brandCrimson,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _sessionId == null
                ? 'Skrining Stroke Cepat · 6 Langkah Kamera & Suara AI'
                : _stepSubtitles[_stepIdx.clamp(0, 5)],
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: MedifirstColors.brandCrimson,
            ),
          ),
          const SizedBox(height: 10),
          MedifirstGradientProgressBar(progress: stepProg, height: 6.5),
          const SizedBox(height: 12),

          // 6-letter Stepper (B E F A S T)
          Row(
            children: List<Widget>.generate(_letters.length, (i) {
              final active = _sessionId != null && i == _stepIdx;
              final done = _sessionId != null && i < _stepIdx;
              return Expanded(
                child: Container(
                  height: 30,
                  margin: EdgeInsets.only(right: i == 5 ? 0 : 5),
                  decoration: BoxDecoration(
                    color: active
                        ? MedifirstColors.brandCrimson
                        : done
                            ? MedifirstColors.brandSoft
                            : MedifirstColors.neutralCard,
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
                              ? MedifirstColors.brandPrimary
                              : MedifirstColors.textMuted,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),

          if (_error != null) ClinicalAlertBox(title: 'Koneksi Backend', detail: _error!),

            if (_sessionId == null) ...<Widget>[
              MedifirstCard(
                backgroundColor: MedifirstColors.brandSoft,
                borderColor: MedifirstColors.brandSoftBorder,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Row(
                      children: <Widget>[
                        Icon(Icons.videocam_rounded, color: MedifirstColors.brandPrimary, size: 22),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Kamera MediaPipe + Audio DSP (B → E → F → A → S → T)',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: MedifirstColors.brandHover,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '• B (Balance): Kamera mendeteksi kemiringan bahu/tubuh 5 dtk\n'
                      '• E (Eyes): Pelacakan iris Kiri→Tengah→Kanan + ptosis 6 dtk\n'
                      '• F (Face): 52 Neural Blendshapes Netral→Senyum 5 dtk\n'
                      '• A (Arms): Deteksi Pronator Drift kedua lengan 8 dtk\n'
                      '• S (Speech): Rekam mikrofon 16 kHz WAV DSP 6 dtk\n'
                      '• T (Time): Golden Window 4,5 jam + Fusi AI #2 Riwayat Medis',
                      style: TextStyle(fontSize: 12, height: 1.5, color: MedifirstColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const Key('start_befast_btn'),
                        onPressed: _busy ? null : _startSession,
                        icon: const Icon(Icons.camera_front_rounded),
                        label: Text(_busy ? 'Membuka Kamera...' : 'Mulai Tes B.E.F.A.S.T. Berurutan'),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (_stepIdx < 5) ...<Widget>[
              // Step E animated Gaze Tracking Rail above camera
              if (_stepIdx == 1) _buildGazeRail(),

              // Live Camera Preview Box (Steps B, E, F, A)
              if (_stepIdx < 4) _buildCameraViewfinder(),

              const SizedBox(height: 10),

              // Progress bar & AI Processing Banner
              if (_busy || _captureProgress > 0) ...<Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _processing ? null : _captureProgress,
                    minHeight: 7,
                    backgroundColor: MedifirstColors.borderDefault,
                    valueColor: const AlwaysStoppedAnimation<Color>(MedifirstColors.brandPrimary),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _processing
                      ? 'Mengirim frame ke MediaPipe / SciPy AI di server...'
                      : _phaseBanner,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: MedifirstColors.brandPrimary,
                  ),
                ),
                const SizedBox(height: 10),
              ],

              _buildActiveStepDetailsCard(),
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('befast_submit_step_btn'),
                  onPressed: _busy ? null : _runTimedCaptureAndSubmit,
                  child: Text(_busy ? 'Sedang Memindai...' : _primaryCtaLabel()),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const Key('befast_skip_btn'),
                  onPressed: _busy ? null : _skipOrSaveSymptom,
                  child: const Text('Lewati / Lanjut →'),
                ),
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
                    for (final opt in <({Key? key, String label, int? mins})>[
                      (key: const Key('onset_15_btn'), label: '< 30 menit lalu (Golden Window)', mins: 15),
                      (key: null, label: '1 – 2 jam yang lalu', mins: 90),
                      (key: null, label: '3 – 4 jam yang lalu', mins: 210),
                      (key: null, label: 'Tidak tahu', mins: null),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            key: opt.key,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: MedifirstColors.neutralInput,
                              foregroundColor: MedifirstColors.textPrimary,
                              elevation: 0,
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _busy ? null : () => _finalizeWithOnset(opt.mins),
                            child: Text(opt.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            const SafetyDisclaimerText(),
          ],
        ),
    );
  }

  Widget _buildGazeRail() {
    final align = _gazeTarget == 'left'
        ? Alignment.centerLeft
        : _gazeTarget == 'right'
            ? Alignment.centerRight
            : Alignment.center;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: MedifirstColors.darkSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'KIRI',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: _gazeTarget == 'left' ? const Color(0xFF38BDF8) : const Color(0xFF94A3B8),
                ),
              ),
              Text(
                'TENGAH',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: _gazeTarget == 'center' ? const Color(0xFF38BDF8) : const Color(0xFF94A3B8),
                ),
              ),
              Text(
                'KANAN',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: _gazeTarget == 'right' ? const Color(0xFF38BDF8) : const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 16,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(999),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 350),
              alignment: align,
              child: Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF38BDF8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraViewfinder() {
    return Container(
      key: const Key('befast_camera_viewfinder'),
      height: 235,
      width: double.infinity,
      decoration: BoxDecoration(
        color: MedifirstColors.darkSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MedifirstColors.brandPrimary, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          _media.buildCameraPreview(),

          // Face / Body alignment guide oval
          IgnorePointer(
            child: Center(
              child: Container(
                width: _stepIdx == 3 ? 260 : 136,
                height: _stepIdx == 3 ? 170 : 176,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_stepIdx == 3 ? 20 : 999),
                  border: Border.all(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.75),
                    width: 2,
                  ),
                ),
              ),
            ),
          ),

          // Live phase overlay pill
          Positioned(
            top: 10,
            left: 12,
            right: 12,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: MedifirstColors.brandPrimary.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _phaseBanner,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),

          // Camera retry button if permission wasn't granted yet
          if (!_media.isCameraActive)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Center(
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _retryCamera,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Aktifkan Kamera Depan', style: TextStyle(fontSize: 12)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActiveStepDetailsCard() {
    switch (_stepIdx) {
      case 0:
        return MedifirstCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SeverityBadge(label: 'LANGKAH B · BALANCE (POSE AI)', backgroundColor: MedifirstColors.brandPrimary),
              const SizedBox(height: 6),
              const Text(
                'Duduk atau berdiri tegak menghadap kamera selama 5 detik.',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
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
              const SeverityBadge(label: 'LANGKAH E · EYES (IRIS AI)', backgroundColor: MedifirstColors.brandPrimary),
              const SizedBox(height: 6),
              const Text(
                'Ikuti titik biru Kiri → Tengah → Kanan dengan mata (kepala tetap diam).',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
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
              SeverityBadge(label: 'LANGKAH F · FACE (52 BLENDSHAPES)', backgroundColor: MedifirstColors.brandPrimary),
              SizedBox(height: 6),
              Text(
                'Tahan wajah netral 2 detik, lalu TERSENYUM LEBAR 3 detik saat aba-aba.',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        );
      case 3:
        return const MedifirstCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SeverityBadge(label: 'LANGKAH A · ARMS (PRONATOR DRIFT)', backgroundColor: MedifirstColors.brandPrimary),
              SizedBox(height: 6),
              Text(
                'Mundur sedikit agar bahu & kedua pergelangan tangan terlihat. Angkat kedua lengan lurus selama 8 detik.',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        );
      default:
        return MedifirstCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SeverityBadge(label: 'LANGKAH S · SPEECH (16 kHz WAV DSP)', backgroundColor: MedifirstColors.brandPrimary),
              const SizedBox(height: 8),
              const Text(
                'Minta pasien membacakan kalimat ini dengan lantang:',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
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
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 10),
              // Live Microphone Level Bar
              Container(
                height: 36,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: MedifirstColors.darkSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.mic_rounded, color: Color(0xFF38BDF8), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: _micLevel,
                          minHeight: 8,
                          backgroundColor: const Color(0xFF1E293B),
                          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
                        ),
                      ),
                    ),
                  ],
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
