import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'sos_alarm_controller.dart';

class _WebSosAlarmController implements SosAlarmController {
  _WebSosAlarmController() {
    _audioEl = web.HTMLAudioElement()
      ..src = SosAlarmController.bundledAudioPath
      ..loop = true
      ..preload = 'auto'
      ..volume = 1.0;
    _audioEl.setAttribute('playsinline', 'true');
    _audioEl.load();

    _gestureHandler = ((web.Event _) {
      unawaited(_handleFirstUserGesture());
    }).toJS;

    // Automatically unlock the bundled MP3 audio on the very first touch/click anywhere
    // so incoming SOS from another device plays aloud immediately with zero extra clicks.
    web.window.addEventListener('pointerdown', _gestureHandler, true.toJS);
    web.window.addEventListener('touchstart', _gestureHandler, true.toJS);
    web.window.addEventListener('click', _gestureHandler, true.toJS);
    web.window.addEventListener('keydown', _gestureHandler, true.toJS);

    unawaited(_preloadWebAudioBuffer());
  }

  late final web.HTMLAudioElement _audioEl;
  late final JSFunction _gestureHandler;

  web.AudioContext? _audioCtx;
  web.AudioBuffer? _decodedAlarmBuffer;
  web.AudioBufferSourceNode? _bufferSource;
  Timer? _sirenTimer;
  Timer? _titleTimer;
  Timer? _vibrateTimer;

  bool _ringing = false;
  bool _audioUnlocked = false;
  bool _autoplayBlocked = false;
  bool _unlockInFlight = false;
  bool _titleToggle = false;
  SosSoundMode _activeSoundMode = SosSoundMode.youtubeShort;
  String _originalTitle = 'Medifirst — AI Emergency Healthcare';
  String _perm = 'default';

  @override
  VoidCallback? onStateChanged;

  @override
  bool get isRinging => _ringing;

  @override
  bool get isAudioUnlocked => _audioUnlocked;

  @override
  bool get isAutoplayBlocked => _autoplayBlocked;

  @override
  String get notificationPermission => _perm;

  Future<void> _preloadWebAudioBuffer() async {
    try {
      final resp = await web.window.fetch(SosAlarmController.bundledAudioPath.toJS).toDart;
      if (!resp.ok) return;
      final arrayBuf = await resp.arrayBuffer().toDart;
      _audioCtx ??= web.AudioContext();
      _decodedAlarmBuffer = await _audioCtx!.decodeAudioData(arrayBuf).toDart;
    } catch (_) {}
  }

  Future<void> _handleFirstUserGesture() async {
    if (_ringing && _autoplayBlocked) {
      await unlockAndResumeIfRinging();
      return;
    }
    if (_audioUnlocked || _unlockInFlight) return;
    _unlockInFlight = true;
    try {
      // Unlock Web Audio Context
      try {
        _audioCtx ??= web.AudioContext();
        if (_audioCtx!.state == 'suspended') {
          await _audioCtx!.resume().toDart;
        }
      } catch (_) {}

      // Prime the exact HTMLAudioElement silently so future async SOS triggers play unmuted
      if (!_ringing) {
        _audioEl.muted = true;
        await _audioEl.play().toDart;
        if (!_ringing) {
          _audioEl.pause();
          _audioEl.currentTime = 0;
        }
        _audioEl.muted = false;
      }
      _audioUnlocked = true;
      _autoplayBlocked = false;
      onStateChanged?.call();
    } catch (_) {
      _audioEl.muted = false;
    } finally {
      _unlockInFlight = false;
    }
  }

