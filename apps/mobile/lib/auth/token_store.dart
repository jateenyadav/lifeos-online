import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The session token, plus the signed-in account so the app can open
/// signed in without waiting for the server (it may be asleep or offline).
abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String token);

  /// Removes the token and the remembered account.
  Future<void> delete();
  Future<String?> readAccount();
  Future<void> writeAccount(String accountJson);
}

class SecureTokenStore implements TokenStore {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const _key = 'lifeos_session';
  static const _accountKey = 'lifeos_account';
  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  @override
  Future<void> delete() async {
    await _storage.delete(key: _key);
    await _storage.delete(key: _accountKey);
  }

  @override
  Future<String?> readAccount() => _storage.read(key: _accountKey);
  @override
  Future<void> writeAccount(String accountJson) =>
      _storage.write(key: _accountKey, value: accountJson);
}
