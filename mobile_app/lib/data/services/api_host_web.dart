import 'package:web/web.dart' as web;

String resolvePlatformApiBaseUrl() {
  const configured = String.fromEnvironment('API_BASE_URL', defaultValue: '');
  final loc = web.window.location;
  final host = loc.hostname;
  final proto = loc.protocol; // 'http:' or 'https:'
  final port = loc.port;

  // If explicitly built for a remote HTTPS server, honor it
  if (configured.isNotEmpty &&
      !configured.contains('127.0.0.1') &&
      !configured.contains('localhost')) {
    return configured;
  }

  // Local separate Flutter dev server on :8080 -> talk to FastAPI on :8000 of the same LAN host
  if (port == '8080' && host.isNotEmpty) {
    return '$proto//$host:8000';
  }

  // Production / single-origin deployment (Hugging Face Spaces HTTPS, Cloud Run, or FastAPI :8000)
  if (loc.origin.isNotEmpty && loc.origin != 'null') {
    return loc.origin;
  }
  return configured.isNotEmpty ? configured : 'http://127.0.0.1:8000';
}
