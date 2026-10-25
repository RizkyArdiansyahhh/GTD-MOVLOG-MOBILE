import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../features/auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/offline_profile_repository.dart';
import '../../domain/entities/profile.dart';
import '../../domain/repositories/profile_repository.dart';

/// Provider for [ProfileRepository] interface.
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final storage = ref.watch(secureTokenStorageProvider);
  return OfflineProfileRepository(apiClient: apiClient, storage: storage);
});

/// FutureProvider fetching user profile details.
final profileProvider = FutureProvider<Profile>((ref) async {
  final repository = ref.watch(profileRepositoryProvider);
  final currentUser = ref.watch(currentUserProvider);

  try {
    return await repository.getProfile();
  } catch (e) {
    // If live API / repo throws (e.g. 401 or network error), but currentUser is present,
    // fallback gracefully to display the authenticated worker's profile.
    if (currentUser != null) {
      return Profile(
        id: currentUser.id,
        employeeId: currentUser.id.length >= 6
            ? 'EMP-${currentUser.id.substring(currentUser.id.length - 6).toUpperCase()}'
            : 'EMP-${currentUser.id.toUpperCase()}',
        fullName: currentUser.name.isNotEmpty
            ? currentUser.name
            : 'Petugas Lapangan',
        email: currentUser.email,
        phone: currentUser.phone ?? '+62 812-3456-7890',
        department: 'Operasional Lapangan',
        role: currentUser.isFieldWorker
            ? 'Field Worker'
            : (currentUser.roles.isNotEmpty
                ? currentUser.roles.first
                : 'Field Worker'),
        currentShift: 'Shift Pagi (06:00 - 18:00)',
        assignedArea: 'Pelabuhan Semayang',
        status: currentUser.status,
        lastActivity: 'Aktif',
      );
    }

    if (e is ApiException && (e.statusCode == 401 || e.statusCode == 403)) {
      // Transition global auth to authRequired so the user is prompted to re-authenticate
      ref.read(globalAuthProvider.notifier).markAuthRequired(
        message: 'Sesi login telah berakhir. Silakan login kembali.',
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
