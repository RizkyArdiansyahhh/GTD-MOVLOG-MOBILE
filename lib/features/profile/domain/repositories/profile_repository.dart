import '../entities/profile.dart';

/// Abstract domain repository contract for User Profile operations.
abstract class ProfileRepository {
  /// Fetches the user profile details.
  Future<Profile> getProfile();

  /// Logs out the user from the current session.
  Future<bool> logout();
}
