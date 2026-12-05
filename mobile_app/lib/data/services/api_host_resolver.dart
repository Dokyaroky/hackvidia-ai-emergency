import 'api_host_stub.dart' if (dart.library.js_interop) 'api_host_web.dart' as impl;

/// Resolves the FastAPI backend URL automatically so opening the Flutter app
/// on another laptop/phone over LAN (e.g. http://192.168.0.104:8080) talks to
/// http://192.168.0.104:8000 without manual IP configuration.
String resolveDefaultApiBaseUrl() => impl.resolvePlatformApiBaseUrl();
