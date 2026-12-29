import 'package:flutter/foundation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../assignments/data/repositories/offline_assignment_repository.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/recent_activity.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Real API and Drift SQLite-backed implementation of [DashboardRepository].
///
/// In accordance with Phase 5L.5 requirements:
/// - Zero duplicate tables: Dashboard metrics are derived directly from cached
///   assignment/session data stored in Drift SQLite.
/// - Online: Triggers background refresh of sessions from `/api/v1/sessions`
///   via [OfflineAssignmentRepository].
/// - Offline: Catches network errors gracefully and derives metrics from
///   cached SQLite data without crashing.
class OfflineDashboardRepository implements DashboardRepository {
  OfflineDashboardRepository({
    AppDatabase? db,
    ApiClient? apiClient,
    OfflineAssignmentRepository? assignmentRepository,
    DateTime Function()? clock,
  }) : _assignmentRepository =
           assignmentRepository ??
           (db != null
               ? OfflineAssignmentRepository(
                   db,
                   apiClient: apiClient ?? ApiClient(),
                 )
               : throw ArgumentError(
                   'Either db or assignmentRepository must be provided',
                 )),
       _clock = clock ?? DateTime.now;

  final OfflineAssignmentRepository _assignmentRepository;
  final DateTime Function() _clock;

  @override
  Future<DashboardSummary> getDashboardSummary() async {
    // 1. Attempt best-effort background pull from live Laravel API
    try {
      await _assignmentRepository.refreshAssignments(pruneStaleSessions: true);
    } on ApiException catch (e) {
      debugPrint(
        '[OfflineDashboardRepository] Live sessions refresh failed (${e.statusCode}): ${e.message}. Using cached SQLite metrics.',
      );
    } catch (e) {
      debugPrint(
        '[OfflineDashboardRepository] Unexpected refresh error: $e. Using cached SQLite metrics.',
      );
    }

    // 2. Read from Drift SQLite cache via AssignmentRepository
    final assignments = await _assignmentRepository.getAssignments();

    final total = assignments.length;
    final inTransit = assignments
        .where(
          (s) =>
              s.status.toLowerCase() == 'in_transit' ||
              s.status.toLowerCase() == 'in_progress' ||
              s.status.toLowerCase() == 'active',
        )
        .length;
    final completedTotal = assignments.where((s) {
      final st = s.status.toLowerCase();
      return st == 'delivered' || st == 'completed';
    }).length;
    final pending = assignments
        .where((s) => s.status.toLowerCase() == 'pending')
        .length;

    // Filter deliveredTodayCount strictly by current local calendar date
    final today = _clock().toLocal();
    final deliveredToday = assignments.where((s) {
      final st = s.status.toLowerCase();
      final isDelivered = (st == 'delivered' || st == 'completed');
      if (!isDelivered) return false;

      if (s.syncedAt == null) return false;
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
    // 1. Attempt best-effort refresh
    try {
      await _assignmentRepository.refreshAssignments(pruneStaleSessions: true);
    } catch (_) {
      // Fallback to local
    }

    // 2. Derive recent activities from deduplicated assignments
    final assignments = await _assignmentRepository.getAssignments();

    return assignments.map((s) {
      return RecentActivity(
        id: s.id,
        waybillNumber: s.assignmentNumber,
        origin: s.cargoName ?? s.title,
        destination: s.customerName ?? s.location,
        status: s.status,
        timestamp: s.syncedAt != null
            ? _formatTimestamp(s.syncedAt!)
            : 'Tersimpan lokal',
      );
    }).toList();
  }

  String _formatTimestamp(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate).toLocal();
      final hours = dt.hour.toString().padLeft(2, '0');
      final mins = dt.minute.toString().padLeft(2, '0');
      return '$hours:$mins WIB';
    } catch (_) {
      return isoDate;
    }
  }
}
