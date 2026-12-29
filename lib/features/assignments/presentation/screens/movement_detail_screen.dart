import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/error_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/domain/entities/auth_user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../master_data/domain/entities/master_entities.dart';
import '../../../master_data/presentation/providers/master_data_providers.dart';
import '../../../reports/data/repositories/online_report_repository.dart';
import '../../../reports/domain/entities/template_snapshot.dart';
import '../../../reports/domain/policies/report_permission_policy.dart';
import '../../../reports/presentation/models/mock_report_task.dart';
import '../../../reports/presentation/providers/report_providers.dart';
import '../../../reports/presentation/screens/report_task_form_screen.dart';
import '../providers/packing_list_progress_providers.dart';
import '../widgets/packing_list_bottom_sheet.dart';

/// Movement Detail Screen for reporting on a specific Tongkang or Truck armada.
///
/// Redesigned with Gojek-level card hierarchy:
/// - Clean AppBar with armada name, step & ID subtitle, Packing List shortcut, and status pill
/// - Structured Route & Cargo Summary Card
/// - Progress header (`LAPORAN MOVEMENT`) + linear progress bar
/// - Grouped Report Task Cards with tonal icon badges, `Wajib` indicator, PIC info, and clear action buttons
/// - Collapsible Multiple PIC card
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
    this.allocatedQuantity,
    this.movedQuantity,
    this.unit,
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
  final double? allocatedQuantity;
  final double? movedQuantity;
  final String? unit;
  final String status;
  final String? parentMovementName;
  final TemplateSnapshot? templateSnapshot;
  final List<MockPicAssignment>? assignedPics;
  final String? sessionId;
  final String? checkpointId;
  final AuthUser? currentUser;

  @override
  ConsumerState<MovementDetailScreen> createState() =>
      _MovementDetailScreenState();
}

class _MovementDetailScreenState extends ConsumerState<MovementDetailScreen> {
  late List<MockReportTask> _tasks;
  late List<MockPicAssignment> _picList;
  bool _isArmadaExpanded = false;
  bool _isPicExpanded = true;
  bool _isReportCompleted = false;
  bool _isCompletingReport = false;

