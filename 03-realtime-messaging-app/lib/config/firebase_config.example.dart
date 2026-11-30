/// Example Firebase Realtime Database configuration.
///
/// Copy this file to `lib/config/firebase_config.dart` (which is gitignored)
/// and replace [databaseUrl] with your Firebase Realtime Database URL.
///
/// To get a free Firebase Realtime Database URL:
/// 1. Open https://console.firebase.google.com/ and create/select a project.
/// 2. Go to Build -> Realtime Database -> Create Database.
/// 3. Start in Test Mode (for quick classroom/demo testing) and copy the URL.
class FirebaseConfig {
  FirebaseConfig._();

  /// Placeholder URL detected by the app to show the setup banner.
  static const String placeholderUrl =
      'https://YOUR-PROJECT-ID-default-rtdb.firebaseio.com';

  /// Replace with your Firebase Realtime Database URL, e.g.:
  /// 'https://my-chat-app-default-rtdb.firebaseio.com'
  static const String databaseUrl = placeholderUrl;

  /// Returns true when [databaseUrl] has not been configured yet.
  static bool get isPlaceholder {
    final trimmed = databaseUrl.trim();
    return trimmed.isEmpty ||
        trimmed == placeholderUrl ||
        trimmed.contains('YOUR-PROJECT-ID');
  }

  /// Normalized base URL without a trailing slash.
  static String get normalizedBaseUrl {
    final trimmed = databaseUrl.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}
