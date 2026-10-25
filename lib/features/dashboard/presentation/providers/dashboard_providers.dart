import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../assignments/data/repositories/offline_assignment_repository.dart';
import '../../../assignments/domain/entities/assignment.dart';
import '../../../assignments/presentation/providers/assignment_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/offline_dashboard_repository.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/recent_activity.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Provider for [DashboardRepository] interface, defaulting to [OfflineDashboardRepository].
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final apiClient = ref.watch(apiClientProvider);
  final assignmentRepo = ref.watch(assignmentRepositoryProvider);
  return OfflineDashboardRepository(
    db: db,
    apiClient: apiClient,
    assignmentRepository: assignmentRepo is OfflineAssignmentRepository
        ? assignmentRepo
        : OfflineAssignmentRepository(db, apiClient: apiClient),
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
final activeAssignmentProvider = Provider<Assignment?>((ref) {
  final assignmentsAsync = ref.watch(assignmentListProvider);
  final list = assignmentsAsync.valueOrNull;
  if (list == null || list.isEmpty) return null;

  return list.firstWhere(
    (a) =>
        a.status.toLowerCase() == 'in_transit' ||
        a.status.toLowerCase() == 'in_progress',
    orElse: () => list.first,
  );
});
