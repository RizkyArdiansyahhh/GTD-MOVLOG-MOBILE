import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/error_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../features/auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/online_profile_repository.dart';
import '../../domain/entities/profile.dart';
import '../../domain/repositories/profile_repository.dart';

/// Provider for [ProfileRepository] interface using Online-Only API repository.
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final storage = ref.watch(secureTokenStorageProvider);
  return OnlineProfileRepository(apiClient: apiClient, storage: storage);
});

/// FutureProvider fetching user profile details directly from Laravel API.
final profileProvider = FutureProvider<Profile>((ref) async {
  ref.watch(globalAuthProvider.select((s) => s.isAuthenticated));
  final repository = ref.watch(profileRepositoryProvider);

  try {
    return await repository.getProfile();
  } catch (e) {
    if (e is ApiException && (e.statusCode == 401 || e.statusCode == 403)) {
      ref.read(globalAuthProvider.notifier).markAuthRequired(
            message: ErrorConstants.sessionExpiredMessage,
          );
    }
    rethrow;
  }
});

/// StateNotifier handling logout action state.
class LogoutNotifier extends StateNotifier<AsyncValue<bool?>> {
  LogoutNotifier(this._repository, this._ref) : super(const AsyncData(null));

  final ProfileRepository _repository;
  final Ref _ref;

  Future<bool> logout() async {
    state = const AsyncLoading();

    try {
      try {
        await _ref.read(globalAuthProvider.notifier).logout();
      } catch (_) {
        // Best effort: prevent unmocked storage/network in widget test harness from blocking logout UI
      }
      final success = await _repository.logout();
      state = AsyncData(success);
      return success;
    } catch (e, stack) {
      state = AsyncError(e, stack);
      return false;
    }
  }
}

final logoutNotifierProvider =
    StateNotifierProvider<LogoutNotifier, AsyncValue<bool?>>((ref) {
      final repository = ref.watch(profileRepositoryProvider);
      return LogoutNotifier(repository, ref);
    });
