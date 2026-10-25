import '../../../domain/entities/dashboard_summary.dart';
import '../../../domain/entities/recent_activity.dart';

/// Isolated mock data fixtures for Dashboard presentation testing.
/// Note: These mock objects are provisional UI concept fixtures.
abstract class MockDashboardData {
  static const DashboardSummary summary = DashboardSummary(
    totalShipments: 24,
    inTransitCount: 12,
    deliveredTodayCount: 8,
    pendingPickupCount: 4,
    assignedDeliveriesCount: 18,
    completedDeliveriesCount: 14,
  );

  static final List<RecentActivity> recentActivities = [
    const RecentActivity(
      id: 'act-001',
      waybillNumber: 'GTD-2026-0801',
      origin: 'Pekanbaru Depot',
      destination: 'Dumai Port',
      status: 'in_transit',
      timestamp: '10 mins ago',
    ),
    const RecentActivity(
      id: 'act-002',
      waybillNumber: 'GTD-2026-0799',
      origin: 'Dumai Hub',
      destination: 'Pekanbaru City Center',
      status: 'delivered',
      timestamp: '45 mins ago',
    ),
    const RecentActivity(
      id: 'act-003',
      waybillNumber: 'GTD-2026-0785',
      origin: 'Medan Terminal',
      destination: 'Pekanbaru Central Warehouse',
      status: 'pending',
      timestamp: '2 hours ago',
    ),
    const RecentActivity(
      id: 'act-004',
      waybillNumber: 'GTD-2026-0772',
      origin: 'Siak Warehouse',
      destination: 'Batam Logistics Hub',
      status: 'in_transit',
      timestamp: '3 hours ago',
    ),
    const RecentActivity(
      id: 'act-005',
      waybillNumber: 'GTD-2026-0760',
      origin: 'Batam Hub',
      destination: 'Siak Port',
      status: 'delivered',
      timestamp: '5 hours ago',
    ),
  ];
}
