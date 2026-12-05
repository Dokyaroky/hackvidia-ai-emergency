import 'package:web/web.dart' as web;

String resolvePlatformApiBaseUrl() {
  const configured = String.fromEnvironment('API_BASE_URL', defaultValue: '');
  final loc = web.window.location;
  final host = loc.hostname;
  final proto = loc.protocol; // 'http:' or 'https:'

  // If explicitly built for a remote HTTPS production server (e.g. HF Spaces), honor it
  if (configured.isNotEmpty &&
      !configured.contains('127.0.0.1') &&
      !configured.contains('localhost')) {
    return configured;
  }
  // When accessed over LAN IP (e.g. http://192.168.0.104:8080), point directly to :8000 on that host
  if (host.isNotEmpty) {
    return '$proto//$host:8000';
  }
  return configured.isNotEmpty ? configured : 'http://127.0.0.1:8000';
}
