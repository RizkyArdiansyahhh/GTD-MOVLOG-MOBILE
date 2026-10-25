import 'package:flutter/foundation.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/data/datasources/secure_token_storage.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../domain/entities/profile.dart';
import '../../domain/repositories/profile_repository.dart';

/// Real API and offline-first persistent implementation of [ProfileRepository].
///
/// Workflow:
/// 1. Online: Queries `GET /api/v1/auth/me` via [ApiClient].
///    - Caches latest [AuthUser] into [SecureTokenStorage].
///    - Maps server user data to [Profile] domain entity.
/// 2. Offline: Catches network exceptions and falls back to cached [AuthUser]
///    stored in [SecureTokenStorage].
/// 3. Auth Expiration: Rethrows HTTP 401 [ApiException] so auth state machine
///    transitions to unauthenticated/auth-required.
/// 4. Logout: Dispatches best-effort `POST /api/v1/auth/logout`, clears secure storage.
class OfflineProfileRepository implements ProfileRepository {
  OfflineProfileRepository({
    required ApiClient apiClient,
    required SecureTokenStorage storage,
  }) : _apiClient = apiClient,
       _storage = storage;

  final ApiClient _apiClient;
  final SecureTokenStorage _storage;

  @override
  Future<Profile> getProfile() async {
    // 0. Ensure ApiClient has the auth token from storage if not already set
    if (_apiClient.authToken == null || _apiClient.authToken!.isEmpty) {
      final token = await _storage.readToken();
      if (token != null && token.isNotEmpty) {
        _apiClient.setAuthToken(token);
      } else {
        // No token present: serve cached user if available
        final cachedUser = await _storage.readUser();
        if (cachedUser != null) {
          return _mapAuthUserToProfile(cachedUser);
        }
        throw const ApiException(
          statusCode: 401,
          message: 'Unauthenticated. Silakan login kembali.',
        );
      }
    }

    // 1. Attempt fresh fetch from live API
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        '/auth/me',
      );
      if (response.data != null) {
        final authUser = AuthUser.fromJson(response.data!);
        // Refresh persistent secure cache
        await _storage.writeUser(authUser);
        return _mapAuthUserToProfile(authUser);
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        // Token revoked or expired: clear stale token so it is not resent
        await _storage.deleteToken();
        _apiClient.setAuthToken(null);

        // If local cached user exists, fall back gracefully to display user details
        final cachedUser = await _storage.readUser();
        if (cachedUser != null) {
          return _mapAuthUserToProfile(cachedUser);
        }

        // Propagate so auth machine can handle re-login
        rethrow;
      }
      // For network connection failures / 5xx errors, fall back to offline cache
      debugPrint(
        '[OfflineProfileRepository] Live profile fetch failed (${e.statusCode}): ${e.message}. Using offline cache.',
      );
    } catch (e) {
      debugPrint(
        '[OfflineProfileRepository] Unexpected error: $e. Using offline cache.',
      );
    }

    // 2. Offline fallback: read cached AuthUser from SecureTokenStorage
    final cachedUser = await _storage.readUser();
    if (cachedUser != null) {
      return _mapAuthUserToProfile(cachedUser);
    }

    // 3. If neither live API nor local secure cache is available, throw descriptive error
    throw ApiException(
      message:
          'Profil pengguna tidak tersedia secara offline. Silakan hubungkan internet.',
      isNetworkError: true,
    );
  }

  @override
  Future<bool> logout() async {
    try {
      await _apiClient.post('/api/v1/auth/logout');
    } catch (_) {
      // Best-effort network notification: failure to reach server should not block local logout
    }
    await _storage.clear();
    return true;
  }

  Profile _mapAuthUserToProfile(AuthUser user) {
    final role = user.roles.isNotEmpty
        ? (user.isFieldWorker ? 'Field Worker' : user.roles.first)
        : 'Field Worker';
    final employeeId = user.id.length >= 6
        ? 'EMP-${user.id.substring(user.id.length - 6).toUpperCase()}'
        : 'EMP-${user.id.toUpperCase()}';

    return Profile(
      id: user.id,
      employeeId: employeeId,
      fullName: user.name.isNotEmpty ? user.name : 'Pengguna GTD',
      email: user.email,
      phone: user.phone ?? '+62 812-3456-7890',
      department: 'Operasional Lapangan',
      role: role,
      currentShift: 'Shift Pagi (06:00 - 18:00)',
      assignedArea: 'Pelabuhan Semayang',
      status: user.status,
      lastActivity: 'Aktif',
    );
  }
}
