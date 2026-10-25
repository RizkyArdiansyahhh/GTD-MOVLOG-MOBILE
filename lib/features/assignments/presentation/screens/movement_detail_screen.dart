import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../reports/domain/entities/template_snapshot.dart';
import '../../../reports/domain/policies/report_permission_policy.dart';
import '../../../reports/presentation/models/mock_report_task.dart';
import '../../../reports/presentation/providers/report_providers.dart';
import '../../../reports/presentation/screens/report_task_form_screen.dart';

/// Ultra-clean Movement Detail Screen aligned with Dashboard Home Page design language:
/// - Top Dual-Pill Header (Back button + Armada info on left, Status badge pill on right)
/// - Hero Armada Card with circular icon, route, quantity, and Multiple PIC row
/// - Section Header: LAPORAN MOVEMENT
/// - Single unified Grouped Task Card (matching DashboardRecentTasksCard style with dividers)
/// - Clean completion summary footer
class MovementDetailScreen extends ConsumerStatefulWidget {
  const MovementDetailScreen({
    super.key,
    required this.movementId,
    required this.movementName,
    this.movementType = 'TONGKANG',
    this.sequence = 1,
    this.origin = 'Mother Vessel A',
    this.destination = 'Pelabuhan Dumai',
    this.quantityText = '1,250 Ton',
    this.status = 'in_progress',
    this.parentMovementName,
    this.templateSnapshot,
    this.assignedPics,
    this.sessionId,
    this.checkpointId,
    this.currentUser,
  });

  final String movementId;
  final String movementName;
  final String movementType;
  final int sequence;
  final String origin;
  final String destination;
  final String quantityText;
  final String status;
  final String? parentMovementName;
  final TemplateSnapshot? templateSnapshot;
  final List<MockPicAssignment>? assignedPics;
  final String? sessionId;
  final String? checkpointId;
  final AuthUser? currentUser;

  @override
  ConsumerState<MovementDetailScreen> createState() => _MovementDetailScreenState();
}

class _MovementDetailScreenState extends ConsumerState<MovementDetailScreen> {
  late List<MockReportTask> _tasks;
  late List<MockPicAssignment> _picList;
  bool _isPicExpanded = true;
  bool _isReportCompleted = false;
  bool _isCompletingReport = false;

