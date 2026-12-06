import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'smartwatch_ble_controller.dart';
import 'templates/medifirst_smartwatch_template.dart';

@JS('eval')
external JSAny? _jsEval(String code);

/// Dual-transport real BLE GATT Smartwatch controller for Web + Medifirst Android APK:
/// 1. If inside Medifirst Android APK (`window.MedifirstAndroid` exists): calls native
///    Android `BluetoothLeScanner` + `BluetoothGatt` (`0x180D` HR / `0x1822` SpO2 / `0x180F` Battery).
/// 2. Otherwise in Chrome/Edge browser: calls real Web Bluetooth API (`navigator.bluetooth`).
/// NEVER fabricates or mocks heart rate or SpO2 numbers when no watch is paired.
class _WebSmartwatchBleController implements SmartwatchBleController {
  _WebSmartwatchBleController() {
    _installJsBridge();
  }

  @override
  void Function()? onChanged;

  SmartwatchConnectionStatus _status = SmartwatchConnectionStatus.disconnected;
  String? _deviceName;
  double? _hr;
  double? _spo2;
  int? _battery;
  String? _lastSync;
  String? _error;
  final List<LiveBleReading> _readings = <LiveBleReading>[];

  @override
  SmartwatchConnectionStatus get status => _status;

  @override
  String? get deviceName => _deviceName;

  @override
  double? get liveHeartRateBpm => _hr;

  @override
  double? get liveSpo2Pct => _spo2;

  @override
  int? get batteryPct => _battery;

  @override
  String? get lastSyncLabel => _lastSync;

  @override
  String? get errorMessage => _error;

  @override
  List<LiveBleReading> get readings => List<LiveBleReading>.unmodifiable(_readings);

  @override
  bool get isNativeAndroidHost {
    try {
      return globalContext.hasProperty('MedifirstAndroid'.toJS).toDart;
    } catch (_) {
      return false;
    }
  }

  void _installJsBridge() {
    try {
      // Register callback invoked by either Android MedifirstBleBridge or Web Bluetooth script
      globalContext.setProperty(
        '__medifirstBleDartCallback'.toJS,
        ((JSString payloadJson) {
          _handleBlePayload(payloadJson.toDart);
        }).toJS,
      );

      _jsEval(r'''
        (function() {
          if (window.__medifirstBleInstalled) return;
          window.__medifirstBleInstalled = true;
          window.__medifirstBleDevice = null;

          window.__medifirstBleEvent = function(obj) {
            try {
              var s = (typeof obj === 'string') ? obj : JSON.stringify(obj);
              if (window.__medifirstBleDartCallback) {
                window.__medifirstBleDartCallback(s);
              }
            } catch (e) {}
          };

          window.__medifirstConnectWebBle = async function() {
            if (window.MedifirstAndroid && typeof window.MedifirstAndroid.connectSmartwatchBle === 'function') {
              window.__medifirstBleEvent({ status: 'scanning' });
              window.MedifirstAndroid.connectSmartwatchBle();
              return;
            }
            if (!navigator.bluetooth) {
              window.__medifirstBleEvent({
                status: 'unsupported',
                error: 'Browser ini belum mendukung Web Bluetooth. Gunakan Chrome/Edge atau instal Medifirst Android APK.'
              });
              return;
            }
            try {
              window.__medifirstBleEvent({ status: 'scanning' });
              var device = await navigator.bluetooth.requestDevice({
                filters: [{ services: ['heart_rate'] }],
                optionalServices: ['pulse_oximeter', 'battery_service', 'device_information']
              });
              window.__medifirstBleDevice = device;
              device.addEventListener('gattserverdisconnected', function() {
                window.__medifirstBleEvent({
                  status: 'disconnected',
                  deviceName: device.name || null,
                  error: 'Koneksi smartwatch terputus.'
                });
              });
              var server = await device.gatt.connect();
              var hrService = await server.getPrimaryService('heart_rate');
              var hrChar = await hrService.getCharacteristic('heart_rate_measurement');

              var batteryPct = null;
              try {
                var batSvc = await server.getPrimaryService('battery_service');
                var batChar = await batSvc.getCharacteristic('battery_level');
                var batVal = await batChar.readValue();
                batteryPct = batVal.getUint8(0);
              } catch (_) {}

              window.__medifirstBleEvent({
                status: 'connected',
                deviceName: device.name || 'BLE Heart Rate Watch',
                batteryPct: batteryPct
              });

              await hrChar.startNotifications();
              hrChar.addEventListener('characteristicvaluechanged', function(ev) {
                var dv = ev.target.value;
                var flags = dv.getUint8(0);
                var is16Bit = (flags & 0x01) !== 0;
                var bpm = is16Bit ? dv.getUint16(1, true) : dv.getUint8(1);
                if (bpm > 0) {
                  window.__medifirstBleEvent({
                    status: 'connected',
                    deviceName: device.name || 'BLE Heart Rate Watch',
                    hrBpm: bpm,
                    batteryPct: batteryPct
                  });
                }
              });

              // Optional standard BLE Pulse Oximeter (0x1822 / PLX Continuous 0x2A5F)
              try {
                var plxSvc = await server.getPrimaryService('pulse_oximeter');
                var plxChar = await plxSvc.getCharacteristic(0x2A5F);
                await plxChar.startNotifications();
                plxChar.addEventListener('characteristicvaluechanged', function(ev) {
                  var dv = ev.target.value;
                  if (dv.byteLength >= 3) {
                    var raw = dv.getUint16(1, true);
                    var spo2 = raw & 0x0FFF;
                    if (spo2 >= 50 && spo2 <= 100) {
                      window.__medifirstBleEvent({
                        status: 'connected',
                        deviceName: device.name || 'BLE Heart Rate Watch',
                        spo2Pct: spo2,
                        batteryPct: batteryPct
                      });
                    }
                  }
                });
              } catch (_) {}
            } catch (err) {
              var msg = (err && err.name === 'NotFoundError')
                ? 'Pencarian smartwatch dibatalkan. Aktifkan mode Heart Rate Broadcast pada jam Anda.'
                : ('Gagal terhubung BLE: ' + (err && err.message ? err.message : String(err)));
              window.__medifirstBleEvent({ status: 'disconnected', error: msg });
            }
          };

          window.__medifirstDisconnectWebBle = function() {
            if (window.MedifirstAndroid && typeof window.MedifirstAndroid.disconnectSmartwatchBle === 'function') {
              window.MedifirstAndroid.disconnectSmartwatchBle();
            }
            if (window.__medifirstBleDevice && window.__medifirstBleDevice.gatt && window.__medifirstBleDevice.gatt.connected) {
              try { window.__medifirstBleDevice.gatt.disconnect(); } catch (_) {}
            }
            window.__medifirstBleDevice = null;
            window.__medifirstBleEvent({ status: 'disconnected' });
          };
        })();
      ''');
    } catch (_) {}
  }

