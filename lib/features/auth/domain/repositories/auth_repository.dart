import '../entities/auth_session.dart';
import '../entities/auth_user.dart';

/// Contract for Authentication repository communicating with Laravel Sanctum API
/// and managing secure token persistence.
abstract class AuthRepository {
  /// Authenticates with the backend via POST /api/v1/auth/login.
  /// On success, writes token and user to secure storage and configures ApiClient.
  Future<AuthSession> login(
    String email,
    String password, {
    String? deviceName,
  });

  /// Restores session from secure storage upon app launch/restart.
  /// If token exists, sets token in ApiClient and returns cached session.
  /// If missing, returns null and ensures ApiClient token is clear.
  Future<AuthSession?> restoreSession();

  /// Retrieves authenticated user profile from GET /api/v1/auth/me.
  /// Updates local user cache upon success.
  Future<AuthUser> getCurrentUser();

  /// Logs out by revoking token on server via POST /api/v1/auth/logout,
  /// clears local secure storage, and clears ApiClient auth token.
  /// Never purges offline outbox data.
  Future<void> logout();
}
