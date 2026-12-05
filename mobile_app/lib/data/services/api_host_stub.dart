String resolvePlatformApiBaseUrl() {
  const configured = String.fromEnvironment('API_BASE_URL', defaultValue: '');
  if (configured.isNotEmpty) return configured;
  return 'http://127.0.0.1:8000';
}
