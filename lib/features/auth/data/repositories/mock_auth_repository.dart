import '../../domain/entities/auth_session.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// Mock implementation of [AuthRepository] for testing UI/UX states.
class MockAuthRepository implements AuthRepository {
  static const mockUser = AuthUser(
    id: 'mock_user_1',
    name: 'Mock User',
    email: 'user@example.com',
    roles: ['field-worker'],
    status: 'active',
  );

  @override
  Future<AuthSession> login(
    String email,
    String password, {
    String? deviceName,
  }) async {
    // Simulate network delay for UX testing
    await Future.delayed(const Duration(milliseconds: 600));

    // Simple validation rule for UI/UX testing:
    // Reject if password is 'invalid' or 'error'
    if (password == 'invalid' || password == 'error') {
      throw Exception('Invalid username or password. Please try again.');
    }

    return const AuthSession(
      token: 'mock_token',
      tokenType: 'Bearer',
      user: mockUser,
    );
  }

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<AuthUser> getCurrentUser() async => mockUser;

  @override
  Future<void> logout() async {}
}
