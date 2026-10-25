/// Domain entity representing an operational discharge progress log entry.
class DischargeProgressLogEntity {
  const DischargeProgressLogEntity({
    required this.id,
    required this.shippingSessionId,
    required this.movementId,
    required this.reportId,
    required this.quantity,
    required this.eventAt,
    this.notes,
    this.clientEventId,
    this.createdBy,
    this.isPendingSync = false,
    this.syncedAt,
  });

  final String id;
  final String shippingSessionId;
  final String movementId;
  final String reportId;
  final double quantity;
  final String eventAt;
  final String? notes;
  final String? clientEventId;
  final String? createdBy;
  final bool isPendingSync;
  final String? syncedAt;

  factory DischargeProgressLogEntity.fromDb(dynamic row) {
    return DischargeProgressLogEntity(
      id: row.id as String,
      shippingSessionId: row.shippingSessionId as String,
      movementId: row.movementId as String,
      reportId: row.reportId as String,
      quantity: (row.quantity as num).toDouble(),
      eventAt: row.eventAt as String,
      notes: row.notes as String?,
      clientEventId: row.clientEventId as String?,
      createdBy: row.createdBy as String?,
      isPendingSync: row.isPendingSync as bool? ?? false,
      syncedAt: row.syncedAt as String?,
    );
  }

  DischargeProgressLogEntity copyWith({
    String? id,
    String? shippingSessionId,
    String? movementId,
    String? reportId,
    double? quantity,
    String? eventAt,
    String? notes,
    String? clientEventId,
    String? createdBy,
    bool? isPendingSync,
    String? syncedAt,
  }) {
    return DischargeProgressLogEntity(
      id: id ?? this.id,
      shippingSessionId: shippingSessionId ?? this.shippingSessionId,
      movementId: movementId ?? this.movementId,
      reportId: reportId ?? this.reportId,
      quantity: quantity ?? this.quantity,
      eventAt: eventAt ?? this.eventAt,
      notes: notes ?? this.notes,
      clientEventId: clientEventId ?? this.clientEventId,
      createdBy: createdBy ?? this.createdBy,
      isPendingSync: isPendingSync ?? this.isPendingSync,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }
}
