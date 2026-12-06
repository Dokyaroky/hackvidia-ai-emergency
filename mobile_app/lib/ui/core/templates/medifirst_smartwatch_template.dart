import 'package:flutter/material.dart';

import '../medifirst_tokens.dart';

enum SmartwatchConnectionStatus {
  disconnected,
  scanning,
  connected,
  unsupported,
  error,
}

/// Reusable Smartwatch Summary Card strictly matching Figma `home.png` (`smartwatch` component):
/// - Solid Medical Teal `#246F8A` rounded container (`borderRadius: 18`)
/// - Top row: bold white `SMARTWATCH` + device subtitle on left, status + dot (`#0ED00B` green when connected) on right
/// - Bottom row: crisp white Heart icon + giant `44px` HR (`--` when disconnected — ZERO fake data!) + `BPM` on left;
///   status title (`Normal` / `Belum Terpair`) + sync subtitle on right.
class MedifirstSmartwatchCard extends StatelessWidget {
  const MedifirstSmartwatchCard({
    super.key,
    required this.status,
    this.deviceName,
    this.heartRateBpm,
    this.spo2Pct,
    this.batteryPct,
    this.lastSyncLabel,
    this.aiStatusLabel,
    this.errorMessage,
    this.onTap,
    this.onConnectPressed,
  });

  final SmartwatchConnectionStatus status;
  final String? deviceName;
  final int? heartRateBpm;
  final int? spo2Pct;
  final int? batteryPct;
  final String? lastSyncLabel;
  final String? aiStatusLabel;
  final String? errorMessage;
  final VoidCallback? onTap;
  final VoidCallback? onConnectPressed;

  bool get _isConnected => status == SmartwatchConnectionStatus.connected;
  bool get _isScanning => status == SmartwatchConnectionStatus.scanning;

  String get _statusText {
    switch (status) {
      case SmartwatchConnectionStatus.connected:
        return 'Terhubung';
      case SmartwatchConnectionStatus.scanning:
        return 'Memindai BLE...';
      case SmartwatchConnectionStatus.unsupported:
        return 'BLE Tidak Didukung';
      case SmartwatchConnectionStatus.error:
        return 'Gagal Terhubung';
      case SmartwatchConnectionStatus.disconnected:
        return 'Tidak Terhubung';
    }
  }

  Color get _statusDotColor {
    switch (status) {
      case SmartwatchConnectionStatus.connected:
        return MedifirstColors.safeDotGreen;
      case SmartwatchConnectionStatus.scanning:
        return const Color(0xFFFACC15);
      case SmartwatchConnectionStatus.error:
      case SmartwatchConnectionStatus.unsupported:
        return const Color(0xFFFCA5A5);
      case SmartwatchConnectionStatus.disconnected:
        return const Color(0xFFCBD5E1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hrLabel = _isConnected && heartRateBpm != null ? '$heartRateBpm' : '--';
    final subTitle = _isConnected
        ? '${deviceName ?? "BLE Watch"}${batteryPct != null ? " · $batteryPct%" : ""}${spo2Pct != null ? " · SpO₂ $spo2Pct%" : ""}'
        : 'Belum ada perangkat BLE';
    final rightHeadline = _isConnected ? (aiStatusLabel ?? 'Normal') : 'Belum Terpair';
    final rightSub = _isConnected
        ? 'Terakhir disinkronkan\n${lastSyncLabel ?? "baru saja"}'
        : (_isScanning
            ? 'Mencari smartwatch BLE...'
            : 'Ketuk untuk hubungkan\nsmartwatch BLE');

    return Material(
      color: MedifirstColors.brandPrimary,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'SMARTWATCH',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFD6EEF6),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        _statusText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: _statusDotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Icon(Icons.favorite_rounded, color: Colors.white, size: 42),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    hrLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Text(
                      'BPM',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          rightHeadline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          rightSub,
                          textAlign: TextAlign.right,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFD6EEF6),
                            fontSize: 10.5,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (errorMessage != null && errorMessage!.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    errorMessage!,
                    style: const TextStyle(color: Color(0xFFFEE2E2), fontSize: 11),
                  ),
                ),
              ],
              if (!_isConnected && onConnectPressed != null) ...<Widget>[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    key: const Key('smartwatch_ble_connect_btn'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: MedifirstColors.brandPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _isScanning ? null : onConnectPressed,
                    icon: _isScanning
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.bluetooth_searching_rounded, size: 18),
                    label: Text(
                      _isScanning ? 'Memindai Smartwatch BLE...' : 'Hubungkan Smartwatch (BLE)',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