  @override
  Future<String> armNotificationsAndAudio() async {
    await _handleFirstUserGesture();

    // Soft confirmation beep if not already ringing
    if (!_ringing) {
      try {
        _audioCtx ??= web.AudioContext();
        if (_audioCtx!.state == 'suspended') {
          await _audioCtx!.resume().toDart;
        }
        _playSingleBeep(freqHz: 880, durationMs: 85, gain: 0.06);
      } catch (_) {}
    }

    // Request OS Browser Notification permission (works on HTTPS / localhost)
    try {
      final isSecure = web.window.isSecureContext;
      if (!isSecure) {
        _perm = 'insecure_lan';
      } else {
        final result = await web.Notification.requestPermission().toDart;
        _perm = result.toDart;
      }
    } catch (_) {
      _perm = 'unsupported';
    }
    onStateChanged?.call();
    return _perm;
  }

  @override
  Future<void> unlockAndResumeIfRinging() async {
    try {
      _audioCtx ??= web.AudioContext();
      if (_audioCtx!.state == 'suspended') {
        await _audioCtx!.resume().toDart;
      }
    } catch (_) {}

    if (!_ringing) {
      await _handleFirstUserGesture();
      return;
    }

    _autoplayBlocked = false;
    await _startBundledAudioPlayback();
    if (_activeSoundMode == SosSoundMode.localSiren || _activeSoundMode == SosSoundMode.both) {
      if (_sirenTimer == null) {
        _startWebAudioSiren();
      }
    }
    onStateChanged?.call();
  }

