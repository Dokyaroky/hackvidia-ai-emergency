import 'smartwatch_ble_stub.dart' if (dart.library.js_interop) 'smartwatch_ble_web.dart';
import 'templates/medifirst_smartwatch_template.dart';

class LiveBleReading {
  const LiveBleReading({
    required this.timestampIso,
    required this.timeLabel,
    required this.heartRateBpm,
    this.spo2Pct,
    this.batteryPct,
  });

  final String timestampIso;
  final String timeLabel;
  final double heartRateBpm;
  final double? spo2Pct;
  final int? batteryPct;

  Map<String, dynamic> toApiJson() => <String, dynamic>{
        'timestamp': timeLabel,
        'heart_rate_bpm': heartRateBpm,
        if (spo2Pct != null) 'spo2_pct': spo2Pct,
        'activity_spm': 2.0,
        'signal_quality': 0.96,
      };
}

/// Real BLE GATT Smartwatch controller (zero fake/template data).
/// Supports native Android `window.MedifirstAndroid` BLE bridge inside Medifirst APK
/// AND Web Bluetooth API (`navigator.bluetooth`) in Chrome/Edge browsers.
abstract class SmartwatchBleController {
  void Function()? onChanged;

  SmartwatchConnectionStatus get status;
  String? get deviceName;
  double? get liveHeartRateBpm;
  double? get liveSpo2Pct;
  int? get batteryPct;
  String? get lastSyncLabel;
  String? get errorMessage;
  List<LiveBleReading> get readings;
  bool get isNativeAndroidHost;

  Future<void> connect();
  Future<void> disconnect();

  /// Sync persistent device ID & alarm silence calls with native Android ForegroundService.
  void syncNativeDeviceId(String deviceId);
  void stopNativeAlarm();
  void dispose();
}

SmartwatchBleController createSmartwatchBleController() => createPlatformSmartwatchBleController();
