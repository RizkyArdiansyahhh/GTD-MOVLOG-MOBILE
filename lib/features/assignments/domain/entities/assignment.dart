import 'assignment_activity.dart';

/// Pure Dart domain entity representing an operational assignment / shipping session.
class Assignment {
  const Assignment({
    required this.id,
    required this.assignmentNumber, // e.g. 'ASN-001' / 'OPS-JKT-09241'
    required this.title, // e.g. 'Batubara 50,000 MT' / 'Operasional Unloading Priok'
    required this.location, // e.g. 'PT Energi Makmur' / 'Pelabuhan Tanjung Priok'
    required this.status, // e.g. 'in_progress' / 'active'
    required this.activities,
    this.scheduledDate,
    this.cargoName,
    this.totalQuantity,
    this.unit,
    this.customerName,
    this.syncedAt,
    this.origin,
    this.destination,
  });

  final String id;
  final String assignmentNumber;
  final String title;
  final String location;
  final String status;
  final List<AssignmentActivity> activities;
  final String? scheduledDate;
  final String? cargoName;
  final double? totalQuantity;
  final String? unit;
  final String? customerName;
  final String? syncedAt;
  final String? origin;
  final String? destination;
}
