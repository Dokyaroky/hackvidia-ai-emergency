import 'package:flutter/material.dart';

import 'sos_alarm_controller.dart';

class _StubSosAlarmController implements SosAlarmController {
  bool _ringing = false;
  bool _unlocked = true;
  String _perm = 'stub';

  @override
  VoidCallback? onStateChanged;

  @override
  bool get isRinging => _ringing;

  @override
  bool get isAudioUnlocked => _unlocked;

  @override
  bool get isAutoplayBlocked => false;

  @override
  String get notificationPermission => _perm;

  @override
  Future<String> armNotificationsAndAudio() async {
    _unlocked = true;
    _perm = 'granted';
    onStateChanged?.call();
    return _perm;
  }

  @override
  Future<void> unlockAndResumeIfRinging() async {
    _unlocked = true;
    onStateChanged?.call();
  }

  @override
  void startAlarm({
    required SosSoundMode soundMode,
    required String title,
    required String body,
  }) {
    _ringing = true;
    onStateChanged?.call();
  }

  @override
  void stopAlarm() {
    _ringing = false;
    onStateChanged?.call();
  }

  @override
  Widget buildYoutubePlayerWidget() {
    if (!_ringing) return const SizedBox.shrink();
    return Container(
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        '🔊 Alarm Darurat Bundled Aktif (sos_alarm.mp3)',
        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }

  @override
  void dispose() {
    _ringing = false;
    onStateChanged = null;
  }
}

SosAlarmController createPlatformSosAlarmController() => _StubSosAlarmController();
