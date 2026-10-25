import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../domain/entities/auth_user.dart';

/// Contract for secure token and authenticated user storage.
abstract class SecureTokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();

  Future<AuthUser?> readUser();
  Future<void> writeUser(AuthUser user);
  Future<void> deleteUser();

  Future<void> clear();
}

/// Production implementation of [SecureTokenStorage] backed by [FlutterSecureStorage].
class FlutterSecureTokenStorage implements SecureTokenStorage {
  FlutterSecureTokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String tokenKey = 'gtd_auth_token';
  static const String userKey = 'gtd_auth_user_json';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() async {
    return _storage.read(key: tokenKey);
  }

  @override
  Future<void> writeToken(String token) async {
    await _storage.write(key: tokenKey, value: token);
  }

  @override
  Future<void> deleteToken() async {
    await _storage.delete(key: tokenKey);
  }

  @override
  Future<AuthUser?> readUser() async {
    final raw = await _storage.read(key: userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AuthUser.fromJson(decoded);
      }
    } catch (_) {
      // In case of corrupted cached JSON, ignore gracefully
    }
    return null;
  }

  @override
  Future<void> writeUser(AuthUser user) async {
    final encoded = jsonEncode(user.toJson());
    await _storage.write(key: userKey, value: encoded);
  }

  @override
  Future<void> deleteUser() async {
    await _storage.delete(key: userKey);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: tokenKey);
    await _storage.delete(key: userKey);
  }
}

/// In-memory implementation of [SecureTokenStorage] for deterministic testing.
class InMemorySecureTokenStorage implements SecureTokenStorage {
  final Map<String, String> _storage = {};

  static const String tokenKey = 'gtd_auth_token';
  static const String userKey = 'gtd_auth_user_json';

  @override
  Future<String?> readToken() async => _storage[tokenKey];

  @override
  Future<void> writeToken(String token) async {
    _storage[tokenKey] = token;
  }

  @override
  Future<void> deleteToken() async {
    _storage.remove(tokenKey);
  }

  @override
  Future<AuthUser?> readUser() async {
    final raw = _storage[userKey];
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AuthUser.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<void> writeUser(AuthUser user) async {
    _storage[userKey] = jsonEncode(user.toJson());
  }

  @override
  Future<void> deleteUser() async {
    _storage.remove(userKey);
  }

  @override
  Future<void> clear() async {
    _storage.remove(tokenKey);
    _storage.remove(userKey);
  }
}
