import 'template_snapshot.dart';

/// Pure Dart entity representing an activity report draft or submission data.
class ActivityReport {
  const ActivityReport({
    required this.assignmentId,
    required this.activityId,
    required this.activityTitle,
    required this.assignmentNumber,
    required this.location,
    required this.reportDate,
    this.deliveryNoteDate,
    this.photoPaths = const [],
    this.notes = '',
    this.status = 'draft',
    this.reportId,
    this.checkpointId,
    this.movementId,
    this.fieldValues = const {},
    this.photos = const [],
    this.latitude,
    this.longitude,
    this.isPendingSync = false,
    this.isPendingCompletion = false,
    this.syncedAt,
    this.templateSnapshot,
    this.version = 1,
    this.bongkarStatus,
    this.dischargeSessionsCount = 0,
  });

  final String assignmentId;
  final String activityId;
  final String activityTitle;
  final String assignmentNumber;
  final String location;
  final String reportDate;
  final String? deliveryNoteDate;
  final List<String> photoPaths;
  final String notes;
  final String status;
  final String? reportId;
  final String? checkpointId;
  final String? movementId;
  final Map<String, dynamic> fieldValues;
  final List<ReportPhotoEntity> photos;
  final double? latitude;
  final double? longitude;
  final bool isPendingSync;
  final bool isPendingCompletion;
  final String? syncedAt;
  final TemplateSnapshot? templateSnapshot;
  final int version;
  final String? bongkarStatus;
  final int dischargeSessionsCount;

  ActivityReport copyWith({
    String? deliveryNoteDate,
    List<String>? photoPaths,
    String? notes,
    String? status,
    Map<String, dynamic>? fieldValues,
    List<ReportPhotoEntity>? photos,
    double? latitude,
    double? longitude,
    bool? isPendingSync,
    bool? isPendingCompletion,
    String? syncedAt,
    TemplateSnapshot? templateSnapshot,
    int? version,
  }) {
    return ActivityReport(
      assignmentId: assignmentId,
      activityId: activityId,
      activityTitle: activityTitle,
      assignmentNumber: assignmentNumber,
      location: location,
      reportDate: reportDate,
      deliveryNoteDate: deliveryNoteDate ?? this.deliveryNoteDate,
      photoPaths: photoPaths ?? this.photoPaths,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      reportId: reportId,
      checkpointId: checkpointId,
      movementId: movementId,
      fieldValues: fieldValues ?? this.fieldValues,
      photos: photos ?? this.photos,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isPendingSync: isPendingSync ?? this.isPendingSync,
      isPendingCompletion: isPendingCompletion ?? this.isPendingCompletion,
      syncedAt: syncedAt ?? this.syncedAt,
      templateSnapshot: templateSnapshot ?? this.templateSnapshot,
      version: version ?? this.version,
    );
  }
}

/// Domain entity representing a photo slot within a report.
class ReportPhotoEntity {
  const ReportPhotoEntity({
    required this.id,
    required this.reportId,
    required this.fieldKey,
    this.localFilePath,
    this.remoteUrl,
    this.uploadStatus = 'pending',
    this.caption,
    this.syncedAt,
  });

  final String id;
  final String reportId;
  final String fieldKey;
  final String? localFilePath;
  final String? remoteUrl;
  final String uploadStatus; // 'pending' | 'uploading' | 'uploaded' | 'failed'
  final String? caption;
  final String? syncedAt;
}
