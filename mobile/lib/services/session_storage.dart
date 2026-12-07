import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionStorage {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'access_token';

  // Store the access token securely.
  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  // Retrieve the previously stored access token.
  Future<String?> readToken() async {
    return _storage.read(key: _tokenKey);
  }

  // Remove the stored session.
  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
  }
}
