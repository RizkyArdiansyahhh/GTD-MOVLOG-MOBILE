import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/recent_activity.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../datasources/mock/mock_dashboard_data.dart';

/// Concrete mock repository implementing [DashboardRepository].
class MockDashboardRepository implements DashboardRepository {
  MockDashboardRepository({
    this.shouldThrowError = false,
    this.shouldReturnEmptyList = false,
  });

  final bool shouldThrowError;
  final bool shouldReturnEmptyList;

  @override
  Future<DashboardSummary> getDashboardSummary() async {
    await Future.delayed(const Duration(milliseconds: 600));

    if (shouldThrowError) {
      throw Exception('Unable to load operations metrics. Please try again.');
    }

    return MockDashboardData.summary;
  }

  @override
  Future<List<RecentActivity>> getRecentActivities() async {
    await Future.delayed(const Duration(milliseconds: 600));

    if (shouldThrowError) {
      throw Exception('Unable to load recent activity feed.');
    }

    if (shouldReturnEmptyList) {
      return [];
    }

    return MockDashboardData.recentActivities;
  }
}
