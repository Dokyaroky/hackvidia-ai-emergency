import 'smartwatch_ble_controller.dart';
import 'templates/medifirst_smartwatch_template.dart';

class _StubSmartwatchBleController implements SmartwatchBleController {
  @override
  void Function()? onChanged;

  SmartwatchConnectionStatus _status = SmartwatchConnectionStatus.disconnected;
  String? _error;

  @override
  SmartwatchConnectionStatus get status => _status;

  @override
  String? get deviceName => null;

  @override
  double? get liveHeartRateBpm => null;

  @override
  double? get liveSpo2Pct => null;

  @override
  int? get batteryPct => null;

  @override
  String? get lastSyncLabel => null;

  @override
  String? get errorMessage => _error;

  @override
  List<LiveBleReading> get readings => const <LiveBleReading>[];

  @override
  bool get isNativeAndroidHost => false;

  @override
  Future<void> connect() async {
    _status = SmartwatchConnectionStatus.unsupported;
    _error = 'Bluetooth BLE memerlukan perangkat Android (Medifirst APK) atau browser Chrome/Edge.';
    onChanged?.call();
  }

  @override
  Future<void> disconnect() async {
    _status = SmartwatchConnectionStatus.disconnected;
    _error = null;
    onChanged?.call();
  }

  @override
  void syncNativeDeviceId(String deviceId) {}

  @override
  void stopNativeAlarm() {}

  @override
  void dispose() {}
}

SmartwatchBleController createPlatformSmartwatchBleController() => _StubSmartwatchBleController();
