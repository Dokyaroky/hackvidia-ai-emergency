import 'package:flutter/material.dart';

import 'sos_alarm_stub.dart' if (dart.library.js_interop) 'sos_alarm_web.dart' as impl;

enum SosSoundMode { youtubeShort, localSiren, both }

/// Cross-platform Emergency SOS Alarm & OS Push Notification controller.
/// Uses the official YouTube Embed Player for `PbVG9IIgqCQ` (Alarm Sound Effect)
/// plus a built-in Web Audio API siren fallback and Browser OS Notification API.
abstract class SosAlarmController {
  static const String youtubeVideoId = 'PbVG9IIgqCQ';
  static const String youtubeShortUrl = 'https://youtube.com/shorts/PbVG9IIgqCQ';

  bool get isRinging;
  String get notificationPermission;

  /// Must be called from a user tap ("Aktifkan Mode Siaga") to unlock audio & OS notifications.
  Future<String> armNotificationsAndAudio();

  /// Fires OS notification, flashes tab title, and plays YouTube PbVG9IIgqCQ / local siren.
  void startAlarm({
    required SosSoundMode soundMode,
    required String title,
    required String body,
  });

  /// Immediately silences YouTube embed, Web Audio siren, and restores document title.
  void stopAlarm();

  /// Compact embedded YouTube sound player widget rendered while alarm is active.
  Widget buildYoutubePlayerWidget();

  void dispose();
}

SosAlarmController createSosAlarmController() => impl.createPlatformSosAlarmController();
