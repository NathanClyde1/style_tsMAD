import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the user's theme choice in encrypted platform-backed storage.
///
/// On Android, FlutterSecureStorage uses Android Keystore-backed encryption.
/// Only the small preference value is stored here; accounts and outfits remain
/// in SQLite.
class ThemePrefs {
  static const _key = 'app_theme_mode';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// Returns true for dark mode. Dark is the default on first launch.
  static Future<bool> loadThemeMode() async {
    final value = await _storage.read(key: _key);
    return value != 'light';
  }

  /// Saves exactly the values required by the lab: 'dark' or 'light'.
  static Future<void> saveThemeMode(bool isDarkMode) {
    return _storage.write(
      key: _key,
      value: isDarkMode ? 'dark' : 'light',
    );
  }
}
