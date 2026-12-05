import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'befast_media_controller.dart';

int _viewSeq = 0;

/// Real Web camera (<video> via HtmlElementView + JPEG capture) & 16 kHz mono WAV recorder.
class _WebBefastMediaController implements BefastMediaController {
  _WebBefastMediaController() {
    _viewType = 'medifirst-befast-cam-${++_viewSeq}';
    _video = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = true
      ..playsInline = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.transform = 'scaleX(-1)'
      ..style.backgroundColor = '#0F172A';

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) => _video);
  }

  late final String _viewType;
  late final web.HTMLVideoElement _video;
  web.MediaStream? _videoStream;
  web.MediaStream? _audioStream;

  bool _cameraActive = false;
  String _facingMode = 'user';
  String? _statusMessage;

  @override
  bool get isCameraActive => _cameraActive;

  @override
  String? get statusMessage => _statusMessage;

  @override
  Future<bool> startCamera({String facingMode = 'user'}) async {
    if (_cameraActive && _videoStream != null && _facingMode == facingMode) return true;
    if (_videoStream != null) {
      _stopStream(_videoStream);
      _videoStream = null;
      _cameraActive = false;
    }
    _facingMode = facingMode;
    _video.style.transform = facingMode == 'environment' ? 'none' : 'scaleX(-1)';

    Future<web.MediaStream> openWith(String mode) {
      final videoConstraints = <String, Object>{
        'width': <String, Object>{'ideal': 640},
        'height': <String, Object>{'ideal': 480},
        'facingMode': <String, Object>{'ideal': mode},
      }.jsify();
      final constraints = web.MediaStreamConstraints(
        video: videoConstraints!,
        audio: false.toJS,
      );
      return web.window.navigator.mediaDevices.getUserMedia(constraints).toDart;
    }

    try {
      web.MediaStream stream;
      try {
        stream = await openWith(facingMode);
      } catch (_) {
        // Fallback cleanly to default camera (e.g. laptop webcam without rear lens)
        final fallbackConstraints = web.MediaStreamConstraints(
          video: true.toJS,
          audio: false.toJS,
        );
        stream = await web.window.navigator.mediaDevices.getUserMedia(fallbackConstraints).toDart;
      }
      _videoStream = stream;
      _video.srcObject = stream;
      await _video.play().toDart;
      _cameraActive = true;
      _statusMessage = facingMode == 'environment'
          ? 'Kamera belakang aktif · Siap memindai lesi kulit'
          : 'Kamera aktif · MediaPipe siap memindai';
      return true;
    } catch (e) {
      _cameraActive = false;
      _statusMessage = 'Izin kamera tidak tersedia ($e). Anda tetap bisa unggah foto atau pakai mode demo.';
      return false;
    }
  }

  @override
  String? captureJpegBase64({int maxDim = 320}) {
    if (!_cameraActive || _video.videoWidth == 0 || _video.videoHeight == 0) {
      return null;
    }
    final vw = _video.videoWidth;
    final vh = _video.videoHeight;
    final scale = maxDim / math.max(vw, vh);
    final targetW = math.max(160, (vw * scale).round());
    final targetH = math.max(160, (vh * scale).round());
    final canvas = web.HTMLCanvasElement()
      ..width = targetW
      ..height = targetH;
    final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
    if (ctx == null) return null;
    ctx.drawImage(_video, 0, 0, targetW, targetH);
    return canvas.toDataURL('image/jpeg', 0.80.toJS);
  }

  @override
  Future<String?> pickImageBase64() async {
    final completer = Completer<String?>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = 'image/*';
    input.onchange = ((web.Event _) {
      final files = input.files;
      if (files == null || files.length == 0) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final file = files.item(0);
      if (file == null) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final reader = web.FileReader();
      reader.onload = ((web.Event _) {
        final res = reader.result;
        if (!completer.isCompleted) {
          completer.complete(res?.dartify()?.toString());
        }
      }).toJS;
      reader.onerror = ((web.Event _) {
        if (!completer.isCompleted) completer.complete(null);
      }).toJS;
      reader.readAsDataURL(file);
    }).toJS;
    input.click();
    return completer.future;
  }

  @override
  Widget buildCameraPreview() {
    if (!_cameraActive) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Icon(Icons.videocam_rounded, color: Color(0xFF38BDF8), size: 36),
              const SizedBox(height: 8),
              Text(
                _statusMessage ?? 'Mengaktifkan kamera depan...',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }
    return HtmlElementView(viewType: _viewType);
  }

  @override
  Future<({String? wavBase64, String? transcript})> recordWav16kBase64({
    required Duration duration,
    required void Function(double level, double progress) onProgress,
    void Function(String transcript)? onTranscript,
    String languageCode = 'id-ID',
  }) async {
    web.AudioContext? audioCtx;
    web.ScriptProcessorNode? processor;
    web.MediaStreamAudioSourceNode? source;
    JSObject? speechRec;
    String liveTranscript = '';

    // Start Web Speech API (SpeechRecognition / webkitSpeechRecognition) if supported
    try {
      final win = globalContext;
      final ctor = win.getProperty<JSAny?>('SpeechRecognition'.toJS) ??
          win.getProperty<JSAny?>('webkitSpeechRecognition'.toJS);
      if (ctor != null && ctor.isA<JSFunction>()) {
        final rec = (ctor as JSFunction).callAsConstructor<JSObject>();
        rec.setProperty('lang'.toJS, languageCode.toJS);
        rec.setProperty('continuous'.toJS, true.toJS);
        rec.setProperty('interimResults'.toJS, true.toJS);
        rec.setProperty(
          'onresult'.toJS,
          ((JSObject evt) {
            try {
              final results = evt.getProperty<JSObject?>('results'.toJS);
              if (results == null) return;
              final len = (results.getProperty<JSNumber?>('length'.toJS)?.toDartInt) ?? 0;
              final buf = StringBuffer();
              for (int i = 0; i < len; i++) {
                final resItem = results.getProperty<JSObject?>(i.toJS);
                final alt0 = resItem?.getProperty<JSObject?>(0.toJS);
                final txt = alt0?.getProperty<JSString?>('transcript'.toJS)?.toDart;
                if (txt != null && txt.isNotEmpty) {
                  buf.write(txt);
                  buf.write(' ');
                }
              }
              liveTranscript = buf.toString().trim();
              if (liveTranscript.isNotEmpty) {
                onTranscript?.call(liveTranscript);
              }
            } catch (_) {}
          }).toJS,
        );
        rec.callMethod<JSAny?>('start'.toJS);
        speechRec = rec;
      }
    } catch (_) {}

    try {
      final constraints = web.MediaStreamConstraints(
        audio: true.toJS,
        video: false.toJS,
      );
      final stream = await web.window.navigator.mediaDevices.getUserMedia(constraints).toDart;
      _audioStream = stream;

      audioCtx = web.AudioContext();
      source = audioCtx.createMediaStreamSource(stream);
      processor = audioCtx.createScriptProcessor(4096, 1, 1);

      final chunks = <Float32List>[];
      double latestLevel = 0.0;

      processor.onaudioprocess = ((web.AudioProcessingEvent evt) {
        final channel = evt.inputBuffer.getChannelData(0).toDart;
        final copy = Float32List.fromList(channel);
        chunks.add(copy);
        double sumSq = 0.0;
        for (int i = 0; i < copy.length; i += 8) {
          sumSq += copy[i] * copy[i];
        }
        final rms = math.sqrt(sumSq / math.max(1, copy.length ~/ 8));
        latestLevel = (rms * 5.0).clamp(0.05, 1.0);
      }).toJS;

      source.connect(processor);
      processor.connect(audioCtx.destination);

      const int ticks = 30;
      final stepMs = math.max(50, duration.inMilliseconds ~/ ticks);
      for (int i = 0; i < ticks; i++) {
        await Future<void>.delayed(Duration(milliseconds: stepMs));
        onProgress(latestLevel, (i + 1) / ticks);
      }

      try {
        speechRec?.callMethod<JSAny?>('stop'.toJS);
      } catch (_) {}

      final inputRate = audioCtx.sampleRate.round();
      processor.disconnect();
      source.disconnect();
      await audioCtx.close().toDart;
      _stopStream(_audioStream);
      _audioStream = null;

      return (
        wavBase64: _encodeWavBase64(chunks, inputRate, 16000),
        transcript: liveTranscript.isEmpty ? null : liveTranscript,
      );
    } catch (_) {
      try {
        speechRec?.callMethod<JSAny?>('stop'.toJS);
        processor?.disconnect();
        source?.disconnect();
        if (audioCtx != null) await audioCtx.close().toDart;
      } catch (_) {}
      _stopStream(_audioStream);
      _audioStream = null;
      return (
        wavBase64: null,
        transcript: liveTranscript.isEmpty ? null : liveTranscript,
      );
    }
  }

  String _encodeWavBase64(List<Float32List> chunks, int inRate, int outRate) {
    int totalLen = 0;
    for (final c in chunks) {
      totalLen += c.length;
    }
    if (totalLen == 0) return '';
    final merged = Float32List(totalLen);
    int offset = 0;
    for (final c in chunks) {
      merged.setAll(offset, c);
      offset += c.length;
    }

    final ratio = inRate / outRate;
    final outLen = math.max(1, (merged.length / ratio).floor());
    final byteData = ByteData(44 + outLen * 2);

    void writeAscii(int off, String s) {
      for (int i = 0; i < s.length; i++) {
        byteData.setUint8(off + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    byteData.setUint32(4, 36 + outLen * 2, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    byteData.setUint32(16, 16, Endian.little);
    byteData.setUint16(20, 1, Endian.little); // PCM
    byteData.setUint16(22, 1, Endian.little); // Mono
    byteData.setUint32(24, outRate, Endian.little);
    byteData.setUint32(28, outRate * 2, Endian.little);
    byteData.setUint16(32, 2, Endian.little);
    byteData.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    byteData.setUint32(40, outLen * 2, Endian.little);

    for (int i = 0; i < outLen; i++) {
      final idx = math.min(merged.length - 1, (i * ratio).floor());
      final sample = merged[idx].clamp(-1.0, 1.0);
      final pcm16 = sample < 0 ? (sample * 0x8000).round() : (sample * 0x7FFF).round();
      byteData.setInt16(44 + i * 2, pcm16.clamp(-32768, 32767), Endian.little);
    }

    return 'data:audio/wav;base64,${base64Encode(byteData.buffer.asUint8List())}';
  }

  void _stopStream(web.MediaStream? stream) {
    if (stream == null) return;
    final tracks = stream.getTracks().toDart;
    for (final t in tracks) {
      t.stop();
    }
  }

  @override
  void stopAll() {
    _stopStream(_videoStream);
    _videoStream = null;
    _video.srcObject = null;
    _cameraActive = false;
    _stopStream(_audioStream);
    _audioStream = null;
  }

  @override
  void dispose() => stopAll();
}

BefastMediaController createPlatformMediaController() => _WebBefastMediaController();