  void _handleBlePayload(String rawJson) {
    try {
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      final st = (map['status'] as String?) ?? 'disconnected';
      switch (st) {
        case 'scanning':
          _status = SmartwatchConnectionStatus.scanning;
          _error = null;
        case 'connected':
          _status = SmartwatchConnectionStatus.connected;
          _error = null;
          if (map['deviceName'] != null) _deviceName = map['deviceName'].toString();
          if (map['batteryPct'] != null) _battery = (map['batteryPct'] as num).round();
          if (map['spo2Pct'] != null) _spo2 = (map['spo2Pct'] as num).toDouble();
          if (map['hrBpm'] != null) {
            _hr = (map['hrBpm'] as num).toDouble();
            final now = DateTime.now();
            final hh = now.hour.toString().padLeft(2, '0');
            final mm = now.minute.toString().padLeft(2, '0');
            final ss = now.second.toString().padLeft(2, '0');
            _lastSync = '$hh.$mm WIB';
            _readings.add(
              LiveBleReading(
                timestampIso: now.toIso8601String(),
                timeLabel: '$hh:$mm:$ss',
                heartRateBpm: _hr!,
                spo2Pct: _spo2,
                batteryPct: _battery,
              ),
            );
            if (_readings.length > 60) {
              _readings.removeAt(0);
            }
          }
        case 'unsupported':
          _status = SmartwatchConnectionStatus.unsupported;
          _error = map['error']?.toString();
          _hr = null;
          _spo2 = null;
        case 'error':
          _status = SmartwatchConnectionStatus.error;
          _error = map['error']?.toString();
          _hr = null;
          _spo2 = null;
        default:
          _status = SmartwatchConnectionStatus.disconnected;
          _deviceName = null;
          _hr = null;
          _spo2 = null;
          _battery = null;
          _lastSync = null;
          _error = map['error']?.toString();
      }
      onChanged?.call();
    } catch (_) {}
  }

  @override
  Future<void> connect() async {
    try {
      _jsEval('window.__medifirstConnectWebBle && window.__medifirstConnectWebBle();');
    } catch (e) {
      _status = SmartwatchConnectionStatus.error;
      _error = 'Gagal memulai BLE: $e';
      onChanged?.call();
    }
  }

  @override
  Future<void> disconnect() async {
    try {
      _jsEval('window.__medifirstDisconnectWebBle && window.__medifirstDisconnectWebBle();');
    } catch (_) {}
    _status = SmartwatchConnectionStatus.disconnected;
    _deviceName = null;
    _hr = null;
    _spo2 = null;
    _battery = null;
    _lastSync = null;
    _readings.clear();
    onChanged?.call();
  }

  @override
  void syncNativeDeviceId(String deviceId) {
    try {
      final escaped = jsonEncode(deviceId);
      _jsEval(
        'if (window.MedifirstAndroid && typeof window.MedifirstAndroid.setDeviceId === "function") { '
        'window.MedifirstAndroid.setDeviceId($escaped); }',
      );
    } catch (_) {}
  }

  @override
  void stopNativeAlarm() {
    try {
      _jsEval(
        'if (window.MedifirstAndroid && typeof window.MedifirstAndroid.stopSosAlarm === "function") { '
        'window.MedifirstAndroid.stopSosAlarm(); }',
      );
    } catch (_) {}
  }

  @override
  void dispose() {}
}

SmartwatchBleController createPlatformSmartwatchBleController() => _WebSmartwatchBleController();
