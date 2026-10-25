import '../entities/dashboard_summary.dart';
import '../entities/recent_activity.dart';

/// Abstract contract for Dashboard repository.
abstract class DashboardRepository {
  /// Fetches operations summary metrics.
  Future<DashboardSummary> getDashboardSummary();

  /// Fetches recent activities / shipment feed list.
  Future<List<RecentActivity>> getRecentActivities();
}
