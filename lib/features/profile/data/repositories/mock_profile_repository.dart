import '../../domain/entities/profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/mock/mock_profile_data.dart';

/// Concrete mock implementation of [ProfileRepository].
class MockProfileRepository implements ProfileRepository {
  MockProfileRepository({this.shouldThrowError = false});

  final bool shouldThrowError;

  @override
  Future<Profile> getProfile() async {
    await Future.delayed(const Duration(milliseconds: 600));

    if (shouldThrowError) {
      throw Exception('Unable to load user profile. Please check connection.');
    }

    return MockProfileData.profile;
  }

  @override
  Future<bool> logout() async {
    await Future.delayed(const Duration(milliseconds: 600));

    if (shouldThrowError) {
      throw Exception('Logout failed. Please try again.');
    }

    return true;
  }
}