  @override
  void startAlarm({
    required SosSoundMode soundMode,
    required String title,
    required String body,
  }) {
    stopAlarm();
    _ringing = true;
    _activeSoundMode = soundMode;
    _autoplayBlocked = false;
    _originalTitle = web.document.title.isNotEmpty
        ? web.document.title
        : 'Medifirst — AI Emergency Healthcare';

    // 1. Fire Browser OS Notification
    _fireBrowserNotification(title, body);

    // 2. Flash browser tab title so responder notices immediately
    _titleTimer = Timer.periodic(const Duration(milliseconds: 650), (_) {
      _titleToggle = !_titleToggle;
      web.document.title = _titleToggle ? '🚨 [SOS DARURAT] $title' : _originalTitle;
    });

    // 3. Repeating vibration pulse on mobile devices
    _triggerVibrationPulse();
    _vibrateTimer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      if (_ringing) _triggerVibrationPulse();
    });

    // 4. Play locally bundled downloaded YouTube alarm MP3 (audio/sos_alarm.mp3)
    if (soundMode == SosSoundMode.youtubeShort || soundMode == SosSoundMode.both) {
      unawaited(_startBundledAudioPlayback());
    }

    // 5. Optional / Dual Web Audio Emergency Siren
    if (soundMode == SosSoundMode.localSiren || soundMode == SosSoundMode.both) {
      _startWebAudioSiren();
    }

    onStateChanged?.call();
  }

  Future<void> _startBundledAudioPlayback() async {
    if (!_ringing) return;
    try {
      _audioEl.muted = false;
      _audioEl.volume = 1.0;
      _audioEl.loop = true;
      _audioEl.currentTime = 0;
      await _audioEl.play().toDart;
      _audioUnlocked = true;
      _autoplayBlocked = false;
      onStateChanged?.call();
      return;
    } catch (_) {
      // Fallback 1: Try decoded Web Audio buffer if AudioContext is already unlocked
      if (_tryPlayDecodedBuffer()) {
        _audioUnlocked = true;
        _autoplayBlocked = false;
        onStateChanged?.call();
        return;
      }
      // Fallback 2: Mark autoplay blocked so UI prompts a single tap anywhere to unmute immediately
      _autoplayBlocked = true;
      onStateChanged?.call();
    }
  }

  bool _tryPlayDecodedBuffer() {
    final ctx = _audioCtx;
    final buf = _decodedAlarmBuffer;
    if (ctx == null || buf == null) return false;
    try {
      if (ctx.state == 'suspended') {
        ctx.resume();
      }
      if (ctx.state != 'running') return false;
      _stopBufferSource();
      final src = ctx.createBufferSource();
      src.buffer = buf;
      src.loop = true;
      src.connect(ctx.destination);
      src.start(0);
      _bufferSource = src;
      return true;
    } catch (_) {
      return false;
    }
  }

  void _stopBufferSource() {
    try {
      _bufferSource?.stop();
      _bufferSource?.disconnect();
    } catch (_) {}
    _bufferSource = null;
  }

  void _triggerVibrationPulse() {
    try {
      final pattern = <JSNumber>[600.toJS, 180.toJS, 600.toJS, 180.toJS, 700.toJS].toJS;
      web.window.navigator.vibrate(pattern);
    } catch (_) {}
  }

  void _fireBrowserNotification(String title, String body) {
    try {
      if (web.window.isSecureContext && web.Notification.permission == 'granted') {
        web.Notification(
          title,
          web.NotificationOptions(
            body: body,
            requireInteraction: true,
            tag: 'medifirst-sos-active',
          ),
        );
      }
    } catch (_) {}
  }

  void _startWebAudioSiren() {
    try {
      _audioCtx ??= web.AudioContext();
      if (_audioCtx!.state == 'suspended') {
        _audioCtx!.resume();
      }
      int step = 0;
      void pulse() {
        if (!_ringing) return;
        final freq = step.isEven ? 960.0 : 720.0;
        _playSingleBeep(freqHz: freq, durationMs: 360, gain: 0.25);
        step++;
      }

      pulse();
      _sirenTimer = Timer.periodic(const Duration(milliseconds: 420), (_) => pulse());
    } catch (_) {}
  }

  void _playSingleBeep({
    required double freqHz,
    required int durationMs,
    required double gain,
  }) {
    final ctx = _audioCtx;
    if (ctx == null) return;
    try {
      final osc = ctx.createOscillator();
      final gainNode = ctx.createGain();
      osc.type = 'sawtooth';
      osc.frequency.value = freqHz;
      gainNode.gain.value = gain;
      osc.connect(gainNode);
      gainNode.connect(ctx.destination);
      final now = ctx.currentTime;
      osc.start(now);
      osc.stop(now + durationMs / 1000.0);
    } catch (_) {}
  }

  @override
  void stopAlarm() {
    _ringing = false;
    _autoplayBlocked = false;
    _sirenTimer?.cancel();
    _sirenTimer = null;
    _titleTimer?.cancel();
    _titleTimer = null;
    _vibrateTimer?.cancel();
    _vibrateTimer = null;
    _stopBufferSource();
    try {
      _audioEl.pause();
      _audioEl.currentTime = 0;
      web.window.navigator.vibrate(0.toJS);
      web.document.title = _originalTitle;
    } catch (_) {}
    onStateChanged?.call();
  }

  @override
  Widget buildYoutubePlayerWidget() {
    if (!_ringing) return const SizedBox.shrink();
    if (_autoplayBlocked) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFDC2626),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: unlockAndResumeIfRinging,
          icon: const Icon(Icons.volume_up_rounded, size: 20),
          label: const Text(
            'Ketuk untuk Bunyikan Suara Alarm Sekarang!',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDC2626), width: 1.5),
      ),
      child: const Row(
        children: <Widget>[
          Icon(Icons.graphic_eq_rounded, color: Color(0xFFF87171), size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Audio Alarm Darurat Diputar (Loop · 100%)',
                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 2),
                Text(
                  'File lokal terintegrasi (sos_alarm.mp3 · offline-ready)',
                  style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 10.5),
                ),
              ],
            ),
          ),
          Icon(Icons.volume_up_rounded, color: Color(0xFF4ADE80), size: 18),
        ],
      ),
    );
  }

  @override
  void dispose() {
    stopAlarm();
    onStateChanged = null;
    try {
      web.window.removeEventListener('pointerdown', _gestureHandler, true.toJS);
      web.window.removeEventListener('touchstart', _gestureHandler, true.toJS);
      web.window.removeEventListener('click', _gestureHandler, true.toJS);
      web.window.removeEventListener('keydown', _gestureHandler, true.toJS);
      _audioCtx?.close();
    } catch (_) {}
  }
}

SosAlarmController createPlatformSosAlarmController() => _WebSosAlarmController();
