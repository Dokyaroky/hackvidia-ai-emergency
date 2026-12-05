import 'gps_helper.dart';

Future<GpsFix> capturePlatformGps() async {
  return const GpsFix(
    lat: -6.8915,
    lng: 107.6107,
    label: 'Kawasan Kampus Pilot (Bandung)',
    isLiveGps: false,
  );
}

void openPlatformMapsRoute(double lat, double lng) {
  // No-op in headless widget tests
}
