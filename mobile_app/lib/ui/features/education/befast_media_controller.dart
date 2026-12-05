import 'package:flutter/material.dart';

import 'befast_media_stub.dart' if (dart.library.js_interop) 'befast_media_web.dart' as impl;

/// Platform-adaptive camera & 16 kHz WAV microphone controller for Sequential B.E.F.A.S.T.
abstract class BefastMediaController {
  bool get isCameraActive;
  String? get statusMessage;

  Future<bool> startCamera({String facingMode = 'user'});
  String? captureJpegBase64({int maxDim = 320});
  Future<String?> pickImageBase64();
  Widget buildCameraPreview();

  /// Records mono 16 kHz PCM WAV audio for [duration] while streaming live RMS level (0..1)
  /// and optional Web Speech API live transcript (when supported by browser).
  Future<({String? wavBase64, String? transcript})> recordWav16kBase64({
    required Duration duration,
    required void Function(double level, double progress) onProgress,
    void Function(String transcript)? onTranscript,
    String languageCode = 'id-ID',
  });

  void stopAll();
  void dispose();
}

BefastMediaController createBefastMediaController() => impl.createPlatformMediaController();
