class DischargeSessionSummaryItemEntity {
  const DischargeSessionSummaryItemEntity({
    required this.packingListItemId,
    required this.itemName,
    this.marksNumber,
    required this.unit,
    required this.totalQuantity,
  });

  final String? packingListItemId;
  final String itemName;
  final String? marksNumber;
  final String unit;
  final double totalQuantity;

  bool get hasMarksNumber =>
      marksNumber != null && marksNumber!.trim().isNotEmpty;

  String get displayTitle => hasMarksNumber ? marksNumber!.trim() : itemName;

  String? get displaySubtitle =>
      hasMarksNumber && itemName.trim().isNotEmpty ? itemName.trim() : null;

  factory DischargeSessionSummaryItemEntity.fromMap(Map<String, dynamic> map) {
    final rawMarks = map['marks_number']?.toString().trim();
    return DischargeSessionSummaryItemEntity(
      packingListItemId: map['packing_list_item_id']?.toString(),
      itemName: map['item_name']?.toString() ?? 'Kargo Umum',
      marksNumber: (rawMarks != null && rawMarks.isNotEmpty) ? rawMarks : null,
      unit: map['unit']?.toString() ?? 'TON',
      totalQuantity: (map['total_quantity'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class DischargeSessionItemLogEntity {
  const DischargeSessionItemLogEntity({
    required this.id,
    required this.packingListItemId,
    required this.itemName,
    this.marksNumber,
    required this.measureType,
    required this.quantity,
    required this.unit,
    required this.notes,
    required this.reportedAt,
    required this.reportedBy,
    required this.voidedAt,
    required this.voidReason,
    required this.replacedByLogId,
    required this.isModified,
  });

  final String id;
  final String? packingListItemId;
  final String itemName;
  final String? marksNumber;
  final String? measureType;
  final double quantity;
  final String unit;
  final String? notes;
  final DateTime? reportedAt;
  final String? reportedBy;
  final DateTime? voidedAt;
  final String? voidReason;
  final String? replacedByLogId;
  final bool isModified;

  bool get isVoided => voidedAt != null;

  bool get hasMarksNumber =>
      marksNumber != null && marksNumber!.trim().isNotEmpty;

  String get displayTitle => hasMarksNumber ? marksNumber!.trim() : itemName;

  String? get displaySubtitle =>
      hasMarksNumber && itemName.trim().isNotEmpty ? itemName.trim() : null;

  factory DischargeSessionItemLogEntity.fromMap(Map<String, dynamic> map) {
    final rawMarks = map['marks_number']?.toString().trim();
    return DischargeSessionItemLogEntity(
      id: map['id']?.toString() ?? '',
      packingListItemId: map['packing_list_item_id']?.toString(),
      itemName: map['item_name']?.toString() ?? 'Kargo Umum',
      marksNumber: (rawMarks != null && rawMarks.isNotEmpty) ? rawMarks : null,
      measureType: map['measure_type']?.toString(),
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      unit: map['unit']?.toString() ?? 'TON',
      notes: map['notes']?.toString(),
      reportedAt: map['reported_at'] != null
          ? DateTime.tryParse(map['reported_at'].toString())
          : null,
      reportedBy: map['reported_by']?.toString(),
      voidedAt: map['voided_at'] != null
          ? DateTime.tryParse(map['voided_at'].toString())
          : null,
      voidReason: map['void_reason']?.toString(),
      replacedByLogId: map['replaced_by_log_id']?.toString(),
      isModified: map['is_modified'] == true,
    );
  }
}

class DischargeSessionPhotoEntity {
  const DischargeSessionPhotoEntity({
    required this.id,
    required this.fieldKey,
    required this.photoUrl,
    required this.caption,
    required this.takenAt,
    required this.lateUpload,
  });

  final String id;
  final String? fieldKey;
  final String photoUrl;
  final String? caption;
  final DateTime? takenAt;
  final bool lateUpload;

  factory DischargeSessionPhotoEntity.fromMap(Map<String, dynamic> map) {
    return DischargeSessionPhotoEntity(
      id: map['id']?.toString() ?? '',
      fieldKey: map['field_key']?.toString(),
      photoUrl: map['photo_url']?.toString() ?? '',
      caption: map['caption']?.toString(),
      takenAt: map['taken_at'] != null
          ? DateTime.tryParse(map['taken_at'].toString())
          : null,
      lateUpload: map['late_upload'] == true,
    );
  }
}

class DischargeSessionEntity {
  const DischargeSessionEntity({
    required this.id,
    required this.sessionNumber,
    required this.status,
    required this.isVoided,
    required this.source,
    required this.version,
    required this.startedAt,
    required this.endedAt,
    required this.notes,
    required this.totalQuantity,
    required this.openedByName,
    required this.closedByName,
    required this.voidedByName,
    required this.voidReason,
    required this.reopenedByName,
    required this.reopenReason,
    required this.summary,
    required this.items,
    required this.photos,
  });

  final String id;
  final int sessionNumber;
  final String status; // OPEN | CLOSED
  final bool isVoided;
  final String source;
  final int version;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final String? notes;
  final double totalQuantity;
  final String? openedByName;
  final String? closedByName;
  final String? voidedByName;
  final String? voidReason;
  final String? reopenedByName;
  final String? reopenReason;
  final List<DischargeSessionSummaryItemEntity> summary;
  final List<DischargeSessionItemLogEntity> items;
  final List<DischargeSessionPhotoEntity> photos;

  bool get isOpen => status.toUpperCase() == 'OPEN' && !isVoided;
  bool get isClosed => status.toUpperCase() == 'CLOSED' && !isVoided;

  /// Concise localized date & time range for session cards and headers.
  String? get formattedTimeRange {
    if (startedAt == null) return null;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    String pad2(int n) => n.toString().padLeft(2, '0');
    String fmtDate(DateTime d) => '${d.day} ${months[d.month - 1]}';
    String fmtTime(DateTime d) => '${pad2(d.hour)}:${pad2(d.minute)}';

    final start = startedAt!.toLocal();
    if (endedAt == null) {
      return '${fmtDate(start)} · Mulai ${fmtTime(start)}';
    }
    final end = endedAt!.toLocal();
    final sameDay =
        start.year == end.year &&
        start.month == end.month &&
        start.day == end.day;
    if (sameDay) {
      return '${fmtDate(start)} · ${fmtTime(start)} – ${fmtTime(end)}';
    }
    return '${fmtDate(start)} ${fmtTime(start)} – ${fmtDate(end)} ${fmtTime(end)}';
  }

  factory DischargeSessionEntity.fromMap(Map<String, dynamic> map) {
    final openedBy = map['opened_by'];
    final closedBy = map['closed_by'];
    final voidedBy = map['voided_by'];
    final reopenedBy = map['reopened_by'];

    return DischargeSessionEntity(
      id: map['id']?.toString() ?? '',
      sessionNumber: (map['session_number'] as num?)?.toInt() ?? 1,
      status: map['status']?.toString() ?? 'OPEN',
      isVoided: map['is_voided'] == true || map['voided_at'] != null,
      source: map['source']?.toString() ?? 'session_api',
      version: (map['version'] as num?)?.toInt() ?? 1,
      startedAt: map['started_at'] != null
          ? DateTime.tryParse(map['started_at'].toString())
          : null,
      endedAt: map['ended_at'] != null
          ? DateTime.tryParse(map['ended_at'].toString())
          : null,
      notes: map['notes']?.toString(),
      totalQuantity: (map['total_quantity'] as num?)?.toDouble() ?? 0.0,
      openedByName: openedBy is Map ? openedBy['name']?.toString() : null,
      closedByName: closedBy is Map ? closedBy['name']?.toString() : null,
      voidedByName: voidedBy is Map ? voidedBy['name']?.toString() : null,
      voidReason: map['void_reason']?.toString(),
      reopenedByName: reopenedBy is Map ? reopenedBy['name']?.toString() : null,
      reopenReason: map['reopen_reason']?.toString(),
      summary: (map['summary'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => DischargeSessionSummaryItemEntity.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      items: (map['items'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => DischargeSessionItemLogEntity.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      photos: (map['photos'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => DischargeSessionPhotoEntity.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class DischargeLegacyNotesEntity {
  const DischargeLegacyNotesEntity({
    required this.label,
    required this.totalQuantity,
    required this.items,
    required this.photos,
  });

  final String label;
  final double totalQuantity;
  final List<DischargeSessionItemLogEntity> items;
  final List<DischargeSessionPhotoEntity> photos;

  factory DischargeLegacyNotesEntity.fromMap(Map<String, dynamic> map) {
    return DischargeLegacyNotesEntity(
      label: map['label']?.toString() ?? 'Catatan Sebelumnya (Legacy)',
      totalQuantity: (map['total_quantity'] as num?)?.toDouble() ?? 0.0,
      items: (map['items'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => DischargeSessionItemLogEntity.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      photos: (map['photos'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => DischargeSessionPhotoEntity.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class DischargeSessionsOverviewEntity {
  const DischargeSessionsOverviewEntity({
    required this.bongkarStatus,
    required this.canFinishBongkar,
    required this.canReopenBongkar,
    required this.totalQuantity,
    required this.sessions,
    this.legacyNotes,
  });

  final String bongkarStatus; // NOT_STARTED | IN_PROGRESS | FINISHED
  final bool canFinishBongkar;
  final bool canReopenBongkar;
  final double totalQuantity;
  final List<DischargeSessionEntity> sessions;
  final DischargeLegacyNotesEntity? legacyNotes;

  factory DischargeSessionsOverviewEntity.fromMap(Map<String, dynamic> map) {
    final legacyRaw = map['legacy_notes'];
    return DischargeSessionsOverviewEntity(
      bongkarStatus: map['bongkar_status']?.toString() ?? 'NOT_STARTED',
      canFinishBongkar: map['can_finish_bongkar'] == true,
      canReopenBongkar: map['can_reopen_bongkar'] == true,
      totalQuantity: (map['total_quantity'] as num?)?.toDouble() ?? 0.0,
      sessions: (map['sessions'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => DischargeSessionEntity.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      legacyNotes: legacyRaw is Map<String, dynamic>
          ? DischargeLegacyNotesEntity.fromMap(legacyRaw)
          : (legacyRaw is Map
              ? DischargeLegacyNotesEntity.fromMap(Map<String, dynamic>.from(legacyRaw))
              : null),
    );
  }
}

class DischargeSessionWarning {
  const DischargeSessionWarning({required this.code, required this.message});

  final String code;
  final String message;

  factory DischargeSessionWarning.fromMap(Map<String, dynamic> map) {
    return DischargeSessionWarning(
      code: map['code']?.toString() ?? 'warning',
      message: map['message']?.toString() ?? '',
    );
  }
}

class DischargeSessionActionResult {
  const DischargeSessionActionResult({
    required this.session,
    required this.bongkarStatus,
    this.warnings = const [],
  });

  final DischargeSessionEntity session;
  final String bongkarStatus;
  final List<DischargeSessionWarning> warnings;
}