  @override
  void initState() {
    super.initState();
    _isReportCompleted = widget.status.toLowerCase() == 'completed';
    _picList = widget.assignedPics ?? MockPicAssignment.defaultList();
    if (widget.templateSnapshot != null &&
        widget.templateSnapshot!.actions.isNotEmpty) {
      _tasks = MockReportTask.fromTemplateActions(
        widget.templateSnapshot!.actions
            .where((a) => a.scope.toUpperCase() == 'MOVEMENT')
            .toList(),
        pics: _picList,
      );
    } else {
      _tasks = MockReportTask.createMockTasks(
        movementType: widget.movementType,
        sequence: widget.sequence,
        movementName: widget.movementName,
      ).where((t) => t.scope.toUpperCase() == 'MOVEMENT').toList();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadReportState();
    });
  }

  Future<void> _loadReportState() async {
    final sessionId = widget.sessionId;
    final checkpointId = widget.checkpointId;
    final movementId = widget.movementId;

    if (sessionId == null || checkpointId == null) return;

    final repo = ref.read(reportRepositoryProvider);

    try {
      await repo.refreshReport(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: movementId,
      );
    } catch (_) {}

    try {
      final localReport = await repo.getReportByCheckpointAndMovement(
        checkpointId,
        movementId,
      );
      if (localReport != null && mounted) {
        setState(() {
          if (localReport.status.toLowerCase() == 'completed') {
            _isReportCompleted = true;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _openTaskForm(
    MockReportTask task,
    int index, {
    bool isReadOnly = false,
  }) async {
    final result = await Navigator.of(context).push<MockReportTask>(
      MaterialPageRoute(
        builder: (context) => ReportTaskFormScreen(
          task: task,
          movementName: widget.movementName,
          movementId: widget.movementId,
          sessionId: widget.sessionId,
          checkpointId: widget.checkpointId,
          stepTitle: 'Step ${widget.sequence}: ${widget.movementType}',
          sequence: widget.sequence,
          isReadOnly: isReadOnly,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _tasks[index] = result;
      });
    }
  }

  Future<void> _completeReport() async {
    if (_isCompletingReport || _isReportCompleted) return;

    setState(() {
      _isCompletingReport = true;
    });

    final sessionId = widget.sessionId ?? 'default';
    final checkpointId = widget.checkpointId ?? 'default';
    final reportId = 'REP-$checkpointId-${widget.movementId}';

    try {
      await ref.read(reportRepositoryProvider).requestReportCompletion(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: widget.movementId,
        reportId: reportId,
      );

      if (mounted) {
        setState(() {
          _isReportCompleted = true;
          _isCompletingReport = false;
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Laporan armada berhasil diselesaikan dan dicatat ke antrean sinkronisasi.',
              ),
              backgroundColor: AppColors.statusSuccess,
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCompletingReport = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyelesaikan laporan: $e'),
            backgroundColor: AppColors.statusError,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    AuthUser? currentUser = widget.currentUser;
    if (currentUser == null) {
      try {
        currentUser = ref.watch(currentUserProvider);
      } catch (_) {
        currentUser = null;
      }
    }

    final isTruck = widget.movementType.toUpperCase() == 'TRUCK';
    final completedCount = _tasks.where((t) => t.status == 'completed').length;
    final totalCount = _tasks.length;
    final allCompleted = totalCount > 0 && completedCount == totalCount;
    final isDone = _isReportCompleted || (allCompleted && widget.status.toLowerCase() == 'completed');
    final canComplete = ReportPermissionPolicy.canCompleteReport(
      currentUser: currentUser,
      picAssignments: _picList,
      isReportAlreadyCompleted: isDone,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.movementName,
              style: AppTypography.headlineMedium.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              'Step ${widget.sequence} • ID: ${widget.movementId}',
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 11.5,
                color: Colors.white.withValues(alpha: 0.75),
                fontWeight: FontWeight.w400,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: isDone
                      ? AppColors.statusSuccess
                      : (widget.status == 'in_progress'
                            ? AppColors.secondary
                            : Colors.white.withValues(alpha: 0.15)),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  isDone
                      ? 'Selesai'
                      : (widget.status == 'in_progress'
                            ? 'Dalam Proses'
                            : 'Belum Mulai'),
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDone
                        ? Colors.white
                        : (widget.status == 'in_progress'
                              ? AppColors.primary
                              : Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Compact Movement Summary (Route & Cargo Only)
              _buildMovementHeroCard(isTruck),

              const SizedBox(height: 14),

              // 2. Section Header: LAPORAN MOVEMENT & Progress
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      'LAPORAN MOVEMENT',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$completedCount dari $totalCount selesai',
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: allCompleted
                          ? AppColors.statusSuccess
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: totalCount > 0 ? (completedCount / totalCount) : 0.0,
                  minHeight: 3.5,
                  backgroundColor: AppColors.border,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    allCompleted ? AppColors.statusSuccess : AppColors.primary,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // 3. Primary Content: Clean Task List Card
              _buildGroupedTaskListCard(currentUser),

              const SizedBox(height: 14),

              // 4. Secondary Content: Collapsible PIC Section
              _buildPicSection(),

              const SizedBox(height: 12),

              // 5. Subtle inline hint & Completion Action Button
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isDone
                          ? Icons.check_circle_outline_rounded
                          : Icons.info_outline_rounded,
                      color: AppColors.textSecondary,
                      size: 13,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        isDone
                            ? 'Semua laporan pergerakan ini telah lengkap dan selesai'
                            : (allCompleted
                                  ? 'Seluruh tugas lengkap. Tekan tombol di bawah untuk menyelesaikan armada.'
                                  : 'Lengkapi seluruh laporan untuk menyelesaikan pergerakan armada'),
                        textAlign: TextAlign.center,
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (allCompleted && !isDone && canComplete) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: _isCompletingReport ? null : _completeReport,
                    icon: _isCompletingReport
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_rounded, size: 18),
                    label: Text(
                      _isCompletingReport
                          ? 'Menyelesaikan Laporan...'
                          : 'Selesaikan Laporan Armada',
                      style: AppTypography.bodyMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }

  /// Compact Movement Summary (Route and essential cargo information only)
  Widget _buildMovementHeroCard(bool isTruck) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Route Header
          Text(
            'RUTE',
            style: AppTypography.labelSmall.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Origin Endpoint
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Asal',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      widget.origin,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Restrained Directional Indicator
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
              ),

              // Destination Endpoint
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tujuan',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      widget.destination,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Supporting Line: Vessel / Armada type and Cargo Tonnage
          Row(
            children: [
              Icon(
                isTruck
                    ? Icons.local_shipping_outlined
                    : Icons.directions_boat_outlined,
                size: 13,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  isTruck ? 'Armada Truk Darat' : 'Armada Tongkang / LCT',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '•',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.quantityText,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.5,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Compact Collapsible PIC Section
  Widget _buildPicSection() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isPicExpanded = !_isPicExpanded;
              });
            },
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.people_outline_rounded,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'PENANGGUNG JAWAB (MULTIPLE PIC)',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  Icon(
                    _isPicExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_isPicExpanded) ...[
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _picList.map((pic) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3.5),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.person_outline_rounded,
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            pic.name,
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          '•',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            pic.role,
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Clean, readable Task List Container
  Widget _buildGroupedTaskListCard(AuthUser? currentUser) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _tasks.length,
        separatorBuilder: (context, index) =>
            const Divider(height: 1, thickness: 1, color: AppColors.border),
        itemBuilder: (context, index) {
          final task = _tasks[index];
          final isCompleted = task.status == 'completed';
          final isDraft = task.status == 'draft';
          final canEdit = ReportPermissionPolicy.canEditTask(
            task: task,
            currentUser: currentUser,
            picAssignments: _picList,
          );

          return InkWell(
            onTap: () => _openTaskForm(task, index, isReadOnly: !canEdit),
            borderRadius: BorderRadius.vertical(
              top: index == 0 ? const Radius.circular(10) : Radius.zero,
              bottom: index == _tasks.length - 1
                  ? const Radius.circular(10)
                  : Radius.zero,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left: Title + Restrained Wajib Badge + Subtitle (PIC/Role/Status)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                task.title,
                                style: AppTypography.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                  color: isCompleted
                                      ? AppColors.textPrimary
                                      : (canEdit
                                          ? AppColors.primary
                                          : AppColors.textSecondary),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (task.mandatory) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4.5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.statusError.withValues(
                                    alpha: 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  'Wajib',
                                  style: AppTypography.labelSmall.copyWith(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.statusError,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isCompleted
                              ? (task.assignedPic != null
                                    ? 'Selesai • PIC: ${task.assignedPic}'
                                    : 'Selesai')
                              : (isDraft
                                    ? (task.assignedPic != null
                                          ? 'Draft tersimpan • PIC: ${task.assignedPic}'
                                          : 'Draft tersimpan')
                                    : (task.assignedPic != null
                                          ? 'PIC: ${task.assignedPic} • ${task.picRole ?? ""}'
                                          : task.description)),
                          style: AppTypography.bodyMedium.copyWith(
                            color: isCompleted
                                ? AppColors.statusSuccess
                                : (isDraft
                                      ? AppColors.secondaryVariant
                                      : AppColors.textSecondary),
                            fontSize: 11.5,
                            fontWeight: (isCompleted || isDraft)
                                ? FontWeight.w500
                                : FontWeight.w400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Right: Status indicator & Restrained Enterprise Action Button
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isCompleted) ...[
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: AppColors.statusSuccess,
                        ),
                        const SizedBox(width: 8),
                      ] else if (isDraft) ...[
                        const Icon(
                          Icons.edit_note_rounded,
                          size: 16,
                          color: AppColors.secondaryVariant,
                        ),
                        const SizedBox(width: 8),
                      ],
                      OutlinedButton(
                        onPressed: () => _openTaskForm(
                          task,
                          index,
                          isReadOnly: !canEdit,
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: isCompleted || !canEdit
                              ? Colors.transparent
                              : (isDraft
                                    ? AppColors.secondary.withValues(
                                        alpha: 0.12,
                                      )
                                    : AppColors.primary),
                          foregroundColor: isCompleted || !canEdit
                              ? AppColors.textSecondary
                              : (isDraft ? AppColors.primary : Colors.white),
                          side: BorderSide(
                            color: isCompleted || !canEdit
                                ? AppColors.border
                                : (isDraft
                                      ? AppColors.secondary
                                      : AppColors.primary),
                            width: 1.0,
                          ),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 0,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          minimumSize: const Size(60, 28),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!canEdit && !isCompleted) ...[
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 11,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              canEdit ? task.actionLabel : 'Lihat',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: (isCompleted || !canEdit)
                                    ? FontWeight.w500
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
