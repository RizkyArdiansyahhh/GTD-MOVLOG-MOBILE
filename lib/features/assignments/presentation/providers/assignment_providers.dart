import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/sync_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/online_assignment_repository.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/repositories/assignment_repository.dart';

/// Provider for [AssignmentRepository] interface using Online-Only API repository.
final assignmentRepositoryProvider = Provider<AssignmentRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return OnlineAssignmentRepository(apiClient);
});

/// FutureProvider for fetching operational assignments list directly from Laravel API.
final assignmentListProvider = FutureProvider<List<Assignment>>((ref) async {
  ref.watch(globalAuthProvider.select((s) => s.isAuthenticated));
  final repository = ref.watch(assignmentRepositoryProvider);
  return repository.getAssignments();
});

/// Family FutureProvider for fetching single assignment details directly from Laravel API.
final assignmentDetailProvider = FutureProvider.family<Assignment, String>((
  ref,
  id,
) async {
  ref.watch(globalAuthProvider.select((s) => s.isAuthenticated));
  final repository = ref.watch(assignmentRepositoryProvider);
  return repository.getAssignmentById(id);
});