  bool _isLoadingReport = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _isReportCompleted = widget.status.toLowerCase() == 'completed';
    _picList = (widget.assignedPics != null && widget.assignedPics!.isNotEmpty)
        ? widget.assignedPics!
        : const [];
    if (widget.templateSnapshot != null &&
        widget.templateSnapshot!.actions.isNotEmpty) {
      _tasks = MockReportTask.fromTemplateActions(
        widget.templateSnapshot!.actions
            .where(
              (a) =>
                  a.scope.toUpperCase() == 'MOVEMENT' &&
                  a.key.toLowerCase() != 'operational' &&
                  a.key.toLowerCase() != 'preparation',
            )
            .toList(),
        pics: _picList,
      );
    } else {
      _tasks =
          MockReportTask.createMockTasks(
                movementType: widget.movementType,
                sequence: widget.sequence,
                movementName: widget.movementName,
              )
              .where(
                (t) =>
                    t.scope.toUpperCase() == 'MOVEMENT' &&
                    t.code.toLowerCase() != 'operational' &&
                    t.code.toLowerCase() != 'preparation',
              )
              .toList();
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

    if (mounted) {
      setState(() {
        _isLoadingReport = true;
        _loadError = null;
      });
    }

    final repo = ref.read(reportRepositoryProvider);

    try {
      final serverReport = repo is OnlineReportRepository
          ? await repo.getReportByCheckpointAndMovement(
              checkpointId,
              movementId,
              sessionId: sessionId,
            )
          : await repo.getReportByCheckpointAndMovement(
              checkpointId,
              movementId,
            );
      if (mounted) {
        setState(() {
          _isLoadingReport = false;
          if (serverReport != null) {
            final serverCompleted =
                serverReport.status.toLowerCase() == 'completed';
            if (serverCompleted) {
              _isReportCompleted = true;
            }
            final actionMap = <String, ReportActionSnapshot>{
              for (final a
                  in widget.templateSnapshot?.actions ??
                      const <ReportActionSnapshot>[])
                a.key: a,
            };
            final uploadedPhotoSlots = serverReport.photos
                .map((p) => p.fieldKey)
                .where((k) => k.isNotEmpty)
                .toSet();
            _tasks = _tasks.map((task) {
              if (serverCompleted) {
                return task.copyWith(status: 'completed');
              }
              final action = actionMap[task.code];
              bool isFieldFilled(String key) {
                final v = serverReport.fieldValues[key];
                if (v == null) return false;
                if (v is List) return v.isNotEmpty;
                return v.toString().trim().isNotEmpty;
              }

              bool isPhotoFilled(String key) {
                return uploadedPhotoSlots.contains(key) || isFieldFilled(key);
              }

              if (action != null && action.mode == 'discharge_sessions') {
                final bStatus = (serverReport.bongkarStatus ?? 'NOT_STARTED')
                    .toUpperCase();
                final sCount = serverReport.dischargeSessionsCount;
                final mappedStatus = bStatus == 'FINISHED'
                    ? 'completed'
                    : (bStatus == 'IN_PROGRESS' || sCount > 0
                          ? 'draft'
                          : 'not_started');
                final statusDesc = mappedStatus == 'completed'
                    ? 'Selesai'
                    : (mappedStatus == 'draft' ? 'Berlangsung' : 'Belum mulai');
                return task.copyWith(
                  status: mappedStatus,
                  sessionCount: sCount,
                  description: '$sCount sesi · $statusDesc',
                );
              }
              if (action != null) {
                final rawFields = action.fields.isNotEmpty
                    ? action.fields
                    : (widget.templateSnapshot?.fields
                              .where((f) => f.actionKey == task.code)
                              .toList() ??
                          const <TemplateFieldSnapshot>[]);
                final rawPhotos = action.photoSlots.isNotEmpty
                    ? action.photoSlots
                    : (widget.templateSnapshot?.photoSlots
                              .where((s) => s.actionKey == task.code)
                              .toList() ??
                          const <PhotoSlotSnapshot>[]);
                final actionFields = rawFields
                    .where((f) => f.scope.toUpperCase() != 'CHECKPOINT')
                    .toList();
                final actionPhotos = rawPhotos
                    .where((s) => s.scope.toUpperCase() != 'CHECKPOINT')
                    .toList();
                final anyFilled =
                    actionFields.any((f) => isFieldFilled(f.fieldKey)) ||
                    actionPhotos.any((s) => isPhotoFilled(s.fieldKey));
                if (!anyFilled) return task;

                final reqFields = actionFields.where((f) => f.required);
                final reqPhotos = actionPhotos.where((s) => s.required);
                final allDone = (reqFields.isEmpty && reqPhotos.isEmpty)
                    ? actionFields.every((f) => isFieldFilled(f.fieldKey)) &&
                          actionPhotos.every((s) => isPhotoFilled(s.fieldKey))
                    : reqFields.every((f) => isFieldFilled(f.fieldKey)) &&
                          reqPhotos.every((s) => isPhotoFilled(s.fieldKey));
                final rawActionStatuses =
                    serverReport.fieldValues['__action_statuses'];
                if (rawActionStatuses is Map) {
                  final explicitStatus = rawActionStatuses[task.code]
                      ?.toString()
                      .toLowerCase()
                      .trim();
                  if (explicitStatus == 'completed') {
                    return task.copyWith(status: 'completed');
                  }
                  if (explicitStatus == 'draft') {
                    return task.copyWith(status: 'draft');
                  }
                }
                return task.copyWith(
                  status: (serverCompleted && allDone) ? 'completed' : 'draft',
                );
              }

              final hasFallbackData = task.formValues.keys.any(isFieldFilled);
              if (hasFallbackData) {
                return task.copyWith(status: 'draft');
              }
              return task;
            }).toList();
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingReport = false;
          _loadError = ErrorConstants.resolveError(e).message;
        });
      }
    }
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
          templateSnapshot: widget.templateSnapshot,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _tasks[index] = result;
      });
      if (widget.sessionId != null && widget.checkpointId != null) {
        ref.invalidate(
          checkpointPackingListProgressProvider((
            sessionId: widget.sessionId!,
            checkpointId: widget.checkpointId!,
          )),
        );
      }
      if (!_isReportCompleted &&
          _tasks.isNotEmpty &&
          _tasks.every((t) => t.status == 'completed')) {
        await _completeReport();
      }
    } else if (task.mode == 'discharge_sessions' && mounted) {
      if (widget.sessionId != null && widget.checkpointId != null) {
        ref.invalidate(
          checkpointPackingListProgressProvider((
            sessionId: widget.sessionId!,
            checkpointId: widget.checkpointId!,
          )),
        );
      }
      await _loadReportState();
    }
  }

  Future<void> _showArmadaCompletedLottieDialog() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        Future.delayed(const Duration(milliseconds: 2500), () {
          if (ctx.mounted) {
            Navigator.of(ctx).pop();
          }
        });

        return SafeArea(
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Lottie.asset(
                    'assets/lootie/Success.json',
                    width: 220,
                    height: 220,
                    repeat: false,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Laporan Armada Selesai!',
                    style: AppTypography.titleMedium.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Laporan untuk ${widget.movementName} telah ditandai selesai.',
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmAndCompleteReport() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_outline_rounded,
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Selesaikan Laporan Armada?',
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pastikan seluruh laporan pada armada ini sudah lengkap dan sesuai.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.border),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Batal'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Selesaikan'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true && mounted) {
      await _completeReport();
    }
  }

  Future<bool> _completeReport() async {
    if (_isCompletingReport || _isReportCompleted) return false;

    setState(() {
      _isCompletingReport = true;
    });

    final sessionId = widget.sessionId ?? 'default';
    final checkpointId = widget.checkpointId ?? 'default';
    final reportId = 'REP-$checkpointId-${widget.movementId}';

    try {
      await ref
          .read(reportRepositoryProvider)
          .requestReportCompletion(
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.statusSuccess,
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Laporan armada berhasil diselesaikan!',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        );
        return true;
      }
      return false;
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCompletingReport = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menyelesaikan laporan: ${ErrorConstants.resolveError(e).message}',
            ),
            backgroundColor: AppColors.statusError,
          ),
        );
      }
      return false;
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

    final normalizedType = widget.movementType.trim().toUpperCase();
    final isTruck =
    widget.sequence > 2 ||
        normalizedType == 'TRUCK' ||
        normalizedType == 'TRUK' ||
        normalizedType == 'TRUCKING';
    final completedCount = _tasks.where((t) => t.status == 'completed').length;
    final totalCount = _tasks.length;
    final allCompleted = totalCount > 0 && completedCount == totalCount;
    final isDone =
        _isReportCompleted ||
        (allCompleted && widget.status.toLowerCase() == 'completed');
    final canComplete = ReportPermissionPolicy.canCompleteReport(
      currentUser: currentUser,
      picAssignments: _picList,
      isReportAlreadyCompleted: isDone,
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedArrowLeft02,
            size: 22,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.movementName,
              style: AppTypography.headlineMedium.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 1),
            Text(
              'Tahap ${widget.sequence}',
              style: AppTypography.bodySmall.copyWith(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          if (widget.sessionId != null && widget.sessionId!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Tooltip(
                  message: 'Packing List Kargo',
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        PackingListBottomSheet.show(
                          context,
                          sessionId: widget.sessionId!,
                          stageSequence: widget.sequence,
                        );
                      },
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        alignment: Alignment.center,
                        child: const HugeIcon(
                          icon: HugeIcons.strokeRoundedPackage,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isDone
                      ? AppColors.primary
                      : (widget.status == 'in_progress'
                            ? AppColors.secondarySoft
                            : Colors.white),
                  borderRadius: AppRadius.borderPill,
                  border: isDone
                      ? null
                      : Border.all(
                          color: widget.status == 'in_progress'
                              ? AppColors.secondary.withValues(alpha: 0.55)
                              : AppColors.border,
                        ),
                ),
                child: Text(
                  isDone
                      ? 'Selesai'
                      : (widget.status == 'in_progress'
                            ? 'Dalam Proses'
                            : 'Belum Mulai'),
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDone
                        ? Colors.white
                        : (widget.status == 'in_progress'
                              ? AppColors.statusWarning
                              : AppColors.textSecondary),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadReportState,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isLoadingReport)
                  const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.sm),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                if (_loadError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm2),
                    decoration: BoxDecoration(
                      color: AppColors.statusError.withValues(alpha: 0.08),
                      borderRadius: AppRadius.borderMd,
                      border: Border.all(
                        color: AppColors.statusError.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const HugeIcon(
                          icon: HugeIcons.strokeRoundedAlertCircle,
                          color: AppColors.statusError,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _loadError!,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.statusError,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _loadReportState,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                // 1. Movement Route & Cargo Summary Card
                _buildMovementHeroCard(isTruck),

                const SizedBox(height: AppSpacing.md),

                // 2. Section Header: Daftar Laporan & Progress
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Daftar Laporan',
                      style: AppTypography.titleSmall.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$completedCount dari $totalCount selesai',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: AppRadius.borderPill,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            '${totalCount > 0 ? ((completedCount / totalCount) * 100).round().clamp(0, 100) : 0}%',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: AppRadius.borderPill,
                  child: LinearProgressIndicator(
                    value: totalCount > 0 ? (completedCount / totalCount) : 0.0,
                    minHeight: 7,
                    backgroundColor: const Color(0xFFEEF2F6),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 3. Primary Content: Grouped Task List Card
                _buildGroupedTaskListCard(currentUser),

                const SizedBox(height: AppSpacing.md),

                // 4. Secondary Content: Collapsible PIC Section
                _buildPicSection(),

                if (allCompleted && !isDone && canComplete) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _isCompletingReport
                          ? null
                          : _confirmAndCompleteReport,
                      child: _isCompletingReport
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Selesaikan Laporan Armada',
                              style: AppTypography.buttonText.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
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
      ),
    );
  }

  Widget _buildMovementHeroCard(bool isTruck) {
    String fmtQty(double v) =>
        v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2);
    final unitLabel = (widget.unit != null && widget.unit!.trim().isNotEmpty)
        ? widget.unit!.trim()
        : 'MT';
    final hasAlloc =
        widget.allocatedQuantity != null && widget.allocatedQuantity! > 0;
    final hasMoved = widget.movedQuantity != null && widget.movedQuantity! > 0;
    final movedVal = widget.movedQuantity ?? 0;
    final allocVal = widget.allocatedQuantity ?? 0;
    MasterBarge? matchedBarge;
    if (!isTruck) {
      final barges =
          ref.watch(masterBargesProvider).valueOrNull ?? const <MasterBarge>[];
      final targetName = widget.movementName.trim().toLowerCase();
      for (final b in barges) {
        if (b.name.trim().toLowerCase() == targetName) {
          matchedBarge = b;
          break;
        }
      }
    }

    final headerBadgeText = hasAlloc
        ? '${fmtQty(allocVal)} $unitLabel'
        : (hasMoved
              ? '${fmtQty(movedVal)} $unitLabel'
              : widget.quantityText);
    final showHeaderBadge =
        headerBadgeText.trim().isNotEmpty && headerBadgeText.trim() != '-';

    final hasMetaDetails =
        (matchedBarge != null &&
            (matchedBarge.callSign?.isNotEmpty ?? false)) ||
        (isTruck &&
            widget.parentMovementName != null &&
            widget.parentMovementName!.isNotEmpty) ||
        hasAlloc ||
        hasMoved;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                alignment: Alignment.center,
                child: AppAssetIcon(
                  assetPath: isTruck
                      ? AppAssets.truckIconPath
                      : AppAssets.bargeIconPath,
                  size: 38,
                  cacheWidth: 168,
                  fallbackIcon: isTruck ? AppIcons.truck : AppIcons.vessel,
                  fallbackColor: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTruck ? 'ARMADA TRUK DARAT' : 'ARMADA TONGKANG · LCT',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.movementName,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (showHeaderBadge) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: AppRadius.borderPill,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    headerBadgeText,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (hasMetaDetails) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: () {
                setState(() {
                  _isArmadaExpanded = !_isArmadaExpanded;
                });
              },
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Detail armada',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    HugeIcon(
                      icon: _isArmadaExpanded
                          ? HugeIcons.strokeRoundedArrowUp01
                          : HugeIcons.strokeRoundedArrowDown01,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 200),
              crossFadeState: _isArmadaExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const SizedBox.shrink(),
              secondChild: Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    if (matchedBarge?.callSign != null &&
                        matchedBarge!.callSign!.isNotEmpty)
                      _buildArmadaDetailRow(
                        'Call Sign',
                        matchedBarge.callSign!,
                      ),
                    if (isTruck &&
                        widget.parentMovementName != null &&
                        widget.parentMovementName!.isNotEmpty)
                      _buildArmadaDetailRow(
                        'Armada Induk',
                        widget.parentMovementName!,
                      ),
                    if (hasAlloc)
                      _buildArmadaDetailRow(
                        'Alokasi Muatan',
                        '${fmtQty(allocVal)} $unitLabel',
                      ),
                    if (hasMoved)
                      _buildArmadaDetailRow(
                        'Muatan Terkirim',
                        '${fmtQty(movedVal)} $unitLabel',
                      ),
                  ],
                ),
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(
              height: 1,
              thickness: 1,
              color: AppColors.borderSubtle,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Column(
                  children: [
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedHome01,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    Container(
                      width: 1.5,
                      height: 24,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: AppColors.border,
                    ),
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedLocation01,
                      size: 14,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Asal',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      widget.origin,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tujuan',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      widget.destination,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildArmadaDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTypography.bodySmall.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPicSection() {
    if (_picList.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isPicExpanded = !_isPicExpanded;
              });
            },
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Penanggung Jawab (${_picList.length})',
                    style: AppTypography.titleSmall.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  HugeIcon(
                    icon: _isPicExpanded
                        ? HugeIcons.strokeRoundedArrowUp01
                        : HugeIcons.strokeRoundedArrowDown01,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_isPicExpanded) ...[
            const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _picList.map((pic) {
                  final scopeText =
                      pic.responsibilityScope.trim().isEmpty ||
                          pic.responsibilityScope.toUpperCase() == 'ALL'
                      ? 'Semua Aksi'
                      : pic.responsibilityScope;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            pic.name,
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: AppRadius.borderPill,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            scopeText,
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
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

  Widget _buildGroupedTaskListCard(AuthUser? currentUser) {
    final generalReport =
        (widget.sessionId != null && widget.checkpointId != null)
        ? ref
              .watch(
                checkpointGeneralReportProvider((
                  sessionId: widget.sessionId!,
                  checkpointId: widget.checkpointId!,
                )),
              )
              .valueOrNull
        : null;
    final ciqpRaw =
        (generalReport?.fieldValues['status_ciqp'] ??
                generalReport?.fieldValues['ciqp_status'])
            ?.toString()
            .toUpperCase()
            .trim();
    final isCiqpCleared =
        generalReport?.status == 'completed' || ciqpRaw == 'CLEARED';
    final hasCiqpGatedTask = _tasks.any((t) => t.gateRule == 'ciqp_cleared');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isCiqpCleared && hasCiqpGatedTask) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const HugeIcon(
                  icon: HugeIcons.strokeRoundedInformationCircle,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Lapor CIQP di tab Umum terlebih dulu.',
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
          ),
          child: () {
            final orderedIndices = [
              for (int i = 0; i < _tasks.length; i++)
                if (_tasks[i].status != 'completed') i,
              for (int i = 0; i < _tasks.length; i++)
                if (_tasks[i].status == 'completed') i,
            ];
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: orderedIndices.length,
              separatorBuilder: (context, index) => const Divider(
                height: 1,
                thickness: 1,
                color: Color(0xFFF1F5F9),
              ),
              itemBuilder: (context, pos) {
                final originalIndex = orderedIndices[pos];
                final task = _tasks[originalIndex];
                final isCompleted = task.status == 'completed';
                final isDraft = task.status == 'draft';
                final canEdit = ReportPermissionPolicy.canEditTask(
                  task: task,
                  currentUser: currentUser,
                  picAssignments: _picList,
                );
                final isWaitingCiqp =
                    canEdit &&
                    !isCompleted &&
                    !isCiqpCleared &&
                    task.gateRule == 'ciqp_cleared';

                return InkWell(
                  onTap: () => _openTaskForm(
                    task,
                    originalIndex,
                    isReadOnly: !canEdit || isCompleted,
                  ),
                  borderRadius: BorderRadius.vertical(
                    top: pos == 0 ? const Radius.circular(14) : Radius.zero,
                    bottom: pos == orderedIndices.length - 1
                        ? const Radius.circular(14)
                        : Radius.zero,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Clean Title + Metadata Subtitle (Wajib + Status)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                task.title,
                                style: AppTypography.titleSmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  height: 1.3,
                                  color: canEdit || isCompleted
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (task.mandatory)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: AppColors.statusError
                                              .withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Text(
                                        'Wajib',
                                        style: AppTypography.labelSmall
                                            .copyWith(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.statusErrorDark,
                                            ),
                                      ),
                                    ),
                                  Text(
                                    isCompleted
                                        ? 'Selesai'
                                        : (isWaitingCiqp
                                              ? 'Menunggu CIQP selesai'
                                              : (!canEdit
                                                    ? 'Hanya dapat dilihat'
                                                    : (isDraft
                                                          ? 'Draft tersimpan'
                                                          : 'Belum diisi'))),
                                    style: AppTypography.bodySmall.copyWith(
                                      color: isCompleted
                                          ? AppColors.primary
                                          : AppColors.textSecondary,
                                      fontSize: 12,
                                      fontWeight: isCompleted
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 12),

                        // Compact Action Pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (!canEdit ||
                                    isWaitingCiqp ||
                                    isDraft ||
                                    isCompleted)
                                ? Colors.white
                                : AppColors.primary,
                            borderRadius: AppRadius.borderPill,
                            border:
                                (!canEdit ||
                                    isWaitingCiqp ||
                                    isDraft ||
                                    isCompleted)
                                ? Border.all(
                                    color: (!canEdit || isWaitingCiqp)
                                        ? AppColors.border
                                        : AppColors.primary.withValues(
                                            alpha: 0.3,
                                          ),
                                  )
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isWaitingCiqp && !isCompleted) ...[
                                const HugeIcon(
                                  icon: HugeIcons.strokeRoundedLockPassword,
                                  size: 12,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                !canEdit || isCompleted
                                    ? 'Lihat'
                                    : (isWaitingCiqp
                                          ? 'Terkunci'
                                          : (isDraft
                                                ? 'Lanjutkan'
                                                : task.actionLabel)),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: isCompleted
                                      ? AppColors.primary
                                      : (!canEdit || isWaitingCiqp
                                            ? AppColors.textSecondary
                                            : (isDraft
                                                  ? AppColors.primary
                                                  : Colors.white)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }(),
        ),
      ],
    );
  }
}
