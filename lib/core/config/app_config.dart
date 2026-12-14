/// Build-time configuration. Override with --dart-define, e.g.
///   flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://10.0.2.2:5080
class AppConfig {
  AppConfig._();

  /// Backend host (no trailing slash). The backend serves routes under `/api`
  /// with no versioning. 10.0.2.2 is the host machine as seen from the Android emulator.
  static const apiBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:5080');

  /// When true every repository uses in-memory mock data, so the app runs
  /// with no backend at all. Default: true (skeleton mode).
  static const useMock = bool.fromEnvironment('USE_MOCK', defaultValue: true);

  static const appVersion = '1.0.0';

  /// Backend `ClientType`. The current login routes no longer take it (kept for reference).
  static const clientType = 'Mobile';

  static const connectTimeout = Duration(seconds: 15);
  static const receiveTimeout = Duration(seconds: 20);

  /// GSR018 / backend appsettings: 4 digits, 180 s expiry.
  static const otpLength = 4;
  static const otpExpiry = Duration(seconds: 180);

  /// GSR014: minimum password length.
  static const minPasswordLength = 12;

  /// Contact us (UC019).
  static const maxAttachments = 5;
  static const maxAttachmentBytes = 3 * 1024 * 1024; // GSR09
  static const allowedAttachmentExtensions = [
    'jpg', 'jpeg', 'png', 'pdf', 'pptx', 'doc', 'docx',
  ];
}
