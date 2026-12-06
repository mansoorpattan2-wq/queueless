class AppConfig {
  static const apiBaseUrl = String.fromEnvironment('QUEUELESS_API_URL');
  static const healthPath = '/health';
  static const requestsPath = '/queue-requests';
  static bool get hasBackend => apiBaseUrl.trim().isNotEmpty;
}
