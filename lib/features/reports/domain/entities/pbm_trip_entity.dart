class PbmTripEntity {
  const PbmTripEntity({
    required this.id,
    required this.sessionCheckpointId,
    required this.tripNo,
    required this.status,
    this.departedAt,
    this.departedLat,
    this.departedLng,
    this.departedByName,
    this.arrivedAt,
    this.arrivedLat,
    this.arrivedLng,
    this.arrivedByName,
    this.onboardAt,
    this.onboardLat,
    this.onboardLng,
    this.onboardByName,
    this.notes,
    this.voidReason,
    this.voidedByName,
    this.voidedAt,
  });

  final String id;
  final String sessionCheckpointId;
  final int tripNo;
  final String status; // 'in_progress' | 'completed' | 'void'

  final DateTime? departedAt;
  final double? departedLat;
  final double? departedLng;
  final String? departedByName;

  final DateTime? arrivedAt;
  final double? arrivedLat;
  final double? arrivedLng;
  final String? arrivedByName;

  final DateTime? onboardAt;
  final double? onboardLat;
  final double? onboardLng;
  final String? onboardByName;

  final String? notes;
  final String? voidReason;
  final String? voidedByName;
  final DateTime? voidedAt;

  bool get isVoid => status == 'void';
  bool get isCompleted => status == 'completed';
  bool get hasDeparted => departedAt != null;
  bool get hasArrived => arrivedAt != null;
  bool get hasOnboard => onboardAt != null;

  factory PbmTripEntity.fromJson(Map<String, dynamic> json) {
    DateTime? parseDt(dynamic v) =>
        v != null ? DateTime.tryParse(v.toString()) : null;

    return PbmTripEntity(
      id: json['id']?.toString() ?? '',
      sessionCheckpointId: json['session_checkpoint_id']?.toString() ?? '',
      tripNo: (json['trip_no'] as num?)?.toInt() ?? 1,
      status: json['status']?.toString() ?? 'in_progress',
      departedAt: parseDt(json['departed_at']),
      departedLat: (json['departed_lat'] as num?)?.toDouble(),
      departedLng: (json['departed_lng'] as num?)?.toDouble(),
      departedByName: json['departed_by_name']?.toString(),
      arrivedAt: parseDt(json['arrived_at']),
      arrivedLat: (json['arrived_lat'] as num?)?.toDouble(),
      arrivedLng: (json['arrived_lng'] as num?)?.toDouble(),
      arrivedByName: json['arrived_by_name']?.toString(),
      onboardAt: parseDt(json['onboard_at']),
      onboardLat: (json['onboard_lat'] as num?)?.toDouble(),
      onboardLng: (json['onboard_lng'] as num?)?.toDouble(),
      onboardByName: json['onboard_by_name']?.toString(),
      notes: json['notes']?.toString(),
      voidReason: json['void_reason']?.toString(),
      voidedByName: json['voided_by_name']?.toString(),
      voidedAt: parseDt(json['voided_at']),
    );
  }
}

class PbmTripsOverviewEntity {
  const PbmTripsOverviewEntity({
    required this.ciqpCleared,
    required this.trips,
  });

  final bool ciqpCleared;
  final List<PbmTripEntity> trips;
}
