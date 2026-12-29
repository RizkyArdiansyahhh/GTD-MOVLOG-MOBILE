import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/data/datasources/secure_token_storage.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../domain/entities/profile.dart';
import '../../domain/repositories/profile_repository.dart';

/// Direct Laravel API implementation of [ProfileRepository] for Online-Only Mode.
///
/// Queries `GET /api/v1/auth/me` directly and propagates network/server errors
/// instead of silently serving stale cached profile details.
class OnlineProfileRepository implements ProfileRepository {
  OnlineProfileRepository({
    required ApiClient apiClient,
    required SecureTokenStorage storage,
  })  : _apiClient = apiClient,
        _storage = storage;

  final ApiClient _apiClient;
  final SecureTokenStorage _storage;

  @override
  Future<Profile> getProfile() async {
    if (_apiClient.authToken == null || _apiClient.authToken!.isEmpty) {
      final token = await _storage.readToken();
      if (token != null && token.isNotEmpty) {
        _apiClient.setAuthToken(token);
      } else {
        throw const ApiException(
          statusCode: 401,
          message: 'Unauthenticated. Silakan login kembali.',
        );
      }
    }

    try {
      final response = await _apiClient.get<Map<String, dynamic>>('/auth/me');
      if (!response.success || response.data == null) {
        throw ApiException(
          message: response.message.isNotEmpty
              ? response.message
              : 'Gagal memuat profil pengguna dari server.',
        );
      }

      final authUser = AuthUser.fromJson(response.data!);
      await _storage.writeUser(authUser);
      return _mapAuthUserToProfile(authUser);
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _storage.deleteToken();
        await _storage.deleteUser();
        _apiClient.setAuthToken(null);
      }
      rethrow;
    }
  }

  @override
  Future<bool> logout() async {
    try {
      await _apiClient.post('/auth/logout');
    } catch (_) {
      // Best-effort remote revocation before clearing local session token
    }
    await _storage.clear();
    _apiClient.setAuthToken(null);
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
      fullName: user.name.isNotEmpty ? user.name : 'Petugas Lapangan',
      email: user.email,
      phone: user.phone ?? '-',
      department: 'Operasional Lapangan',
      role: role,
      currentShift: 'Shift Operasional',
      assignedArea: 'Pelabuhan & Logistik',
      status: user.status,
      lastActivity: 'Online',
    );
  }
}
