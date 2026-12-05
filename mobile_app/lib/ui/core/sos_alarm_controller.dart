import 'package:flutter/material.dart';

import 'sos_alarm_stub.dart' if (dart.library.js_interop) 'sos_alarm_web.dart' as impl;

enum SosSoundMode { youtubeShort, localSiren, both }

/// Cross-platform Emergency SOS Alarm & OS Push Notification controller.
/// Uses the locally bundled alarm MP3 (`audio/sos_alarm.mp3`, downloaded from PbVG9IIgqCQ)
/// with automatic first-touch audio unlock, vibration, OS notifications, and Web Audio fallback.
abstract class SosAlarmController {
  static const String youtubeVideoId = 'PbVG9IIgqCQ';
  static const String youtubeShortUrl = 'https://youtube.com/shorts/PbVG9IIgqCQ';
  static const String bundledAudioPath = 'audio/sos_alarm.mp3';

  bool get isRinging;
  bool get isAudioUnlocked;
  bool get isAutoplayBlocked;
  String get notificationPermission;

  /// Optional listener invoked whenever audio unlock/autoplay-blocked state changes.
  VoidCallback? onStateChanged;

  /// Unlocks bundled MP3 audio, Web Audio context, and requests OS notification permission.
  Future<String> armNotificationsAndAudio();

  /// Retries playing the bundled alarm audio from a direct user tap if browser autoplay blocked it.
  Future<void> unlockAndResumeIfRinging();

  /// Fires OS notification, vibration, tab flash, and loops the bundled alarm MP3 / local siren.
  void startAlarm({
    required SosSoundMode soundMode,
    required String title,
    required String body,
  });

  /// Immediately silences bundled MP3, Web Audio siren, vibration, and restores document title.
  void stopAlarm();

  /// Compact live alarm audio control strip rendered while alarm is active.
  Widget buildYoutubePlayerWidget();

  void dispose();
}

SosAlarmController createSosAlarmController() => impl.createPlatformSosAlarmController();
