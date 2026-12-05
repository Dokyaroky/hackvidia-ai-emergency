import 'gps_helper_stub.dart' if (dart.library.js_interop) 'gps_helper_web.dart' as impl;

class GpsFix {
  const GpsFix({
    required this.lat,
    required this.lng,
    required this.label,
    required this.isLiveGps,
  });

  final double lat;
  final double lng;
  final String label;
  final bool isLiveGps;
}

/// Captures real device GPS (with 4s timeout & safe fallback so SOS never stalls).
Future<GpsFix> captureDeviceGps() => impl.capturePlatformGps();

/// Opens Google Maps turn-by-turn navigation to [lat], [lng].
void openGoogleMapsRoute(double lat, double lng) => impl.openPlatformMapsRoute(lat, lng);
