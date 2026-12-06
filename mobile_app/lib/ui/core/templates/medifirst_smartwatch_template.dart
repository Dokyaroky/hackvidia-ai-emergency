import 'package:flutter/material.dart';

import '../medifirst_tokens.dart';

/// Real BLE Smartwatch connection state — strictly NO fake/template metrics when disconnected.
enum SmartwatchConnectionStatus {
  disconnected,
  scanning,
  connected,
  unsupported,
  error,
}

/// Reusable Figma Smartwatch Hero Card (`smartwatch` 22:406).
/// - When CONNECTED: renders Figma's iconic teal card (#246F8A), vivid green dot `Terhubung`,
///   real device name, real BPM, real SpO2 (or `-- %` if sensor unsupported), and real sync time.
/// - When DISCONNECTED: clearly displays `Tidak Terhubung`, `-- BPM`, `-- %`, and a connect CTA
///   with ZERO synthetic or placeholder telemetry values.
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
    this.onTapCard,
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
  final VoidCallback? onTapCard;
  final VoidCallback? onConnectPressed;

  bool get _isConnected => status == SmartwatchConnectionStatus.connected;
  bool get _isScanning => status == SmartwatchConnectionStatus.scanning;

  @override
  Widget build(BuildContext context) {
    final bgColor = _isConnected ? MedifirstColors.brandPrimary : MedifirstColors.neutralCard;
    final fgPrimary = _isConnected ? Colors.white : MedifirstColors.textPrimary;
    final fgSub = _isConnected ? const Color(0xFFD6EEF6) : MedifirstColors.textMuted;

    final String statusText;
    final Color dotColor;
    switch (status) {
      case SmartwatchConnectionStatus.connected:
        statusText = 'Terhubung';
        dotColor = MedifirstColors.safeDotGreen;
      case SmartwatchConnectionStatus.scanning:
        statusText = 'Mencari BLE...';
        dotColor = MedifirstColors.warningAmber;
      case SmartwatchConnectionStatus.unsupported:
        statusText = 'BLE Tidak Didukung';
        dotColor = MedifirstColors.emergencyRed;
      case SmartwatchConnectionStatus.error:
        statusText = 'Gagal Terhubung';
        dotColor = MedifirstColors.emergencyRed;
      case SmartwatchConnectionStatus.disconnected:
        statusText = 'Tidak Terhubung';
        dotColor = MedifirstColors.textMuted;
    }

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTapCard,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: _isConnected
                ? null
                : Border.all(color: MedifirstColors.borderStrong, width: 1.2),
          ),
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
                        Text(
                          'SMARTWATCH',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                            color: fgPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isConnected
                              ? (deviceName ?? 'Perangkat BLE Aktif')
                              : 'Belum ada perangkat terhubung',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fgSub),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        statusText,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _isConnected ? Colors.white : dotColor,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: dotColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_isConnected)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    const Icon(Icons.favorite_rounded, color: Colors.white, size: 36),
                    const SizedBox(width: 8),
                    Text(
                      heartRateBpm != null ? '$heartRateBpm' : '--',
                      style: const TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 5),
                      child: Text(
                        'BPM',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFD6EEF6),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            aiStatusLabel ?? 'Normal',
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'SpO₂: ${spo2Pct != null ? "$spo2Pct%" : "--"}'
                            '${batteryPct != null ? " · Bat $batteryPct%" : ""}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 11, color: Color(0xFFD6EEF6)),
                          ),
                          if (lastSyncLabel != null)
                            Text(
                              'Disinkronkan $lastSyncLabel',
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontSize: 10.5, color: Color(0xFFC0E5F1)),
                            ),
                        ],
                      ),
                    ),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.watch_off_rounded,
                          size: 32,
                          color: MedifirstColors.textMuted.withValues(alpha: 0.75),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                '-- BPM  ·  SpO₂ -- %',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: MedifirstColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                errorMessage ??
                                    'Smartwatch tidak terhubung. Hubungkan smartwatch BLE untuk data vital real-time.',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: MedifirstColors.textMuted,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: ElevatedButton.icon(
                            key: const Key('smartwatch_connect_ble_btn'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: MedifirstColors.brandPrimary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _isScanning ? null : onConnectPressed,
                            icon: _isScanning
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.bluetooth_searching_rounded, size: 17),
                            label: Text(
                              _isScanning ? 'Memindai BLE...' : 'Hubungkan Smartwatch',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: onTapCard,
                          child: const Text('Detail →', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
