import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'sos_alarm_controller.dart';

int _ytFrameSeq = 0;

class _WebSosAlarmController implements SosAlarmController {
  _WebSosAlarmController() {
    _viewType = 'medifirst-yt-alarm-${++_ytFrameSeq}';
    _iframe = web.HTMLIFrameElement()
      ..src = 'about:blank'
      ..allow = 'autoplay; encrypted-media; accelerometer; gyroscope'
      ..style.border = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.borderRadius = '12px'
      ..style.backgroundColor = '#0F172A';

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) => _iframe);
  }

  late final String _viewType;
  late final web.HTMLIFrameElement _iframe;

  web.AudioContext? _audioCtx;
  Timer? _sirenTimer;
  Timer? _titleTimer;
  bool _ringing = false;
  bool _titleToggle = false;
  String _originalTitle = 'Medifirst — AI Emergency Healthcare';
  String _perm = 'default';

  @override
  bool get isRinging => _ringing;

  @override
  String get notificationPermission => _perm;

  @override
  Future<String> armNotificationsAndAudio() async {
    // 1. Unlock Web Audio Context via user gesture with a soft confirmation chime
    try {
      _audioCtx ??= web.AudioContext();
      if (_audioCtx!.state == 'suspended') {
        await _audioCtx!.resume().toDart;
      }
      _playSingleBeep(freqHz: 880, durationMs: 85, gain: 0.08);
    } catch (_) {}

    // 2. Request OS Browser Notification permission (works on localhost / 127.0.0.1 / HTTPS)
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
    return _perm;
  }

  @override
  void startAlarm({
    required SosSoundMode soundMode,
    required String title,
    required String body,
  }) {
    stopAlarm();
    _ringing = true;
    _originalTitle = web.document.title.isNotEmpty
        ? web.document.title
        : 'Medifirst — AI Emergency Healthcare';

    // 1. Fire Browser OS Notification
    _fireBrowserNotification(title, body);

    // 2. Flash browser tab title so user notices even from another tab
    _titleTimer = Timer.periodic(const Duration(milliseconds: 700), (_) {
      _titleToggle = !_titleToggle;
      web.document.title = _titleToggle ? '🚨 [SOS DARURAT] $title' : _originalTitle;
    });

    // 3. Play exact YouTube Short sound (PbVG9IIgqCQ) via official YouTube Embed
    if (soundMode == SosSoundMode.youtubeShort || soundMode == SosSoundMode.both) {
      const vid = SosAlarmController.youtubeVideoId;
      final ts = DateTime.now().millisecondsSinceEpoch;
      _iframe.src =
          'https://www.youtube.com/embed/$vid?autoplay=1&loop=1&playlist=$vid&enablejsapi=1&rel=0&t=$ts';
    }

    // 4. Optional / Backup Web Audio Emergency Siren (guaranteed sound even offline)
    if (soundMode == SosSoundMode.localSiren || soundMode == SosSoundMode.both) {
      _startWebAudioSiren();
    }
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
        _playSingleBeep(freqHz: freq, durationMs: 360, gain: 0.28);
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
    _sirenTimer?.cancel();
    _sirenTimer = null;
    _titleTimer?.cancel();
    _titleTimer = null;
    try {
      _iframe.src = 'about:blank';
      web.document.title = _originalTitle;
    } catch (_) {}
  }

  @override
  Widget buildYoutubePlayerWidget() {
    if (!_ringing) return const SizedBox.shrink();
    return Container(
      height: 112,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDC2626), width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: HtmlElementView(viewType: _viewType),
    );
  }

  @override
  void dispose() {
    stopAlarm();
    try {
      _audioCtx?.close();
    } catch (_) {}
  }
}

SosAlarmController createPlatformSosAlarmController() => _WebSosAlarmController();
