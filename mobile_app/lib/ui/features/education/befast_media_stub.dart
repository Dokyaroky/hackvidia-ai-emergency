import 'package:flutter/material.dart';

import 'befast_media_controller.dart';

/// Fallback controller used in widget tests and non-web headless targets.
class _StubBefastMediaController implements BefastMediaController {
  @override
  bool get isCameraActive => false;

  @override
  String? get statusMessage =>
      'Kamera langsung aktif di browser/perangkat fisik. Mode simulasi/gejala tetap siap digunakan.';

  @override
  Future<bool> startCamera({String facingMode = 'user'}) async => false;

  @override
  String? captureJpegBase64({int maxDim = 320}) => null;

  @override
  Future<String?> pickImageBase64() async => null;

  @override
  Widget buildCameraPreview() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.videocam_off_rounded, color: Color(0xFF94A3B8), size: 34),
            SizedBox(height: 8),
            Text(
              'Kamera tidak tersedia di lingkungan tes.\nAnda tetap dapat menjalankan langkah & checklist gejala.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Future<({String? wavBase64, String? transcript})> recordWav16kBase64({
    required Duration duration,
    required void Function(double level, double progress) onProgress,
    void Function(String transcript)? onTranscript,
    String languageCode = 'id-ID',
  }) async {
    onProgress(0.0, 1.0);
    return (wavBase64: null, transcript: null);
  }

  @override
  void stopAll() {}

  @override
  void dispose() {}
}

BefastMediaController createPlatformMediaController() => _StubBefastMediaController();
