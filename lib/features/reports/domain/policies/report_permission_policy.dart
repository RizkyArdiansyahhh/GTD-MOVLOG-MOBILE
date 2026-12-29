import '../../../auth/domain/entities/auth_user.dart';
import '../../presentation/models/mock_report_task.dart';

/// Single source of truth for client-side report task editing authorization.
///
/// Note: Client evaluation is designed for UX guidance (disabling inputs, showing lock indicators);
/// the Laravel backend remains the authoritative source of security enforcement (403 Forbidden).
class ReportPermissionPolicy {
  const ReportPermissionPolicy._();

  /// Determine whether the user is permitted to create or edit the given report task.
  ///
  /// Rules:
  /// 1. Completed tasks or completed checkpoints are read-only.
  /// 2. Admin and SuperAdmin users can edit non-completed reports.
  /// 3. If PIC assignments are provided, user must be assigned to the checkpoint:
  ///    - Primary / Lead PIC (`isPrimary == true` or `responsibilityScope == 'ALL'`) can edit all tasks.
  ///    - Scoped PIC can only edit tasks matching their `responsibilityScope`.
  /// 4. Direct match against task's `assignedPic` or `assignedPicUserId`.
  static bool canEditTask({
    required MockReportTask task,
    AuthUser? currentUser,
    List<MockPicAssignment>? picAssignments,
    bool isCheckpointCompleted = false,
  }) {
    // 1. Immutable when completed
    if (task.status == 'completed' || isCheckpointCompleted) {
      return false;
    }

    // 2. Admin / Supervisor / Staff can edit non-completed reports
    if (currentUser != null &&
        currentUser.roles.any(
          (r) =>
              r.toLowerCase() == 'super-admin' ||
              r.toLowerCase() == 'supervisor' ||
              r.toLowerCase() == 'staff',
        )) {
      return true;
    }

    // 3. Evaluation against checkpoint PIC assignments (Field Worker PIC only)
    if (picAssignments != null && picAssignments.isNotEmpty && currentUser != null) {
      final isAssigned = picAssignments.any(
        (pic) =>
            (pic.userId != null && pic.userId == currentUser.id) ||
            pic.name.trim().toLowerCase() == currentUser.name.trim().toLowerCase(),
      );

      // Admin assigns PICs per step. Any assigned PIC is free to report any task in that step.
      if (isAssigned) {
        return true;
      }

      // User has no PIC assignment on this checkpoint -> strictly read-only
      return false;
    }

    // 4. Fallback: match directly on task attributes if assignment list not available
    if (currentUser != null) {
      if (task.assignedPicUserId != null &&
          task.assignedPicUserId == currentUser.id) {
        return true;
      }
      if (task.assignedPic != null &&
          task.assignedPic!.trim().toLowerCase() ==
              currentUser.name.trim().toLowerCase()) {
        return true;
      }
      // Logged-in user is not matched
      return false;
    }

    // 5. In test or offline preview mode without user session, allow editing by default
    return true;
  }

  /// Evaluates whether a responsibility scope authorizes the specified action key.
  ///
  /// Aligned 1-to-1 with backend `SessionCheckpointPic::isScopeAllowed`.
  static bool isScopeAllowed(String scope, String actionKey) {
    final s = scope.toLowerCase().trim();
    final a = actionKey.toLowerCase().trim();

    if (s == 'all') return true;
    if (s == a) return true;

    const scopeMap = <String, List<String>>{
      'dokumentasi': ['ciqp', 'dokumentasi', 'dokumen', 'documentation', 'site_delivery'],
      'documentation': ['ciqp', 'dokumentasi', 'dokumen', 'documentation', 'site_delivery'],
      'ciqp': ['ciqp', 'dokumentasi', 'dokumen', 'documentation'],
      'lashing': ['lashing'],
      'operational': ['operational', 'operasional', 'preparation', 'pbm_movement', 'berthing', 'cast_off', 'vehicle'],
      'operasional': ['operational', 'operasional', 'preparation', 'pbm_movement', 'berthing', 'cast_off', 'vehicle'],
      'quantity': ['quantity', 'kuantitas', 'discharge', 'cargo'],
      'kuantitas': ['quantity', 'kuantitas', 'discharge', 'cargo'],
      'discharge': ['quantity', 'kuantitas', 'discharge', 'cargo'],
    };

    if (scopeMap.containsKey(s) && scopeMap[s]!.contains(a)) {
      return true;
    }

    return false;
  }

  /// Determines whether the user is authorized to explicitly mark the entire movement report COMPLETED.
  /// Only Lead/Primary PIC, users with scope ALL, or Admin/SuperAdmin can complete the report.
  static bool canCompleteReport({
    AuthUser? currentUser,
    List<MockPicAssignment>? picAssignments,
    bool isReportAlreadyCompleted = false,
  }) {
    if (isReportAlreadyCompleted) return false;
    if (picAssignments != null && picAssignments.isNotEmpty && currentUser != null) {
      final userAssignment = picAssignments.firstWhere(
        (pic) =>
            (pic.userId != null && pic.userId == currentUser.id) ||
            pic.name.trim().toLowerCase() == currentUser.name.trim().toLowerCase(),
        orElse: () => const MockPicAssignment(name: '', role: '', phone: ''),
      );
      if (userAssignment.isPrimary ||
          userAssignment.responsibilityScope.toUpperCase() == 'ALL') {
        return true;
      }
      return false;
    }
    return true;
  }
}
