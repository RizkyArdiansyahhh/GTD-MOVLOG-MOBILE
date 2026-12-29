import '../../../assignments/domain/entities/assignment.dart';
import '../../../assignments/domain/repositories/assignment_repository.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/recent_activity.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Direct Laravel API implementation of [DashboardRepository] for Online-Only Mode.
///
/// Computes summary KPIs and recent activities from live server sessions without
/// falling back to stale SQLite data.
class OnlineDashboardRepository implements DashboardRepository {
  OnlineDashboardRepository({
    required AssignmentRepository assignmentRepository,
    this.currentUserId,
    DateTime Function()? clock,
  }) : _assignmentRepository = assignmentRepository,
       _clock = clock ?? DateTime.now;

  final AssignmentRepository _assignmentRepository;
  final String? currentUserId;
  final DateTime Function() _clock;

  @override
  Future<DashboardSummary> getDashboardSummary() async {
    final assignments = await _assignmentRepository.getAssignments();

    final total = assignments.length;
    final completedTotal =
        assignments.where((s) => s.isCompletedForUser(currentUserId)).length;
    final inTransit = assignments.where((s) {
      if (s.isCompletedForUser(currentUserId)) return false;
      final st = s.status.toLowerCase();
      return st == 'in_transit' || st == 'in_progress' || st == 'active';
    }).length;
    final pending = assignments
        .where(
          (s) =>
              !s.isCompletedForUser(currentUserId) &&
              s.status.toLowerCase() == 'pending',
        )
        .length;

    final today = _clock().toLocal();
    final deliveredToday = assignments.where((s) {
      if (!s.isCompletedForUser(currentUserId)) return false;
      if (s.syncedAt == null) return true;
      try {
        final completionDate = DateTime.parse(s.syncedAt!).toLocal();
        return completionDate.year == today.year &&
            completionDate.month == today.month &&
            completionDate.day == today.day;
      } catch (_) {
        return false;
      }
    }).length;

    return DashboardSummary(
      totalShipments: total,
      inTransitCount: inTransit,
      deliveredTodayCount: deliveredToday,
      pendingPickupCount: pending,
      assignedDeliveriesCount: total,
      completedDeliveriesCount: completedTotal,
    );
  }

  @override
  Future<List<RecentActivity>> getRecentActivities() async {
    final assignments = await _assignmentRepository.getAssignments();

    return assignments.map((s) {
      final displayStatus =
          s.isCompletedForUser(currentUserId) ? 'completed' : s.status;
      return RecentActivity(
        id: s.id,
        waybillNumber: s.assignmentNumber,
        origin: s.cargoName ?? s.title,
        destination: s.customerName ?? s.location,
        status: displayStatus,
        timestamp: s.syncedAt ?? 'Baru saja',
      );
    }).toList();
  }
}
