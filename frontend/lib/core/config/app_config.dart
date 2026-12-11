/// Build-time configuration (SPEC R-16).
///
/// Override with:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
class AppConfig {
  const AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );
}
