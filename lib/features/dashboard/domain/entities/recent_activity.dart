/// Pure Dart entity representing a recent activity or shipment feed item.
class RecentActivity {
  const RecentActivity({
    required this.id,
    required this.waybillNumber,
    required this.origin,
    required this.destination,
    required this.status,
    required this.timestamp,
  });

  final String id;
  final String waybillNumber;
  final String origin;
  final String destination;
  final String
  status; // Provisional status: e.g. 'pending', 'in_transit', 'delivered', 'failed'
  final String timestamp;
}
