/// Pure Dart entity representing provisional Dashboard operations summary metrics.
/// Note: These fields are provisional UI concepts and must not be treated as confirmed Laravel API fields.
class DashboardSummary {
  const DashboardSummary({
    required this.totalShipments,
    required this.inTransitCount,
    required this.deliveredTodayCount,
    required this.pendingPickupCount,
    required this.assignedDeliveriesCount,
    required this.completedDeliveriesCount,
  });

  final int totalShipments;
  final int inTransitCount;
  final int deliveredTodayCount;
  final int pendingPickupCount;
  final int assignedDeliveriesCount;
  final int completedDeliveriesCount;
}
