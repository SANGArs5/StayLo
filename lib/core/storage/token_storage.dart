import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure Token & Session Storage
///
/// Uses Keychain on iOS, KeyStore on Android, and encrypted credentials on Desktop/Web.
/// Never stores access tokens or refresh tokens in insecure SharedPreferences.
class TokenStorage {
  static const String _keyAccessToken = 'staylo_access_token';
  static const String _keyRefreshToken = 'staylo_refresh_token';
  static const String _keyUserJson = 'staylo_user_data';
  static const String _keyRememberMe = 'staylo_remember_me';

  final FlutterSecureStorage _storage;

  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
            );

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _keyAccessToken, value: accessToken);
    await _storage.write(key: _keyRefreshToken, value: refreshToken);
  }

  Future<String?> getAccessToken() async {
    return await _storage.read(key: _keyAccessToken);
  }

  Future<String?> getRefreshToken() async {
    return await _storage.read(key: _keyRefreshToken);
  }

  Future<void> saveUserJson(String userJson) async {
    await _storage.write(key: _keyUserJson, value: userJson);
  }

  Future<String?> getUserJson() async {
    return await _storage.read(key: _keyUserJson);
  }

  Future<void> setRememberMe(bool value) async {
    await _storage.write(key: _keyRememberMe, value: value.toString());
  }

  Future<bool> getRememberMe() async {
    final value = await _storage.read(key: _keyRememberMe);
    return value == 'true';
  }

  /// Complete security clear on logout or token compromise
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
