import '../../../reports/domain/entities/template_snapshot.dart';

/// Pure Dart entity representing an operational activity within an assignment.
/// Composite representation bridging a Checkpoint stage and a physical Movement.
class AssignmentActivity {
  const AssignmentActivity({
    required this.id,
    required this.type,
    required this.title,
    required this.quantityText,
    required this.estimatedTime,
    required this.status,
    required this.canReport,
    this.checkpointId,
    this.checkpointSequence,
    this.movementId,
    this.isPendingCompletion = false,
    this.templateSnapshotJson,
    this.assignedPicUserIds,
    this.assignedPicNames,
  });

  final String id;
  final String type; // e.g. 'unloading', 'loading', 'inspection'
  final String title; // e.g. 'Tongkang Maju Jaya'
  final String quantityText; // e.g. '5,000 MT'
  final String estimatedTime; // e.g. '14:00 WIB'
  final String status; // e.g. 'pending', 'in_progress', 'completed'
  final bool canReport;
  final String? checkpointId;
  final int? checkpointSequence;
  final String? movementId;
  final bool isPendingCompletion;
  final String? templateSnapshotJson;
  final List<String>? assignedPicUserIds;
  final Map<String, String>? assignedPicNames;

  /// Returns whether [userId] is assigned as PIC for this stage.
  /// When [assignedPicUserIds] is null (e.g. legacy mock fixtures), returns true.
  bool isUserAssignedPic(String? userId) {
    final picIds = assignedPicUserIds;
    if (picIds == null) return true;
    if (userId == null || userId.isEmpty) return false;
    return picIds.contains(userId);
  }

  TemplateSnapshot? get template => templateSnapshotJson != null
      ? TemplateSnapshot.fromJsonString(templateSnapshotJson!)
      : null;
}
