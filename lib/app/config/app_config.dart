/// Run with: flutter run -d chrome --dart-define=APP_ENV=mock
/// or:       --dart-define=APP_ENV=remote --dart-define=API_BASE_URL=https://host/api/v1/
enum AppEnvironment { mock, remote }

class AppConfig {
  AppConfig._();

  static const String _env =
      String.fromEnvironment('APP_ENV', defaultValue: 'mock');

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/v1/',
  );

  /// Base URL with exactly one trailing slash (Dio joins relative paths).
  static String get normalizedApiBaseUrl =>
      apiBaseUrl.endsWith('/') ? apiBaseUrl : '$apiBaseUrl/';

  static AppEnvironment get environment =>
      _env == 'remote' ? AppEnvironment.remote : AppEnvironment.mock;

  static bool get isMock => environment == AppEnvironment.mock;
}
