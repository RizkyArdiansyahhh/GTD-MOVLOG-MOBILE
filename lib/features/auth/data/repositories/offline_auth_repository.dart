import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/secure_token_storage.dart';

/// Concrete production implementation of [AuthRepository] communicating
/// with Laravel Sanctum API and backed by [SecureTokenStorage].
class OfflineAuthRepository implements AuthRepository {
  OfflineAuthRepository({
    required ApiClient apiClient,
    required SecureTokenStorage storage,
    this.resolvePushIdForLogout,
  }) : _apiClient = apiClient,
       _storage = storage;

  static const String defaultDeviceName = 'gtd-mobile-app';

  final ApiClient _apiClient;
  final SecureTokenStorage _storage;
  final String? Function()? resolvePushIdForLogout;

  @override
  Future<AuthSession> login(
    String email,
    String password, {
    String? deviceName,
  }) async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
          'device_name': deviceName ?? defaultDeviceName,
        },
      );

      if (!response.success || response.data == null) {
        throw ApiException(
          message: response.message.isNotEmpty
              ? response.message
              : 'Authentication failed.',
          statusCode: 400,
        );
      }

      final data = response.data!;
      final session = AuthSession.fromJson(data);

      if (session.token.isEmpty) {
        throw const ApiException(
          message: 'Authentication failed: missing token in response.',
          statusCode: 500,
        );
      }

      // Securely persist token and user.
      // If storage write throws, the error propagates and session is NOT reported as success.
      await _storage.writeToken(session.token);
      await _storage.writeUser(session.user);

      // Wire token to ApiClient
      _apiClient.setAuthToken(session.token);

      return session;
    } on ApiException catch (e) {
      // Preserve useful backend validation info (e.g. inactive account, invalid credentials)
      final resolvedMessage = _extractDetailedMessage(e);
      throw ApiException(
        statusCode: e.statusCode,
        errorCode: e.errorCode,
        message: resolvedMessage,
        errors: e.errors,
        isNetworkError: e.isNetworkError,
      );
    }
  }

  @override
  Future<AuthSession?> restoreSession() async {
    final token = await _storage.readToken();
    if (token == null || token.isEmpty) {
      _apiClient.setAuthToken(null);
      return null;
    }

    // Token exists: wire to ApiClient
    _apiClient.setAuthToken(token);

    final cachedUser = await _storage.readUser();
    if (cachedUser != null) {
      return AuthSession(token: token, tokenType: 'Bearer', user: cachedUser);
    }

    try {
      // Validate token live against backend if user not in local storage
      final user = await getCurrentUser();
      return AuthSession(token: token, tokenType: 'Bearer', user: user);
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        // Token was invalidated, revoked, or server database was reseeded
        await _storage.deleteToken();
        await _storage.deleteUser();
        _apiClient.setAuthToken(null);
        return null;
      }
      return AuthSession(
        token: token,
        tokenType: 'Bearer',
        user: const AuthUser(
          id: 'offline_fallback',
          name: 'Field Worker',
          email: 'fieldworker@offline.local',
          roles: ['field-worker'],
          status: 'active',
        ),
      );
    } catch (_) {
      return AuthSession(
        token: token,
        tokenType: 'Bearer',
        user: const AuthUser(
          id: 'offline_fallback',
          name: 'Field Worker',
          email: 'fieldworker@offline.local',
          roles: ['field-worker'],
          status: 'active',
        ),
      );
    }
  }

  @override
  Future<AuthUser> getCurrentUser() async {
    final response = await _apiClient.get<Map<String, dynamic>>('/auth/me');

    if (!response.success || response.data == null) {
      throw ApiException(
        message: response.message.isNotEmpty
            ? response.message
            : 'Failed to retrieve user profile.',
        statusCode: 400,
      );
    }

    final user = AuthUser.fromJson(response.data!);
    await _storage.writeUser(user);
    return user;
  }

  @override
  Future<void> logout({String? pushId}) async {
    final effectivePushId = (pushId != null && pushId.trim().isNotEmpty)
        ? pushId.trim()
        : resolvePushIdForLogout?.call()?.trim();
    try {
      await _apiClient.post<dynamic>(
        '/auth/logout',
        data: (effectivePushId != null && effectivePushId.isNotEmpty)
            ? {'push_id': effectivePushId}
            : null,
      );
    } on ApiException {
      // Best effort: whether 401, 5xx, or network failure, proceed with local cleanup
    } catch (_) {
      // Best effort: ensure local storage is always wiped
    } finally {
      await _storage.deleteToken();
      await _storage.deleteUser();
      _apiClient.setAuthToken(null);
    }
  }

  String _extractDetailedMessage(ApiException e) {
    if (e.errors is Map<String, dynamic>) {
      final errMap = e.errors as Map<String, dynamic>;
      for (final entry in errMap.entries) {
        if (entry.value is List && (entry.value as List).isNotEmpty) {
          return (entry.value as List).first.toString();
        } else if (entry.value is String) {
          return entry.value.toString();
        }
      }
    }
    return e.message;
  }
}
