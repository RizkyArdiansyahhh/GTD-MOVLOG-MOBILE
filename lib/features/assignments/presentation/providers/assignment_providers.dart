import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/offline_assignment_repository.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/repositories/assignment_repository.dart';

/// Provider for [AssignmentRepository] interface, defaulting to [OfflineAssignmentRepository].
final assignmentRepositoryProvider = Provider<AssignmentRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final apiClient = ref.watch(apiClientProvider);
  return OfflineAssignmentRepository(db, apiClient: apiClient);
});

/// FutureProvider for fetching operational assignments list.
/// Pulls latest state from API when online and seamlessly serves cached Drift data offline.
final assignmentListProvider = FutureProvider<List<Assignment>>((ref) async {
  ref.watch(globalAuthProvider.select((s) => s.isAuthenticated));
  final repository = ref.watch(assignmentRepositoryProvider);
  try {
    await repository.refreshAssignments();
  } catch (_) {
    // Offline fallback: serve cached local records
  }
  return repository.getAssignments();
});

/// Family FutureProvider for fetching single assignment details.
/// Refreshes session and checkpoints from API when online and seamlessly serves cached Drift data offline.
final assignmentDetailProvider = FutureProvider.family<Assignment, String>((
  ref,
  id,
) async {
  final repository = ref.watch(assignmentRepositoryProvider);
  try {
    await repository.refreshAssignmentById(id);
  } catch (_) {
    // Offline fallback: serve cached local record
  }
  return repository.getAssignmentById(id);
});
