import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../assignments/domain/entities/assignment.dart';
import '../../../assignments/presentation/providers/assignment_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/online_dashboard_repository.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/recent_activity.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Provider for [DashboardRepository] interface using Online-Only API repository.
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final assignmentRepo = ref.watch(assignmentRepositoryProvider);
  final userId = ref.watch(currentUserProvider)?.id;
  return OnlineDashboardRepository(
    assignmentRepository: assignmentRepo,
    currentUserId: userId,
  );
});

/// FutureProvider for fetching operations summary metrics.
final dashboardSummaryProvider = FutureProvider<DashboardSummary>((ref) async {
  ref.watch(globalAuthProvider);
  final repository = ref.watch(dashboardRepositoryProvider);
  return repository.getDashboardSummary();
});

/// FutureProvider for fetching recent activity feed items.
final recentActivitiesProvider = FutureProvider<List<RecentActivity>>((
  ref,
) async {
  ref.watch(globalAuthProvider);
  final repository = ref.watch(dashboardRepositoryProvider);
  return repository.getRecentActivities();
});

/// Provider for the primary active / in-progress assignment for the Dashboard banner.
///
/// Prioritizes actively running shipments (`in_transit`, `in_progress`, `active`),
/// falls back to the first non-completed assignment, and returns `null` when all
/// assignments are completed so completed work is never surfaced as an active task.
final activeAssignmentProvider = Provider<Assignment?>((ref) {
  final assignmentsAsync = ref.watch(assignmentListProvider);
  final userId = ref.watch(currentUserProvider)?.id;
  final list = assignmentsAsync.valueOrNull;
  if (list == null || list.isEmpty) return null;

  String normalize(String status) => status.toLowerCase().replaceAll('-', '_');

  for (final assignment in list) {
    if (assignment.isCompletedForUser(userId)) continue;
    final status = normalize(assignment.status);
    if (status == 'in_transit' ||
        status == 'in_progress' ||
        status == 'active') {
      return assignment;
    }
  }

  for (final assignment in list) {
    if (assignment.isCompletedForUser(userId)) continue;
    final status = normalize(assignment.status);
    if (status != 'completed' && status != 'delivered' && status != 'selesai') {
      return assignment;
    }
  }

  return null;
});
