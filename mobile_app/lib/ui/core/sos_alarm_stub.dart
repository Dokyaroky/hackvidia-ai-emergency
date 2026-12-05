import 'package:flutter/material.dart';

import 'sos_alarm_controller.dart';

class _StubSosAlarmController implements SosAlarmController {
  bool _ringing = false;
  String _perm = 'stub';

  @override
  bool get isRinging => _ringing;

  @override
  String get notificationPermission => _perm;

  @override
  Future<String> armNotificationsAndAudio() async {
    _perm = 'granted';
    return _perm;
  }

  @override
  void startAlarm({
    required SosSoundMode soundMode,
    required String title,
    required String body,
  }) {
    _ringing = true;
  }

  @override
  void stopAlarm() {
    _ringing = false;
  }

  @override
  Widget buildYoutubePlayerWidget() {
    if (!_ringing) return const SizedBox.shrink();
    return Container(
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        '🔊 Alarm YouTube Aktif (PbVG9IIgqCQ)',
        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }

  @override
  void dispose() {
    _ringing = false;
  }
}

SosAlarmController createPlatformSosAlarmController() => _StubSosAlarmController();
