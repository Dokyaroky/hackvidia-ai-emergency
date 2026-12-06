import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_state.dart';
import '../../core/medifirst_tokens.dart';
import '../../core/templates/templates.dart';
import '../../core/widgets/common_widgets.dart';
import 'befast_media_controller.dart';

/// Screen 17 — Deteksi Dini Melanoma ABCDE dengan Kamera Live (OpenCV Computer Vision)
class MelanomaAbcdeScreen extends StatefulWidget {
  const MelanomaAbcdeScreen({super.key, required this.state});

  final MedifirstAppState state;

  @override
  State<MelanomaAbcdeScreen> createState() => _MelanomaAbcdeScreenState();
}

class _MelanomaAbcdeScreenState extends State<MelanomaAbcdeScreen> {
  late final BefastMediaController _media;
  bool _cameraReady = false;
  bool _useRearCamera = true;
  bool _analyzing = false;
  double _diameterMm = 5.0;
  bool _evolvingReported = false;
  String _bodyLocation = 'Lengan / Punggung';
  Map<String, dynamic>? _result;
  String? _error;

  static const List<String> _locations = <String>[
    'Lengan / Punggung',
    'Wajah / Leher',
    'Dada / Perut',
    'Kaki / Telapak',
  ];

  @override
  void initState() {
    super.initState();
    _media = createBefastMediaController();
    _initCamera();
  }

  Future<void> _initCamera() async {
    final ok = await _media.startCamera(
      facingMode: _useRearCamera ? 'environment' : 'user',
    );
    if (mounted) {
      setState(() => _cameraReady = ok);
    }
  }

  Future<void> _toggleCameraLens() async {
    setState(() => _useRearCamera = !_useRearCamera);
    await _initCamera();
  }

