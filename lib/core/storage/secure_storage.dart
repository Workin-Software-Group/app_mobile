import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _keyAccessToken = 'access_token';
  static const _keyRefreshToken = 'refresh_token';
  static const _keyUserId = 'user_id';
  static const _keyUserType = 'user_type';

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _storage.write(key: _keyAccessToken, value: accessToken),
      _storage.write(key: _keyRefreshToken, value: refreshToken),
    ]);
  }

  static Future<String?> getAccessToken() =>
      _storage.read(key: _keyAccessToken);
  static Future<String?> getRefreshToken() =>
      _storage.read(key: _keyRefreshToken);

  static Future<void> saveUserInfo({
    required String id,
    required String type,
  }) async {
    await Future.wait([
      _storage.write(key: _keyUserId, value: id),
      _storage.write(key: _keyUserType, value: type),
    ]);
  }

  static Future<String?> getUserId() => _storage.read(key: _keyUserId);
  static Future<String?> getUserType() => _storage.read(key: _keyUserType);

  static const _keyLoginGoogle = 'login_google';

  static Future<void> setLoginGoogle(bool v) =>
      _storage.write(key: _keyLoginGoogle, value: v.toString());

  static Future<bool> isLoginGoogle() async =>
      await _storage.read(key: _keyLoginGoogle) == 'true';

  static Future<void> clear() async => _storage.deleteAll();
}
