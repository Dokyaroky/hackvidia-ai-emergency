import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'gps_helper.dart';

const GpsFix _fallbackFix = GpsFix(
  lat: -6.8915,
  lng: 107.6107,
  label: 'Kawasan Kampus Pilot (Bandung)',
  isLiveGps: false,
);

Future<GpsFix> capturePlatformGps() async {
  final completer = Completer<GpsFix>();
  try {
    final geo = web.window.navigator.geolocation;
    geo.getCurrentPosition(
      ((web.GeolocationPosition pos) {
        if (completer.isCompleted) return;
        final lat = pos.coords.latitude.toDouble();
        final lng = pos.coords.longitude.toDouble();
        completer.complete(
          GpsFix(
            lat: lat,
            lng: lng,
            label: 'GPS Langsung (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)})',
            isLiveGps: true,
          ),
        );
      }).toJS,
      ((web.GeolocationPositionError _) {
        if (!completer.isCompleted) completer.complete(_fallbackFix);
      }).toJS,
      web.PositionOptions(
        enableHighAccuracy: true,
        timeout: 3500,
        maximumAge: 15000,
      ),
    );
  } catch (_) {
    if (!completer.isCompleted) completer.complete(_fallbackFix);
  }

  return completer.future.timeout(
    const Duration(seconds: 4),
    onTimeout: () => _fallbackFix,
  );
}

void openPlatformMapsRoute(double lat, double lng) {
  final url = 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';
  try {
    web.window.open(url, '_blank');
  } catch (_) {}
}