  Future<void> _captureAndAnalyze() async {
    setState(() {
      _analyzing = true;
      _error = null;
    });
    try {
      String? frame = _media.captureJpegBase64(maxDim: 400);
      if (frame == null) {
        final ok = await _media.startCamera(
          facingMode: _useRearCamera ? 'environment' : 'user',
        );
        if (mounted) setState(() => _cameraReady = ok);
        if (ok) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          frame = _media.captureJpegBase64(maxDim: 400);
        }
      }
      if (frame == null) {
        setState(() {
          _error = 'Kamera belum aktif. Gunakan "Unggah Foto" atau tombol Demo Lesi di bawah.';
        });
        return;
      }
      await _submitAnalysis(imageBase64: frame);
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memindai kamera: $e');
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  Future<void> _pickPhotoAndAnalyze() async {
    setState(() {
      _analyzing = true;
      _error = null;
    });
    try {
      final b64 = await _media.pickImageBase64();
      if (b64 == null || b64.isEmpty) return;
      await _submitAnalysis(imageBase64: b64);
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal membaca file foto: $e');
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  Future<void> _runDemoPreset(String preset) async {
    final isSusp = preset == 'suspicious_asymmetric';
    setState(() {
      _analyzing = true;
      _error = null;
      _diameterMm = isSusp ? 8.5 : 3.5;
      _evolvingReported = isSusp;
    });
    try {
      await _submitAnalysis(demoPreset: preset);
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal menjalankan demo CV: $e');
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  Future<void> _submitAnalysis({
    String? imageBase64,
    String? demoPreset,
  }) async {
    final res = await widget.state.repository.apiService.analyzeMelanomaAbcde(
      imageBase64: imageBase64,
      demoPreset: demoPreset,
      estimatedDiameterMm: _diameterMm,
      evolvingReported: _evolvingReported,
      bodyLocation: _bodyLocation,
    );
    final flagged = (res['flagged_count'] as num?)?.toInt() ?? 0;
    await widget.state.addActivity(
      'Skrining Kamera Melanoma ABCDE ($_bodyLocation · $flagged/5 indikator)',
    );
    if (mounted) {
      setState(() => _result = res);
    }
  }

  Uint8List? _decodeDataUri(String? uri) {
    if (uri == null || uri.isEmpty) return null;
    try {
      final raw = uri.contains(',') ? uri.split(',').last : uri;
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _media.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final res = _result;
    final triage = res?['triage_level'] as String? ?? '';
    final isHigh = triage == 'HIGH_URGENT_DERMATOLOGIST';
    final isMod = triage == 'MODERATE_DERMATOLOGIST_CHECK';
    final overlayBytes = _decodeDataUri(res?['annotated_image_base64'] as String?);
    final criteria = (res?['criteria'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        <Map<String, dynamic>>[];

    return MedifirstSubScreenScaffold(
      title: 'Metode ABCDE',
      activeNavTab: 1,
      actions: <Widget>[
        IconButton(
          tooltip: 'Ganti Kamera Depan/Belakang',
          onPressed: _toggleCameraLens,
          icon: const Icon(Icons.cameraswitch_rounded, color: Colors.white),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Metode ABCDE',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: MedifirstColors.brandCrimson,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Skrining Visual Melanoma & Lesi Kulit (OpenCV AI)',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: MedifirstColors.brandCrimson),
          ),
          const SizedBox(height: 10),
          const MedifirstGradientDivider(height: 5.5),
          const SizedBox(height: 14),

          // Privacy & Computer Vision Header Pill
          const MedifirstCard(
            backgroundColor: MedifirstColors.brandSoft,
            borderColor: MedifirstColors.brandSoftBorder,
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: <Widget>[
                Icon(Icons.shield_outlined, color: MedifirstColors.brandPrimary, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'OpenCV ABCDE Skin Screening · Citra diproses sementara di RAM (tidak disimpan ke server).',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Live Camera Viewfinder with Circular Lesion Reticle & Figma Medical Teal Border
          Container(
            key: const Key('melanoma_camera_viewfinder'),
            height: 250,
            width: double.infinity,
            decoration: BoxDecoration(
              color: MedifirstColors.darkSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _cameraReady ? MedifirstColors.brandPrimary : MedifirstColors.borderDefault,
                  width: 2,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  _media.buildCameraPreview(),
                  // Centered targeting reticle for close-up mole alignment
                  IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 124,
                        height: 124,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF38BDF8),
                            width: 2.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: SeverityBadge(
                      label: _cameraReady
                          ? (_useRearCamera ? 'KAMERA BELAKANG ● LIVE' : 'KAMERA DEPAN ● LIVE')
                          : 'KAMERA SIAP / MODE UNGGAH',
                      backgroundColor: Colors.black.withValues(alpha: 0.65),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    left: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Posisikan tahi lalat / lesi kulit di tengah lingkaran dengan cahaya terang (jarak ±10–15 cm)',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // D (Diameter) & E (Evolving) Clinical Inputs
            MedifirstCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'D — Perkiraan Diameter Lesi',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                      ),
                      SeverityBadge(
                        label: '${_diameterMm.toStringAsFixed(1)} mm${_diameterMm >= 6.0 ? " (≥6mm!)" : ""}',
                        backgroundColor: _diameterMm >= 6.0
                            ? MedifirstColors.emergencyRed
                            : MedifirstColors.brandPrimary,
                      ),
                    ],
                  ),
                  Slider(
                    key: const Key('melanoma_diameter_slider'),
                    value: _diameterMm,
                    min: 1.0,
                    max: 15.0,
                    divisions: 28,
                    label: '${_diameterMm.toStringAsFixed(1)} mm',
                    onChanged: (v) => setState(() => _diameterMm = v),
                  ),
                  const Text(
                    'Acuan cepat: 6 mm ≈ diameter penghapus ujung pensil.',
                    style: TextStyle(fontSize: 11, color: MedifirstColors.textMuted),
                  ),
                  const Divider(height: 18),
                  CheckboxListTile(
                    key: const Key('melanoma_evolving_checkbox'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: _evolvingReported,
                    onChanged: (v) => setState(() => _evolvingReported = v ?? false),
                    title: const Text(
                      'E — Evolving: Lesi berubah ukuran, warna, bentuk, gatal, atau berdarah',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _locations.map((loc) {
                      final selected = _bodyLocation == loc;
                      return ChoiceChip(
                        label: Text(loc, style: const TextStyle(fontSize: 11)),
                        selected: selected,
                        onSelected: (_) => setState(() => _bodyLocation = loc),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Capture + Upload Buttons
            Row(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    key: const Key('melanoma_capture_btn'),
                    onPressed: _analyzing ? null : _captureAndAnalyze,
                    icon: _analyzing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.camera_alt_rounded, size: 18),
                    label: Text(_analyzing ? 'Menganalisis...' : 'Pindai Kamera AI'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    key: const Key('melanoma_upload_btn'),
                    onPressed: _analyzing ? null : _pickPhotoAndAnalyze,
                    icon: const Icon(Icons.photo_library_outlined, size: 17),
                    label: const Text('Unggah Foto', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Quick Clinical CV Demo Presets (uses the exact OpenCV backend pipeline)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                ActionChip(
                  key: const Key('melanoma_demo_benign_btn'),
                  avatar: const Icon(Icons.check_circle_outline, size: 16, color: MedifirstColors.safeGreen),
                  label: const Text('Demo CV: Nevus Simetris', style: TextStyle(fontSize: 11.5)),
                  onPressed: _analyzing ? null : () => _runDemoPreset('benign_symmetric'),
                ),
                ActionChip(
                  key: const Key('melanoma_demo_suspicious_btn'),
                  avatar: const Icon(Icons.warning_amber_rounded, size: 16, color: MedifirstColors.emergencyRed),
                  label: const Text('Demo CV: Lesi Asimetris ABCDE', style: TextStyle(fontSize: 11.5)),
                  onPressed: _analyzing ? null : () => _runDemoPreset('suspicious_asymmetric'),
                ),
              ],
            ),

            if (_error != null) ...<Widget>[
              const SizedBox(height: 10),
              MedifirstCard(
                backgroundColor: MedifirstColors.warningSoft,
                borderColor: MedifirstColors.warningBorder,
                child: Text(
                  _error!,
                  style: const TextStyle(fontSize: 12, color: MedifirstColors.warningAmber, fontWeight: FontWeight.w700),
                ),
              ),
            ],

            // --- OpenCV ABCDE Analysis Results ---
            if (res != null) ...<Widget>[
              const SizedBox(height: 16),
              MedifirstCard(
                key: const Key('melanoma_result_card'),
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
                          label: 'SKOR RISIKO VISUAL: ${res['risk_score']}/100',
                          backgroundColor: isHigh
                              ? MedifirstColors.emergencyRed
                              : isMod
                                  ? MedifirstColors.warningAmber
                                  : MedifirstColors.safeGreen,
                        ),
                        Text(
                          '${res['flagged_count']}/5 ABCDE',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      (res['headline'] as String?) ?? '',
                      style: TextStyle(
                        fontSize: 14.5,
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
              const SizedBox(height: 12),

              // Annotated OpenCV Contour & Principal Axes Overlay
              if (overlayBytes != null) ...<Widget>[
                MedifirstCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Visualisasi Segmentasi Kontur & Sumbu Simetri (OpenCV)',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            overlayBytes,
                            height: 210,
                            width: 210,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (res['privacy_note'] as String?) ?? '',
                        style: const TextStyle(fontSize: 11, color: MedifirstColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Detailed A-B-C-D-E Scorecard
              const Text(
                'Rincian Kriteria Klinis A · B · C · D · E',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final item in criteria)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: MedifirstCard(
                    backgroundColor: (item['flag'] == true)
                        ? MedifirstColors.emergencySoft
                        : MedifirstColors.bgSurface,
                    borderColor: (item['flag'] == true)
                        ? MedifirstColors.emergencyBorder
                        : MedifirstColors.borderDefault,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: (item['flag'] == true)
                              ? MedifirstColors.emergencyRed
                              : MedifirstColors.safeGreen,
                          child: Text(
                            (item['code'] as String?) ?? '',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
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
                                (item['value_label'] as String?) ?? '',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: (item['flag'] == true)
                                      ? MedifirstColors.emergencyRed
                                      : MedifirstColors.brandPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                (item['detail'] as String?) ?? '',
                                style: const TextStyle(fontSize: 11.5, color: MedifirstColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => context.push('/konsultasi'),
                      icon: const Icon(Icons.medical_services_outlined, size: 17),
                      label: const Text('Konsultasi Dokter'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('melanoma_to_caution_btn'),
                      onPressed: () => context.push('/caution-quiz'),
                      icon: const Icon(Icons.quiz_outlined, size: 17),
                      label: const Text('Kuis C.A.U.T.I.O.N.', overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            const SafetyDisclaimerText(),
          ],
        ),
    );
  }
}
