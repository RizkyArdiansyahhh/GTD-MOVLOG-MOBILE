import 'package:action_slider/action_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/error_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../shared/widgets/gtd_error_state.dart';
import '../../../../shared/widgets/gtd_loading.dart';
import '../../../../shared/widgets/gtd_status_badge.dart';
import '../../../../shared/widgets/gtd_top_toast.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
import '../../../master_data/presentation/providers/master_data_providers.dart';
import '../../../reports/domain/entities/activity_report.dart';
import '../../../reports/domain/entities/template_snapshot.dart';
import '../../../reports/presentation/models/mock_report_task.dart';
import '../../../reports/presentation/screens/report_task_form_screen.dart';
import '../../data/repositories/online_movement_repository.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/entities/assignment_activity.dart';
import '../../domain/entities/movement.dart';
import '../../domain/entities/packing_list_progress.dart';
import '../providers/assignment_providers.dart';
import '../providers/movement_providers.dart';
import '../providers/packing_list_progress_providers.dart';
import '../widgets/add_movement_dialog.dart';
import '../widgets/assignment_stage_stepper.dart';
import '../widgets/delete_movement_sheet.dart';
import '../widgets/movement_card.dart';
import '../widgets/packing_list_bottom_sheet.dart';
import '../widgets/packing_list_progress_card.dart';
import '../widgets/quantity_progress_card.dart';
import 'movement_detail_screen.dart';

/// Clean operational Assignment Detail Screen featuring 4-stage operational checkpoint stepper,
/// armada-based movement management (Tongkang/Truck), and direct per-armada reporting.
class AssignmentDetailScreen extends ConsumerStatefulWidget {
  const AssignmentDetailScreen({
    super.key,
    required this.assignmentId,
    this.initialSequence,
  });

  final String assignmentId;
  final int? initialSequence;

  /// Formats the route matching the summary card layout:
  /// If origin and destination differ, formats as `Origin → Destination`.
  /// If they are identical, formats as single location without redundancy.
  static String formatRoute(Assignment assignment) {
    final orig = assignment.origin?.trim() ?? '';
    final dest = assignment.destination?.trim() ?? '';

    if (orig.isNotEmpty && dest.isNotEmpty) {
      if (orig.toLowerCase() == dest.toLowerCase()) {
        return orig;
      }
      return '$orig → $dest';
    } else if (orig.isNotEmpty) {
      return orig;
    } else if (dest.isNotEmpty) {
      return dest;
    }

    final loc = assignment.location.trim();
    final cust = (assignment.customerName ?? '').trim();

    if (loc.isNotEmpty && cust.isNotEmpty) {
      if (loc.toLowerCase() == cust.toLowerCase()) {
        return loc;
      }
      return '$loc → $cust';
    } else if (loc.isNotEmpty) {
      return loc;
    } else if (cust.isNotEmpty) {
      return cust;
    }

    return 'Lokasi belum ditentukan';
  }

  /// Formats the total unit subtitle:
  /// e.g. `Total 2 unit`
  static String? formatTotalUnitSubtitle(Assignment assignment) {
    if (assignment.totalQuantity == null || assignment.totalQuantity! <= 0) {
      return null;
    }
    final qtyStr = assignment.totalQuantity!.toStringAsFixed(
      assignment.totalQuantity!.truncateToDouble() == assignment.totalQuantity!
          ? 0
          : 1,
    );
    final unitStr =
        (assignment.unit != null && assignment.unit!.trim().isNotEmpty)
        ? assignment.unit!.trim().toLowerCase()
        : 'unit';
    return 'Total $qtyStr $unitStr';
  }

  /// Extracts clean cargo description without trailing total quantity ambiguity.
  static String formatCargo(Assignment assignment) {
    if (assignment.cargoName != null &&
        assignment.cargoName!.trim().isNotEmpty) {
      return assignment.cargoName!.trim();
    }
    return assignment.title.trim();
  }

  /// Formats the cargo and quantity inline:
  /// e.g. `Excavator CAT 320, Bulldozer CAT D6R · 2 Unit`
  static String formatEquipmentSummary(Assignment assignment) {
    final cargo =
        (assignment.cargoName != null &&
            assignment.cargoName!.trim().isNotEmpty)
        ? assignment.cargoName!.trim()
        : assignment.title.trim();

    if (assignment.totalQuantity != null && assignment.totalQuantity! > 0) {
      final qtyStr = assignment.totalQuantity!.toStringAsFixed(
        assignment.totalQuantity!.truncateToDouble() ==
                assignment.totalQuantity!
            ? 0
            : 1,
      );
      final unitStr =
          (assignment.unit != null && assignment.unit!.trim().isNotEmpty)
          ? assignment.unit!.trim()
          : 'Unit';
      return '$cargo · $qtyStr $unitStr';
    }
    return cargo;
  }

  @override
  ConsumerState<AssignmentDetailScreen> createState() =>
      _AssignmentDetailScreenState();
}

class _AssignmentDetailScreenState
    extends ConsumerState<AssignmentDetailScreen> {
  int _selectedSequence = 1;
  String _selectedCategoryTab = 'overview';
  bool _hasInitializedSequence = false;
  bool _isCompletingStage = false;
  bool _hasPrecachedArmadaIcons = false;
  final Map<String, String> _generalTaskStatusOverrides = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasPrecachedArmadaIcons) {
      _hasPrecachedArmadaIcons = true;
      AppAssets.precacheArmadaIcons(context);
    }
  }

  void _initSelectedSequence(Assignment assignment) {
    if (_hasInitializedSequence) return;
    _hasInitializedSequence = true;

    if (widget.initialSequence != null &&
        assignment.activities.any(
          (a) => a.checkpointSequence == widget.initialSequence,
        )) {
      _selectedSequence = widget.initialSequence!;
      return;
    }

    final activeStage = assignment.activities.firstWhere(
      (a) => a.status == 'in_progress',
      orElse: () => assignment.activities.isNotEmpty
          ? assignment.activities.first
          : const AssignmentActivity(
              id: '',
              type: 'tongkang',
              title: 'Kapal',
              quantityText: '',
              estimatedTime: '',
              status: 'in_progress',
              canReport: true,
              checkpointSequence: 1,
            ),
    );

    _selectedSequence = activeStage.checkpointSequence ?? 1;
  }

  Future<void> _openAddMovementDialog(
    Assignment assignment,
    AssignmentActivity currentStage, [
    int existingCount = 0,
  ]) async {
    final checkpointId = currentStage.checkpointId ?? currentStage.id;
    final movRepo = ref.read(movementRepositoryProvider);
    List<Movement> availableParents = [];

    final currentMovements = await movRepo.getMovementsForCheckpoint(
      sessionId: assignment.id,
      sequence: _selectedSequence,
      checkpointId: checkpointId,
    );
    final count = currentMovements.length > existingCount
        ? currentMovements.length
        : existingCount;

    if (_selectedSequence == 3) {
      final step1Stage = assignment.activities.firstWhere(
        (a) => (a.checkpointSequence ?? 0) == 1,
        orElse: () => currentStage,
      );
      final step1ChkId = step1Stage.checkpointId ?? step1Stage.id;
      availableParents = await movRepo.getMovementsForCheckpoint(
        sessionId: assignment.id,
        sequence: 1,
        checkpointId: step1ChkId,
      );
    }

    if (!mounted) return;

    final isTongkang = _selectedSequence <= 2;
    final defaultNewName = isTongkang
        ? 'Tongkang ${count + 1}'
        : 'Truk ${count + 1}';

    String? remainingQuotaText;
    final totalSessionQty = assignment.totalQuantity ?? 0.0;
    if (totalSessionQty > 0) {
      final allocatedSum = currentMovements.fold<double>(
        0.0,
        (sum, m) => sum + (m.allocatedQuantity ?? 0.0),
      );
      final remaining = (totalSessionQty - allocatedSum).clamp(
        0.0,
        totalSessionQty,
      );
      final unitLabel = (assignment.unit?.trim().isNotEmpty ?? false)
          ? assignment.unit!.trim()
          : 'Ton';
      final remStr = remaining % 1 == 0
          ? remaining.toInt().toString()
          : remaining.toStringAsFixed(1);
      remainingQuotaText = '$remStr $unitLabel';
    }

    final existingNames = currentMovements
        .map((m) => m.movementName.trim().toLowerCase())
        .where((n) => n.isNotEmpty)
        .toSet();

    final allocationSummary = await ref
        .read(
          sessionAllocationSummaryProvider((
            sessionId: assignment.id,
            checkpointId: checkpointId,
          )).future,
        )
        .catchError((_) => null);

    if (!mounted) return;

    final createdName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return AddMovementDialog(
          sequence: _selectedSequence,
          defaultName: defaultNewName,
          availableParents: availableParents,
          existingMovementNames: existingNames,
          remainingQuotaText: remainingQuotaText,
          allocationSummary: allocationSummary,
          onSubmit:
              (
                movementName,
                parentMovementId, {
                bargeId,
                truckId,
                capacityTon,
                callSign,
                brandModel,
                vendorName,
                allocatedQuantity,
                allocatedUnit,
                clientEventId,
              }) async {
                final clientUlid = IdGenerator.generateUlid();
                final movementType = isTongkang ? 'TONGKANG' : 'TRUCK';

                await ref
                    .read(movementRepositoryProvider)
                    .createMovement(
                      id: clientUlid,
                      sessionId: assignment.id,
                      checkpointId: checkpointId,
                      movementName: movementName,
                      movementType: movementType,
                      parentMovementId: parentMovementId,
                      sequence: _selectedSequence,
                      bargeId: bargeId,
                      truckId: truckId,
                      capacityTon: capacityTon,
                      callSign: callSign,
                      brandModel: brandModel,
                      vendorName: vendorName,
                      allocatedQuantity: allocatedQuantity,
                      allocatedUnit: allocatedUnit,
                      clientEventId: clientEventId,
                    );

                if (bargeId == null && isTongkang) {
                  ref.invalidate(masterBargesProvider);
                } else if (truckId == null && !isTongkang) {
                  ref.invalidate(masterTrucksProvider);
                }

                final movKey = (
                  sessionId: assignment.id,
                  sequence: _selectedSequence,
                  checkpointId: checkpointId,
                );
                ref.invalidate(checkpointMovementsProvider(movKey));
                ref.invalidate(watchCheckpointMovementsProvider(movKey));
                ref.invalidate(
                  checkpointPackingListProgressProvider((
                    sessionId: assignment.id,
                    checkpointId: checkpointId,
                  )),
                );
                ref.invalidate(
                  sessionAllocationSummaryProvider((
                    sessionId: assignment.id,
                    checkpointId: checkpointId,
                  )),
                );
                ref.invalidate(assignmentDetailProvider(widget.assignmentId));
                ref.invalidate(assignmentListProvider);
                ref.invalidate(dashboardSummaryProvider);
                ref.invalidate(recentActivitiesProvider);
              },
        );
      },
    );

    if (createdName != null && createdName.isNotEmpty && mounted) {
      final repo = ref.read(movementRepositoryProvider);
      final warnings = repo is OnlineMovementRepository
          ? repo.lastWarnings
          : const <Map<String, dynamic>>[];
      if (warnings.isNotEmpty) {
        final warningText = warnings
            .map((w) => w['message']?.toString() ?? '')
            .where((m) => m.isNotEmpty)
            .join('\n');
        GtdTopToast.show(
          context,
          title: 'Armada ditambahkan dengan peringatan',
          description: warningText.isNotEmpty
              ? '$createdName: $warningText'
              : '$createdName telah masuk ke daftar tahap ini.',
          icon: Icons.warning_amber_rounded,
          duration: const Duration(seconds: 5),
        );
      } else {
        GtdTopToast.show(
          context,
          title: 'Armada berhasil ditambahkan',
          description: '$createdName telah masuk ke daftar tahap ini.',
        );
      }
    }
  }

  Future<void> _confirmDeleteMovement(
    Assignment assignment,
    AssignmentActivity currentStage,
    Movement movement,
  ) async {
    final checkpointId = currentStage.checkpointId ?? currentStage.id;
    final deleted = await DeleteMovementSheet.show(
      context,
      movement: movement,
      sequence: _selectedSequence,
      onConfirmDelete: () async {
        await ref
            .read(movementRepositoryProvider)
            .deleteMovement(sessionId: assignment.id, movementId: movement.id);

        final movKey = (
          sessionId: assignment.id,
          sequence: _selectedSequence,
          checkpointId: checkpointId,
        );
        ref.invalidate(checkpointMovementsProvider(movKey));
        ref.invalidate(watchCheckpointMovementsProvider(movKey));
        ref.invalidate(assignmentDetailProvider(widget.assignmentId));
        ref.invalidate(assignmentListProvider);
        ref.invalidate(dashboardSummaryProvider);
        ref.invalidate(recentActivitiesProvider);
      },
    );

    if (deleted == true && mounted) {
      GtdTopToast.show(
        context,
        title: 'Armada berhasil dihapus',
        description: '${movement.movementName} dihapus dari tahap ini.',
      );
    }
  }

  Future<bool?> _showStageCompletedLottieDialog(
    String stageTitle, {
    bool isAllPicStagesDone = false,
  }) async {
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.white,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (ctx, anim, secondaryAnim) {
        Future.delayed(const Duration(milliseconds: 3000), () {
          if (ctx.mounted && Navigator.of(ctx).canPop()) {
            Navigator.of(ctx).pop();
          }
        });

        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                children: [
                  const Spacer(),
                  Lottie.asset(
                    'assets/lootie/Success.json',
                    width: 260,
                    height: 260,
                    repeat: false,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isAllPicStagesDone
                        ? 'Semua Tugasmu Beres!'
                        : 'Mantap! Tahap $stageTitle Selesai',
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isAllPicStagesDone
                        ? 'Tahap $stageTitle selesai dan seluruh tugasmu di pengiriman ini sudah tuntas. Terima kasih!'
                        : 'Kerja bagus! Semua laporan tahap ini sudah beres, yuk lanjut ke tahap berikutnya.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(),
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
                      onPressed: () {
                        if (Navigator.of(ctx).canPop()) {
                          Navigator.of(ctx).pop();
                        }
                      },
                      child: const Text('Oke, Lanjut'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim, secondaryAnim, child) {
        return FadeTransition(opacity: anim, child: child);
      },
    );
  }

  Future<void> _completeStage(
    Assignment assignment,
    AssignmentActivity currentStage,
  ) async {
    if (!mounted) return;

    setState(() => _isCompletingStage = true);

    try {
      final checkpointId = currentStage.checkpointId ?? currentStage.id;
      await ref
          .read(assignmentRepositoryProvider)
          .requestCheckpointCompletion(
            sessionId: assignment.id,
            checkpointId: checkpointId,
          );

      ref.invalidate(assignmentDetailProvider(widget.assignmentId));
      ref.invalidate(assignmentListProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(recentActivitiesProvider);
      for (final act in assignment.activities) {
        final actChkId = act.checkpointId ?? act.id;
        final seq = act.checkpointSequence ?? _selectedSequence;
        final actMovKey = (
          sessionId: assignment.id,
          sequence: seq,
          checkpointId: actChkId,
        );
        ref.invalidate(checkpointMovementsProvider(actMovKey));
        ref.invalidate(watchCheckpointMovementsProvider(actMovKey));
      }

      if (mounted) {
        final currentUserId = ref.read(currentUserProvider)?.id;
        final currentSeq = currentStage.checkpointSequence ?? _selectedSequence;
        final hasNextAssignedStage = assignment.activities.any((act) {
          final seq = act.checkpointSequence ?? 0;
          return seq > currentSeq && act.isUserAssignedPic(currentUserId);
        });
        await _showStageCompletedLottieDialog(
          currentStage.title,
          isAllPicStagesDone: !hasNextAssignedStage,
        );

        if (mounted && _selectedSequence < 4) {
          setState(() => _selectedSequence += 1);
        }
      }
    } catch (e) {
      if (mounted) {
        final descriptor = ErrorConstants.resolveError(e);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusError,
            behavior: SnackBarBehavior.floating,
            content: Text('Gagal menyelesaikan tahap: ${descriptor.message}'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCompletingStage = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignmentAsync = ref.watch(
      assignmentDetailProvider(widget.assignmentId),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: AppColors.borderSubtle,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedArrowLeft02,
            size: 22,
            color: AppColors.textPrimary,
            strokeWidth: 2.0,
          ),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Detail Shipment',
          style: AppTypography.headlineMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        actions: [
          IconButton(
            icon: const HugeIcon(
              icon: HugeIcons.strokeRoundedRefresh,
              size: 20,
              color: AppColors.textPrimary,
              strokeWidth: 2.0,
            ),
            tooltip: 'Muat Ulang Data',
            onPressed: () {
              ref.invalidate(assignmentDetailProvider(widget.assignmentId));
              final currentList = assignmentAsync.valueOrNull?.activities ?? [];
              for (final act in currentList) {
                final chkId = act.checkpointId ?? act.id;
                final seq = act.checkpointSequence ?? _selectedSequence;
                ref.invalidate(
                  checkpointMovementsProvider((
                    sessionId: widget.assignmentId,
                    sequence: seq,
                    checkpointId: chkId,
                  )),
                );
                ref.invalidate(
                  checkpointGeneralReportProvider((
                    sessionId: widget.assignmentId,
                    checkpointId: chkId,
                  )),
                );
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: assignmentAsync.when(
          data: (assignment) {
            _initSelectedSequence(assignment);

            final currentStage = assignment.activities.firstWhere(
              (a) => (a.checkpointSequence ?? 0) == _selectedSequence,
              orElse: () => AssignmentActivity(
                id: 'chk-$_selectedSequence',
                checkpointId: 'chk-$_selectedSequence',
                checkpointSequence: _selectedSequence,
                type: _selectedSequence <= 2 ? 'tongkang' : 'truck',
                title:
                    AssignmentStageStepper.stageTitles[_selectedSequence - 1],
                quantityText: '',
                estimatedTime: '',
                status: _selectedSequence == 1 ? 'in_progress' : 'pending',
                canReport: true,
              ),
            );

            final authUser = ref.watch(
              globalAuthProvider.select((s) => s.user),
            );
            final isFieldWorker =
                authUser != null &&
                authUser.roles.any(
                  (r) =>
                      r.toLowerCase() == 'field-worker' ||
                      r.toLowerCase() == 'field_worker',
                ) &&
                !authUser.roles.any(
                  (r) =>
                      r.toLowerCase() == 'super-admin' ||
                      r.toLowerCase() == 'supervisor' ||
                      r.toLowerCase() == 'staff',
                );
            final isStagePic =
                !isFieldWorker || currentStage.isUserAssignedPic(authUser.id);

            final checkpointId = currentStage.checkpointId ?? currentStage.id;
            final canAddMovement =
                isStagePic &&
                (_selectedSequence == 1 || _selectedSequence == 3) &&
                currentStage.status != 'completed';

            final cargoDisplay = AssignmentDetailScreen.formatCargo(assignment);
            final totalQtyDisplay =
                AssignmentDetailScreen.formatTotalUnitSubtitle(assignment);
            final routeDisplay = AssignmentDetailScreen.formatRoute(assignment);

            final movementsAsync = ref.watch(
              watchCheckpointMovementsProvider((
                sessionId: assignment.id,
                sequence: _selectedSequence,
                checkpointId: checkpointId,
              )),
            );

            final packingProgressAsync = ref.watch(
              checkpointPackingListProgressProvider((
                sessionId: assignment.id,
                checkpointId: checkpointId,
              )),
            );

            final generalTasks = _getGeneralTasksForStage(
              currentStage,
              _selectedSequence,
            );
            final hasUmumTab = generalTasks.isNotEmpty;
            final activeTab = (_selectedCategoryTab == 'umum' && !hasUmumTab)
                ? 'overview'
                : _selectedCategoryTab;
            final armadaTabLabel = _selectedSequence <= 2 ? 'Tongkang' : 'Truk';

            final generalReportAsync = ref.watch(
              checkpointGeneralReportProvider((
                sessionId: widget.assignmentId,
                checkpointId: checkpointId,
              )),
            );
            final generalReportCompleted =
                generalReportAsync.valueOrNull?.status == 'completed';

            final movementsList = movementsAsync.valueOrNull ?? const [];
            final allReportsCompleted =
                movementsList.isNotEmpty &&
                movementsList.every((m) => m.status == 'completed');
            final plProgressForGate = packingProgressAsync.valueOrNull;
            final activePlItems =
                plProgressForGate?.items.where((i) => i.isActive).toList() ??
                const [];
            final packingListCompleted =
                activePlItems.isEmpty ||
                activePlItems.every((i) {
                  final isInvalidOver =
                      i.measureType.toUpperCase() == 'COUNT' && i.isOver100;
                  return !isInvalidOver &&
                      (i.percentage >= 100.0 || i.isWithinTolerance);
                });
            final showCompleteStageBar =
                isStagePic &&
                currentStage.status == 'in_progress' &&
                allReportsCompleted &&
                packingListCompleted;

            return Column(
              children: [
                // Fixed Top Section: Hero Stepper, Master Packing List, & Category Tabs
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    14,
                    AppSpacing.md,
                    12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // A & B. HERO SHIPMENT CARD (Colored Navy + Gold Header + 4-Stage Stepper)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.borderSubtle),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 16,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              color: AppColors.primary,
                              padding: const EdgeInsets.all(16),
                              child: _buildTrackingHeader(assignment),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                16,
                                16,
                                14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AssignmentStageStepper(
                                    stages: assignment.activities,
                                    selectedSequence: _selectedSequence,
                                    currentUserId: authUser?.id,
                                    dimUnassignedStages: isFieldWorker,
                                    onStageSelected: (seq) {
                                      final nextStage = assignment.activities
                                          .firstWhere(
                                            (a) =>
                                                (a.checkpointSequence ?? 0) ==
                                                seq,
                                            orElse: () => AssignmentActivity(
                                              id: 'chk-$seq',
                                              checkpointId: 'chk-$seq',
                                              checkpointSequence: seq,
                                              type: seq <= 2
                                                  ? 'tongkang'
                                                  : 'truck',
                                              title: AssignmentStageStepper
                                                  .stageTitles[seq - 1],
                                              quantityText: '',
                                              estimatedTime: '',
                                              status: seq == 1
                                                  ? 'in_progress'
                                                  : 'pending',
                                              canReport: true,
                                            ),
                                          );
                                      final nextHasUmum =
                                          _getGeneralTasksForStage(
                                            nextStage,
                                            seq,
                                          ).isNotEmpty;
                                      setState(() {
                                        _selectedSequence = seq;
                                        if (_selectedCategoryTab == 'umum' &&
                                            !nextHasUmum) {
                                          _selectedCategoryTab = 'overview';
                                        }
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // C. KARTU MASTER PACKING LIST (fokus persentase, tap buka bottom sheet)
                      _buildMasterPackingListCard(
                        assignment: assignment,
                        movementsAsync: movementsAsync,
                        packingProgressAsync: packingProgressAsync,
                      ),

                      const SizedBox(height: 14),

                      // D. TAB KATEGORI DI BAWAH STEPPER (Overview | Umum | Tongkang/Truk)
                      _buildCategoryTabBar(
                        activeTab: activeTab,
                        hasUmumTab: hasUmumTab,
                        armadaLabel: armadaTabLabel,
                        showArmadaAlert:
                            movementsAsync.hasValue &&
                            movementsList.isEmpty &&
                            canAddMovement,
                      ),
                    ],
                  ),
                ),

                // Scrollable Tab Content Area
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      ref.invalidate(
                        assignmentDetailProvider(widget.assignmentId),
                      );
                      final movKey = (
                        sessionId: assignment.id,
                        sequence: _selectedSequence,
                        checkpointId: checkpointId,
                      );
                      ref.invalidate(checkpointMovementsProvider(movKey));
                      ref.invalidate(watchCheckpointMovementsProvider(movKey));
                      ref.invalidate(
                        checkpointGeneralReportProvider((
                          sessionId: assignment.id,
                          checkpointId: checkpointId,
                        )),
                      );
                      ref.invalidate(
                        checkpointPackingListProgressProvider((
                          sessionId: assignment.id,
                          checkpointId: checkpointId,
                        )),
                      );
                      ref.invalidate(
                        sessionAllocationSummaryProvider((
                          sessionId: assignment.id,
                          checkpointId: checkpointId,
                        )),
                      );
                      await ref
                          .read(
                            assignmentDetailProvider(
                              widget.assignmentId,
                            ).future,
                          )
                          .then((_) {}, onError: (_) {});
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        6,
                        AppSpacing.md,
                        16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (activeTab == 'overview') ...[
                            _buildStageOverviewRequirementsCard(
                              currentStage: currentStage,
                              isStagePic: isStagePic,
                              generalTasksCount: generalTasks.length,
                              generalReportCompleted: generalReportCompleted,
                              movements: movementsList,
                              packingProgress: packingProgressAsync.valueOrNull,
                              warnings:
                                  packingProgressAsync.valueOrNull?.warnings ??
                                  const [],
                            ),
                            const SizedBox(height: 16),
                            _buildShipmentDetailsCard(
                              cargoDisplay: cargoDisplay,
                              totalQtyDisplay: totalQtyDisplay,
                              routeDisplay: routeDisplay,
                            ),
                            const SizedBox(height: 16),
                            _buildStagePicCard(
                              currentStage: currentStage,
                              isStagePic: isStagePic,
                              currentUserId: authUser?.id,
                              currentUserName: authUser?.name,
                            ),
                          ] else if (activeTab == 'umum' && hasUmumTab) ...[
                            _buildGeneralReportCard(
                              assignment,
                              currentStage,
                              checkpointId,
                              isStagePic: isStagePic,
                            ),
                          ] else ...[
                            // Task-First Primary Action List: Armada / Movements
                            Text(
                              'Daftar Armada',
                              style: AppTypography.titleMedium.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),

                            const SizedBox(height: 14),

                            movementsAsync.when(
                              data: (movements) {
                                if (movements.isEmpty) {
                                  return Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.fromLTRB(
                                      18,
                                      18,
                                      10,
                                      0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(
                                            0xFF0F172A,
                                          ).withValues(alpha: 0.04),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      crossAxisAlignment: canAddMovement
                                          ? CrossAxisAlignment.end
                                          : CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Padding(
                                            padding: EdgeInsets.only(
                                              bottom: canAddMovement ? 18 : 16,
                                              top: canAddMovement ? 0 : 4,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  _selectedSequence <= 2
                                                      ? 'Belum ada tongkang'
                                                      : 'Belum ada truk',
                                                  style: AppTypography
                                                      .titleMedium
                                                      .copyWith(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: AppColors
                                                            .textPrimary,
                                                      ),
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  _emptyArmadaSubtitle(
                                                    sequence: _selectedSequence,
                                                    canAddMovement:
                                                        canAddMovement,
                                                  ),
                                                  style: AppTypography.bodySmall
                                                      .copyWith(
                                                        fontSize: 12.5,
                                                        color: AppColors
                                                            .textSecondary,
                                                        height: 1.4,
                                                      ),
                                                ),
                                                if (canAddMovement) ...[
                                                  const SizedBox(height: 16),
                                                  ElevatedButton(
                                                    onPressed: () =>
                                                        _openAddMovementDialog(
                                                          assignment,
                                                          currentStage,
                                                        ),
                                                    style: ElevatedButton.styleFrom(
                                                      backgroundColor:
                                                          AppColors.primary,
                                                      foregroundColor:
                                                          Colors.white,
                                                      elevation: 0,
                                                      minimumSize: const Size(
                                                        0,
                                                        38,
                                                      ),
                                                      tapTargetSize:
                                                          MaterialTapTargetSize
                                                              .shrinkWrap,
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 16,
                                                            vertical: 10,
                                                          ),
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              10,
                                                            ),
                                                      ),
                                                      textStyle:
                                                          const TextStyle(
                                                            fontSize: 13,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      _selectedSequence <= 2
                                                          ? 'Tambah Tongkang'
                                                          : 'Tambah Truk',
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: canAddMovement ? 132 : 108,
                                          height: canAddMovement ? 132 : 108,
                                          child: Image.asset(
                                            'assets/icons/not_acailable_icon.webp',
                                            fit: BoxFit.contain,
                                            alignment: Alignment.bottomRight,
                                            errorBuilder: (_, __, ___) =>
                                                const SizedBox.shrink(),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }

                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (!isStagePic) ...[
                                      Container(
                                        margin: const EdgeInsets.only(
                                          bottom: 10,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF8FAFC),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: AppColors.borderSubtle,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              AppIcons.lock,
                                              size: 16,
                                              color: AppColors.textSecondary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                'Anda bukan PIC tahap ini. Daftar armada ditampilkan nonaktif sebagai informasi.',
                                                style: AppTypography.bodySmall
                                                    .copyWith(
                                                      fontSize: 12,
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    ...movements.map((mov) {
                                      String? manifestSummary;
                                      if (_selectedSequence == 2 ||
                                          _selectedSequence == 4) {
                                        final progress =
                                            packingProgressAsync.valueOrNull;
                                        final movManifest = progress
                                            ?.manifestForMovement(mov.id);
                                        if (movManifest != null &&
                                            movManifest.isNotEmpty) {
                                          final itemCount = movManifest.length;
                                          final totalLoaded = movManifest.values
                                              .fold<double>(
                                                0.0,
                                                (sum, e) =>
                                                    sum + e.loadedQuantity,
                                              );
                                          final totalRem = movManifest.values
                                              .fold<double>(
                                                0.0,
                                                (sum, e) =>
                                                    sum + e.remainingQuantity,
                                              );
                                          final isSingleUnit =
                                              progress
                                                  ?.overall
                                                  .calculationMode ==
                                              'single_unit';
                                          final plUnit =
                                              progress?.overall.unit?.trim() ??
                                              '';
                                          String fmt(double v) => v % 1 == 0
                                              ? v.toInt().toString()
                                              : v.toStringAsFixed(1);
                                          if (isSingleUnit &&
                                              plUnit.isNotEmpty) {
                                            manifestSummary =
                                                totalRem <= 0.0001
                                                ? 'Muatan $itemCount item (${fmt(totalLoaded)} $plUnit) • Selesai'
                                                : 'Muatan $itemCount item (${fmt(totalLoaded)} $plUnit) • Sisa ${fmt(totalRem)} $plUnit';
                                          } else {
                                            manifestSummary =
                                                'Muatan $itemCount item dari tahap sebelumnya';
                                          }
                                        }
                                      }
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 14,
                                        ),
                                        child: MovementCard(
                                          movement: mov,
                                          sequence: _selectedSequence,
                                          template: currentStage.template,
                                          parentMovementName: null,
                                          isDisabled: !isStagePic,
                                          unit: assignment.unit,
                                          manifestSummary: manifestSummary,
                                          onDeletePressed:
                                              (isStagePic &&
                                                  (_selectedSequence == 1 ||
                                                      _selectedSequence == 3) &&
                                                  currentStage.status !=
                                                      'completed' &&
                                                  mov.status != 'completed')
                                              ? () => _confirmDeleteMovement(
                                                  assignment,
                                                  currentStage,
                                                  mov,
                                                )
                                              : null,
                                          onCardTapped: () =>
                                              _openMovementDetail(
                                                mov,
                                                currentStage,
                                              ),
                                          onReportPressed: () =>
                                              _openMovementDetail(
                                                mov,
                                                currentStage,
                                              ),
                                        ),
                                      );
                                    }),
                                    if (canAddMovement)
                                      SizedBox(
                                        width: double.infinity,
                                        height: 46,
                                        child: OutlinedButton.icon(
                                          onPressed: () =>
                                              _openAddMovementDialog(
                                                assignment,
                                                currentStage,
                                              ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppColors.primary,
                                            backgroundColor: Colors.white,
                                            side: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                          ),
                                          icon: const HugeIcon(
                                            icon: HugeIcons
                                                .strokeRoundedAddCircle,
                                            size: 18,
                                            color: AppColors.primary,
                                          ),
                                          label: Text(
                                            _selectedSequence == 1
                                                ? 'Tambah Tongkang'
                                                : 'Tambah Truk',
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                              loading: () => const Padding(
                                padding: EdgeInsets.all(AppSpacing.lg),
                                child: Center(
                                  child: GtdLoading(
                                    message: 'Memuat armada...',
                                  ),
                                ),
                              ),
                              error: (err, _) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.sm,
                                ),
                                child: GtdErrorState(
                                  title: ErrorConstants.resolveError(err).title,
                                  message: ErrorConstants.resolveError(
                                    err,
                                  ).message,
                                  onRetry: () {
                                    final movKey = (
                                      sessionId: assignment.id,
                                      sequence: _selectedSequence,
                                      checkpointId: checkpointId,
                                    );
                                    ref.invalidate(
                                      checkpointMovementsProvider(movKey),
                                    );
                                    ref.invalidate(
                                      watchCheckpointMovementsProvider(movKey),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: AppSpacing.lg),
                          if (isStagePic &&
                              currentStage.status == 'in_progress' &&
                              !showCompleteStageBar)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: AppRadius.borderMd,
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Text(
                                !allReportsCompleted
                                    ? 'Tahap belum bisa diselesaikan: masih ada armada yang belum berstatus Selesai.'
                                    : activePlItems.any(
                                        (i) =>
                                            i.measureType.toUpperCase() ==
                                                'COUNT' &&
                                            i.isOver100,
                                      )
                                    ? 'Tahap belum bisa diselesaikan: ada item COUNT pada Packing List yang melebihi 100%.'
                                    : 'Tahap belum bisa diselesaikan: progres Packing List baru ${(plProgressForGate?.overall.percentage ?? 0).round()}% (belum 100%).',
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Sticky Gojek-style Bottom CTA when stage is ready to complete
                if (showCompleteStageBar)
                  _buildCompleteStageBottomBar(assignment, currentStage),
              ],
            );
          },
          loading: () => const Center(
            child: GtdLoading(message: 'Memuat detail assignment...'),
          ),
          error: (err, stack) => Padding(
            padding: AppSpacing.paddingLg,
            child: _buildAssignmentErrorState(context, err),
          ),
        ),
      ),
    );
  }

  Widget _buildAssignmentErrorState(BuildContext context, Object err) {
    if (err is ApiException &&
        (err.statusCode == 403 || err.statusCode == 404)) {
      final isForbidden = err.statusCode == 403;
      return GtdErrorState(
        title: isForbidden ? 'Akses Ditolak' : 'Sesi Tidak Ditemukan',
        message: isForbidden
            ? 'Anda tidak punya akses ke sesi ini'
            : 'Sesi tidak tersedia',
        retryLabel: 'Kembali ke Inbox',
        onRetry: () => context.go('/notifications'),
      );
    }

    final descriptor = ErrorConstants.resolveError(err);
    return GtdErrorState(
      title: descriptor.title,
      message: descriptor.message,
      onRetry: () =>
          ref.invalidate(assignmentDetailProvider(widget.assignmentId)),
    );
  }

  Widget _buildTrackingHeader(Assignment assignment) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: const HugeIcon(
            icon: HugeIcons.strokeRoundedPackage,
            size: 22,
            color: AppColors.primary,
            strokeWidth: 2.0,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Shipment ID',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                assignment.assignmentNumber,
                style: AppTypography.titleLarge.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        GtdStatusBadge(
          status: assignment.status,
          backgroundColor: AppColors.statusInTransitSoft,
          textColor: AppColors.statusInTransit,
          fontSize: 12,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        ),
      ],
    );
  }

  Widget _buildStagePicCard({
    required AssignmentActivity currentStage,
    required bool isStagePic,
    String? currentUserId,
    String? currentUserName,
  }) {
    final picIds = currentStage.assignedPicUserIds ?? const <String>[];
    final hasPics = picIds.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasPics
                          ? 'Penanggung Jawab (${picIds.length})'
                          : 'Penanggung Jawab',
                      style: AppTypography.titleSmall.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasPics
                          ? '${picIds.length} petugas PIC ditugaskan pada tahap ini'
                          : 'Belum ada PIC ditetapkan',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isStagePic
                      ? const Color(0xFFF1F5F9)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  isStagePic ? 'Anda PIC' : 'Bukan PIC',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isStagePic
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (hasPics) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
            ),
            ...picIds.asMap().entries.map((entry) {
              final idx = entry.key;
              final uid = entry.value;
              final isMe = currentUserId != null && uid == currentUserId;
              final apiName = currentStage.assignedPicNames?[uid]?.trim();
              final resolvedName = (apiName != null && apiName.isNotEmpty)
                  ? apiName
                  : (isMe
                        ? ((currentUserName?.trim().isNotEmpty ?? false)
                              ? currentUserName!.trim()
                              : 'Anda')
                        : 'Petugas PIC #${idx + 1}');
              final displayName = isMe ? '$resolvedName (Anda)' : resolvedName;

              return Padding(
                padding: EdgeInsets.only(
                  bottom: idx < picIds.length - 1 ? 8 : 0,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedUser,
                          size: 14,
                          strokeWidth: 1.9,
                          color: isMe
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        displayName,
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 12.5,
                          fontWeight: isMe ? FontWeight.w700 : FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildShipmentDetailsCard({
    required String cargoDisplay,
    required String? totalQtyDisplay,
    required String routeDisplay,
  }) {
    final activeStageText =
        'Tahap $_selectedSequence · ${AssignmentStageStepper.stageTitles[_selectedSequence - 1]}';
    final routeParts = routeDisplay.contains('→')
        ? routeDisplay
              .split('→')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList()
        : (routeDisplay.contains('->')
              ? routeDisplay
                    .split('->')
                    .map((s) => s.trim())
                    .where((s) => s.isNotEmpty)
                    .toList()
              : const <String>[]);
    final hasOriginDest = routeParts.length >= 2;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                alignment: Alignment.center,
                child: AppAssetIcon(
                  assetPath: _selectedSequence <= 2
                      ? AppAssets.bargeIconPath
                      : AppAssets.truckIconPath,
                  size: 30,
                  cacheWidth: 90,
                  fallbackIcon: _selectedSequence <= 2
                      ? AppIcons.vessel
                      : AppIcons.truck,
                  fallbackColor: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informasi Pengiriman',
                      style: AppTypography.titleSmall.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activeStageText,
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (totalQtyDisplay != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: AppRadius.borderPill,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    totalQtyDisplay,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(
              height: 1,
              thickness: 1,
              color: AppColors.borderSubtle,
            ),
          ),
          if (hasOriginDest)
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
                        routeParts.first,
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
                        routeParts.last,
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
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedRoute01,
                    size: 15,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rute',
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                      Text(
                        routeDisplay,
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
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(
              height: 1,
              thickness: 1,
              color: AppColors.borderSubtle,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedPackage,
                  size: 15,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Muatan',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      cargoDisplay,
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

  Future<void> _openMovementDetail(
    Movement mov,
    AssignmentActivity currentStage,
  ) async {
    final assignment = ref
        .read(assignmentDetailProvider(widget.assignmentId))
        .valueOrNull;
    final realOrigin = (assignment?.origin?.trim().isNotEmpty ?? false)
        ? assignment!.origin!.trim()
        : (_selectedSequence == 1 ? 'Mother Vessel' : 'Pelabuhan');
    final realDest = (assignment?.destination?.trim().isNotEmpty ?? false)
        ? assignment!.destination!.trim()
        : (assignment?.location.trim().isNotEmpty ?? false)
        ? assignment!.location.trim()
        : (_selectedSequence <= 2 ? 'Pelabuhan Transit' : 'Site Tujuan');
    final unitStr = assignment?.unit?.trim().isNotEmpty ?? false
        ? assignment!.unit!.trim()
        : 'MT';
    final qtyLabel = mov.allocatedQuantity != null && mov.allocatedQuantity! > 0
        ? '${mov.allocatedQuantity! % 1 == 0 ? mov.allocatedQuantity!.toInt() : mov.allocatedQuantity!} $unitStr'
        : (mov.movedQuantity != null && mov.movedQuantity! > 0
              ? '${mov.movedQuantity! % 1 == 0 ? mov.movedQuantity!.toInt() : mov.movedQuantity!} $unitStr'
              : '-');

    final authUser = ref.read(globalAuthProvider.select((s) => s.user));
    final stagePics = (currentStage.assignedPicUserIds ?? const <String>[])
        .map(
          (uid) => MockPicAssignment(
            userId: uid,
            name:
                currentStage.assignedPicNames?[uid] ??
                (uid == authUser?.id ? (authUser?.name ?? 'PIC') : 'PIC'),
            role: 'PIC',
            phone: '',
            responsibilityScope: 'ALL',
            isPrimary: true,
          ),
        )
        .toList();

    final activeCheckpointId = currentStage.checkpointId ?? currentStage.id;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MovementDetailScreen(
          movementId: mov.id,
          movementName: mov.movementName,
          movementType: _selectedSequence <= 2
              ? 'TONGKANG'
              : (mov.movementType.isNotEmpty ? mov.movementType : 'TRUCK'),
          sequence: _selectedSequence,
          sessionId: widget.assignmentId,
          checkpointId: activeCheckpointId,
          templateSnapshot: currentStage.template,
          assignedPics: stagePics,
          status: mov.status,
          allocatedQuantity: mov.allocatedQuantity,
          movedQuantity: mov.movedQuantity,
          unit: unitStr,
          parentMovementName: null,
          origin: realOrigin,
          destination: realDest,
          quantityText: qtyLabel,
        ),
      ),
    );
    if (mounted) {
      final chkId = currentStage.checkpointId ?? currentStage.id;
      final movKey = (
        sessionId: widget.assignmentId,
        sequence: _selectedSequence,
        checkpointId: chkId,
      );
      ref.invalidate(checkpointMovementsProvider(movKey));
      ref.invalidate(watchCheckpointMovementsProvider(movKey));
      ref.invalidate(
        checkpointPackingListProgressProvider((
          sessionId: widget.assignmentId,
          checkpointId: chkId,
        )),
      );
      if (mov.originCheckpointId != chkId) {
        ref.invalidate(
          checkpointPackingListProgressProvider((
            sessionId: widget.assignmentId,
            checkpointId: mov.originCheckpointId,
          )),
        );
      }
      ref.invalidate(assignmentDetailProvider(widget.assignmentId));
      ref.invalidate(assignmentListProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(recentActivitiesProvider);
    }
  }

  String _emptyArmadaSubtitle({
    required int sequence,
    required bool canAddMovement,
  }) {
    if (sequence == 1) {
      return canAddMovement
          ? 'Tambah armada dulu ya, biar bisa mulai isi laporan di tahap ini.'
          : 'PIC Tahap 1 belum menambahkan armada. Nanti daftarnya muncul di sini.';
    }
    if (sequence == 2) {
      return 'Armada dari Tahap 1 nanti langsung muncul otomatis di sini.';
    }
    if (sequence == 3) {
      return canAddMovement
          ? 'Tambah armada dulu ya, biar bisa mulai catat muatan di tahap ini.'
          : 'PIC Tahap 3 belum menambahkan armada. Nanti daftarnya muncul di sini.';
    }
    return 'Armada dari Tahap 3 nanti langsung muncul otomatis di sini.';
  }

  List<MockReportTask> _getGeneralTasksForStage(
    AssignmentActivity currentStage,
    int sequence,
  ) {
    if (currentStage.template != null &&
        currentStage.template!.actions.isNotEmpty) {
      final actions = currentStage.template!.actions
          .where((a) => a.scope.toUpperCase() == 'CHECKPOINT')
          .toList();
      if (actions.isNotEmpty) {
        return MockReportTask.fromTemplateActions(actions);
      }
    }

    final allMock = MockReportTask.createMockTasks(
      movementType: sequence <= 2 ? 'TONGKANG' : 'TRUCK',
      sequence: sequence,
    );
    return allMock.where((t) => t.scope.toUpperCase() == 'CHECKPOINT').toList();
  }

  Widget _buildMasterPackingListCard({
    required Assignment assignment,
    required AsyncValue<List<Movement>> movementsAsync,
    required AsyncValue<dynamic> packingProgressAsync,
  }) {
    final plProgress = packingProgressAsync.valueOrNull;
    if (plProgress != null) {
      return PackingListProgressCard(progress: plProgress);
    }

    // Fallback for sessions without structured packing list progress
    return movementsAsync.maybeWhen(
      data: (movList) {
        final hasMovementQty = movList.any(
          (m) => (m.allocatedQuantity ?? 0.0) > 0 || (m.movedQuantity ?? 0.0) > 0,
        );
        if (_selectedSequence <= 3 && (_selectedSequence == 3 || hasMovementQty)) {
          final totalAllocatedQty = movList.fold<double>(
            0.0,
            (acc, m) => acc + (m.allocatedQuantity ?? 0.0),
          );
          final totalTargetQty = totalAllocatedQty > 0
              ? totalAllocatedQty
              : (assignment.totalQuantity ?? 0.0);
          final totalReportedQty = movList.fold<double>(
            0.0,
            (acc, m) => acc + (m.movedQuantity ?? 0.0),
          );
          if (totalTargetQty > 0) {
            final truckItems = movList.map((m) {
              final actualMoved = m.movedQuantity ?? 0.0;
              return QuantityTruckProgressItem(
                truckName: m.movementName,
                tonnage: (m.status == 'completed' || actualMoved > 0)
                    ? actualMoved
                    : (m.allocatedQuantity ?? 0.0),
                isReported: m.status == 'completed',
              );
            }).toList();

            return QuantityProgressCard(
              totalQuantity: totalTargetQty,
              reportedQuantity: totalReportedQty,
              unit: assignment.unit ?? 'Unit',
              trucks: truckItems,
              isWaterborne: _selectedSequence <= 2,
            );
          }
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => PackingListBottomSheet.show(
                context,
                sessionId: assignment.id,
                assignmentNumber: assignment.assignmentNumber,
                cargoName: assignment.cargoName,
                totalQuantity: assignment.totalQuantity,
                unit: assignment.unit,
                stageSequence: _selectedSequence,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      alignment: Alignment.center,
                      child: const HugeIcon(
                        icon: HugeIcons.strokeRoundedClipboard,
                        size: 19,
                        color: AppColors.primary,
                        strokeWidth: 2.0,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Master Packing List',
                            style: AppTypography.titleSmall.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            packingProgressAsync.isLoading
                                ? 'Memuat progres packing list...'
                                : 'Ketuk untuk melihat daftar barang',
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }

  Widget _buildCategoryTabBar({
    required String activeTab,
    required bool hasUmumTab,
    required String armadaLabel,
    bool showArmadaAlert = false,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildCategoryTabPill(
            label: 'Overview',
            icon: HugeIcons.strokeRoundedDashboardSquare01,
            isSelected: activeTab == 'overview',
            onTap: () => setState(() => _selectedCategoryTab = 'overview'),
          ),
          Container(
            width: 1.5,
            height: 22,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (hasUmumTab) ...[
            _buildCategoryTabPill(
              label: 'Umum',
              isSelected: activeTab == 'umum',
              onTap: () => setState(() => _selectedCategoryTab = 'umum'),
            ),
            const SizedBox(width: 10),
          ],
          _buildCategoryTabPill(
            label: armadaLabel,
            isSelected: activeTab == 'armada',
            showAlertDot: showArmadaAlert,
            onTap: () => setState(() => _selectedCategoryTab = 'armada'),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabPill({
    required String label,
    List<List<dynamic>>? icon,
    required bool isSelected,
    bool showAlertDot = false,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected ? AppColors.primary : Colors.white,
      borderRadius: AppRadius.borderPill,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.borderPill,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: AppRadius.borderPill,
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                HugeIcon(
                  icon: icon,
                  size: 15,
                  strokeWidth: 2.0,
                  color: isSelected ? Colors.white : AppColors.primary,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
              if (showAlertDot) ...[
                const SizedBox(width: 7),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.secondary
                        : AppColors.statusWarning,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStageOverviewRequirementsCard({
    required AssignmentActivity currentStage,
    required bool isStagePic,
    required int generalTasksCount,
    required bool generalReportCompleted,
    required List<Movement> movements,
    required PackingListProgress? packingProgress,
    required List<dynamic> warnings,
  }) {
    final isStageCompleted = currentStage.status.toLowerCase() == 'completed';
    final armadaCompleted =
        isStageCompleted ||
        (movements.isNotEmpty &&
            movements.every((m) => m.status == 'completed'));
    final generalAndArmadaDone =
        isStageCompleted ||
        ((generalTasksCount == 0 || generalReportCompleted) && armadaCompleted);
    final List<PackingListProgressItem> activeItems = packingProgress != null
        ? packingProgress.items.where((i) => i.isActive).toList()
        : const <PackingListProgressItem>[];
    final hasPackingItems = activeItems.isNotEmpty;
    final packingListDone =
        isStageCompleted ||
        (hasPackingItems &&
            activeItems.every((i) {
              final isInvalidOver =
                  i.measureType.toUpperCase() == 'COUNT' && i.isOver100;
              return !isInvalidOver &&
                  (i.percentage >= 100.0 || i.isWithinTolerance);
            }));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Syarat & Status Tahap',
            style: AppTypography.titleSmall.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, thickness: 1, color: AppColors.borderSubtle),
          const SizedBox(height: 12),
          _buildRequirementRow(
            label: 'Laporan Umum & Armada',
            isDone: generalAndArmadaDone,
          ),
          if (hasPackingItems) ...[
            const SizedBox(height: 10),
            _buildRequirementRow(
              label: 'Packing List',
              isDone: packingListDone,
            ),
          ],
          if (!isStagePic) ...[
            const SizedBox(height: 10),
            Text(
              'Anda hanya memiliki akses lihat pada tahap ini.',
              style: AppTypography.bodySmall.copyWith(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (warnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.statusWarningSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${warnings.length} peringatan progres terdeteksi pada tahap ini.',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.statusWarning,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRequirementRow({required String label, required bool isDone}) {
    return Row(
      children: [
        HugeIcon(
          icon: isDone
              ? HugeIcons.strokeRoundedCheckmarkCircle02
              : HugeIcons.strokeRoundedClock01,
          size: 18,
          strokeWidth: 2.0,
          color: isDone ? AppColors.primary : AppColors.textMuted,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDone ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: isDone ? AppColors.primary : Colors.white,
            borderRadius: AppRadius.borderPill,
            border: isDone ? null : Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Text(
            isDone ? 'Selesai' : 'Belum',
            style: AppTypography.labelSmall.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: isDone ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompleteStageBottomBar(
    Assignment assignment,
    AssignmentActivity currentStage,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 10, AppSpacing.md, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: ActionSlider.standard(
          height: 52,
          backgroundColor: AppColors.primary,
          toggleColor: Colors.white,
          icon: const Icon(
            Icons.arrow_forward_rounded,
            color: AppColors.primary,
            size: 20,
          ),
          loadingIcon: const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: AppColors.primary,
            ),
          ),
          successIcon: const Icon(
            Icons.check_rounded,
            color: AppColors.primary,
          ),
          action: (controller) async {
            if (_isCompletingStage) return;
            controller.loading();
            await _completeStage(assignment, currentStage);
            if (!mounted) return;
            try {
              controller.reset();
            } catch (_) {
              // ActionSlider sudah ter-dispose karena tahap selesai & widget hilang
            }
          },
          child: Text(
            'Geser untuk Selesaikan Tahap',
            style: AppTypography.buttonText.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  List<List<dynamic>> _generalTaskIcon(String code, String title) {
    final key = '${code.toLowerCase()} ${title.toLowerCase()}';
    if (key.contains('ciqp') || key.contains('clearance')) {
      return HugeIcons.strokeRoundedShield01;
    }
    if (key.contains('persiapan') || key.contains('kapal')) {
      return HugeIcons.strokeRoundedCargoShip;
    }
    if (key.contains('perjalanan') ||
        key.contains('pbm') ||
        key.contains('rute')) {
      return HugeIcons.strokeRoundedRoute01;
    }
    if (key.contains('equipment') ||
        key.contains('discharge') ||
        key.contains('alat')) {
      return HugeIcons.strokeRoundedWrench01;
    }
    if (key.contains('kargo') ||
        key.contains('cargo') ||
        key.contains('muatan')) {
      return HugeIcons.strokeRoundedPackage;
    }
    return HugeIcons.strokeRoundedClipboard;
  }

  Widget _buildGeneralReportCard(
    Assignment assignment,
    AssignmentActivity currentStage,
    String checkpointId, {
    required bool isStagePic,
  }) {
    final generalTasks = _getGeneralTasksForStage(
      currentStage,
      _selectedSequence,
    );
    if (generalTasks.isEmpty) return const SizedBox.shrink();

    final generalReportAsync = ref.watch(
      checkpointGeneralReportProvider((
        sessionId: widget.assignmentId,
        checkpointId: checkpointId,
      )),
    );
    final generalReport = generalReportAsync.valueOrNull;
    final reportStatus = generalReport?.status ?? 'not_started';
    final isReportCompleted =
        reportStatus == 'completed' || currentStage.status == 'completed';
    final ciqpRaw =
        (generalReport?.fieldValues['status_ciqp'] ??
                generalReport?.fieldValues['ciqp_status'])
            ?.toString()
            .toUpperCase()
            .trim();
    final isCiqpCleared = isReportCompleted || ciqpRaw == 'CLEARED';
    final taskStatuses = generalTasks
        .map(
          (t) => _resolveGeneralTaskStatus(
            task: t,
            checkpointId: checkpointId,
            currentStage: currentStage,
            generalReport: generalReport,
            isReportCompleted: isReportCompleted,
            isCiqpCleared: isCiqpCleared,
          ),
        )
        .toList();
    final completedCount = taskStatuses.where((s) => s == 'completed').length;
    final allTasksCompleted =
        generalTasks.isNotEmpty && completedCount == generalTasks.length;
    final anyTaskDraft = taskStatuses.any((s) => s == 'draft');
    final stageHasCiqpGate =
        (currentStage.template?.actions.any(
          (a) =>
              a.gateRule == 'ciqp_cleared' ||
              a.fields.any((f) => f.gateRule == 'ciqp_cleared') ||
              a.photoSlots.any((p) => p.gateRule == 'ciqp_cleared'),
        ) ??
        false);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Laporan Umum Tahap',
                style: AppTypography.titleMedium.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: allTasksCompleted
                      ? AppColors.primary.withValues(alpha: 0.08)
                      : Colors.white,
                  borderRadius: AppRadius.borderPill,
                  border: allTasksCompleted
                      ? null
                      : Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  allTasksCompleted
                      ? 'Selesai'
                      : (completedCount > 0
                            ? '$completedCount/${generalTasks.length} Selesai'
                            : (anyTaskDraft
                                  ? 'Draft Tersimpan'
                                  : '${generalTasks.length} Laporan')),
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color:
                        (allTasksCompleted ||
                            completedCount > 0 ||
                            anyTaskDraft)
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (!isStagePic) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const HugeIcon(
                    icon: HugeIcons.strokeRoundedLockPassword,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mode lihat · Anda bukan PIC pada tahap ini',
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
          if (!isCiqpCleared && stageHasCiqpGate && isStagePic) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Lapor CIQP (CLEARED) terlebih dulu.',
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
          const SizedBox(height: 12),
          ...() {
            final orderedIndices = [
              for (int i = 0; i < generalTasks.length; i++)
                if (taskStatuses[i] != 'completed') i,
              for (int i = 0; i < generalTasks.length; i++)
                if (taskStatuses[i] == 'completed') i,
            ];
            return List.generate(orderedIndices.length, (pos) {
              final idx = orderedIndices[pos];
              final task = generalTasks[idx];
              final taskStatus = taskStatuses[idx];
              final isTaskCompleted = taskStatus == 'completed';
              final isTaskDraft = taskStatus == 'draft';
              final currentTask = task.copyWith(status: taskStatus);
              final isCiqpTask = task.code == 'ciqp';
              final isWaitingCiqp =
                  isStagePic &&
                  !isTaskCompleted &&
                  !isCiqpCleared &&
                  task.gateRule == 'ciqp_cleared';

              final actionLabel = (!isStagePic || isTaskCompleted)
                  ? 'Lihat'
                  : (isWaitingCiqp
                        ? 'Menunggu CIQP'
                        : (isTaskDraft ? 'Lanjutkan' : 'Lapor'));
              final actionBg = (!isStagePic || isTaskCompleted)
                  ? AppColors.primary.withValues(alpha: 0.08)
                  : (isWaitingCiqp
                        ? Colors.white
                        : (isTaskDraft ? Colors.white : AppColors.primary));
              final actionFg = (!isStagePic || isTaskCompleted)
                  ? AppColors.primary
                  : (isWaitingCiqp
                        ? AppColors.textSecondary
                        : (isTaskDraft ? AppColors.primary : Colors.white));

              return Padding(
                padding: EdgeInsets.only(
                  bottom: pos == orderedIndices.length - 1 ? 0 : 12,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isTaskCompleted
                          ? AppColors.primary.withValues(alpha: 0.30)
                          : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: () => _openGeneralReportTask(
                        currentTask,
                        checkpointId,
                        currentStage,
                        isStagePic: isStagePic,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: isTaskCompleted
                                    ? AppColors.primary
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: isTaskCompleted
                                    ? null
                                    : Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                              ),
                              alignment: Alignment.center,
                              child: HugeIcon(
                                icon: isTaskCompleted
                                    ? HugeIcons.strokeRoundedCheckmarkCircle02
                                    : _generalTaskIcon(task.code, task.title),
                                size: 21,
                                strokeWidth: 2.0,
                                color: isTaskCompleted
                                    ? Colors.white
                                    : AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    task.title,
                                    style: AppTypography.titleSmall.copyWith(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    isTaskCompleted
                                        ? 'Laporan selesai'
                                        : (!isStagePic
                                              ? 'Hanya dapat dilihat'
                                              : (isWaitingCiqp
                                                    ? 'Menunggu CIQP berstatus CLEARED'
                                                    : (isCiqpTask &&
                                                              !isCiqpCleared &&
                                                              stageHasCiqpGate
                                                          ? 'Isi lebih dulu sebelum laporan lain'
                                                          : (isTaskDraft
                                                                ? 'Draft siap dilanjutkan'
                                                                : 'Belum dilaporkan')))),
                                    style: AppTypography.bodySmall.copyWith(
                                      fontSize: 12,
                                      fontWeight: isTaskCompleted
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color:
                                          (isTaskCompleted ||
                                              (isCiqpTask &&
                                                  !isCiqpCleared &&
                                                  stageHasCiqpGate))
                                          ? AppColors.primary
                                          : AppColors.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: actionBg,
                                borderRadius: AppRadius.borderPill,
                                border:
                                    (isWaitingCiqp ||
                                        (isTaskDraft && !isTaskCompleted))
                                    ? Border.all(
                                        color: isWaitingCiqp
                                            ? const Color(0xFFE2E8F0)
                                            : AppColors.primary.withValues(
                                                alpha: 0.25,
                                              ),
                                      )
                                    : null,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isWaitingCiqp) ...[
                                    const Icon(
                                      AppIcons.lock,
                                      size: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    actionLabel,
                                    style: AppTypography.labelSmall.copyWith(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: actionFg,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            });
          }(),
        ],
      ),
    );
  }

  String _resolveGeneralTaskStatus({
    required MockReportTask task,
    required String checkpointId,
    required AssignmentActivity currentStage,
    required ActivityReport? generalReport,
    required bool isReportCompleted,
    required bool isCiqpCleared,
  }) {
    if (isReportCompleted) return 'completed';
    final localOverride =
        _generalTaskStatusOverrides['$checkpointId:${task.code}'];
    if (localOverride == 'draft') return 'draft';
    if (task.code != 'ciqp' && localOverride == 'completed') {
      return 'completed';
    }
    if (generalReport == null) return localOverride ?? 'not_started';

    bool isFieldFilled(String key) {
      final value = generalReport.fieldValues[key];
      if (value == null) return false;
      if (value is List) return value.isNotEmpty;
      return value.toString().trim().isNotEmpty;
    }

    bool isPhotoFilled(String key) {
      return generalReport.photos.any(
            (ph) =>
                ph.fieldKey == key &&
                ((ph.localFilePath?.isNotEmpty ?? false) ||
                    (ph.remoteUrl?.isNotEmpty ?? false)),
          ) ||
          isFieldFilled(key);
    }

    if (task.code == 'ciqp') {
      final ciqpVal =
          (generalReport.fieldValues['status_ciqp'] ??
                  generalReport.fieldValues['ciqp_status'])
              ?.toString()
              .toUpperCase()
              .trim();
      if (isCiqpCleared || ciqpVal == 'REJECTED') return 'completed';
      if (localOverride == 'draft') return 'draft';
      if ((ciqpVal != null && ciqpVal.isNotEmpty) ||
          isFieldFilled('catatan_ciqp') ||
          isPhotoFilled('foto_ciqp_approval')) {
        return 'draft';
      }
      return 'not_started';
    }

    if (task.code == 'perjalanan_pbm') {
      final hasStep1 =
          isFieldFilled('anchorage_arrival') ||
          isFieldFilled('pbm_ke_anchorage');
      final hasStep2 =
          isFieldFilled('pbm_arrival_mv') ||
          isFieldFilled('pbm_tiba_mother_vessel');
      final hasStep3 =
          isFieldFilled('pbm_onboard_mv') ||
          isFieldFilled('pbm_onboard_mother_vessel');
      if (hasStep1 && hasStep2 && hasStep3) return 'completed';
      if (hasStep1 || hasStep2 || hasStep3) return 'draft';
      return localOverride ?? 'not_started';
    }

    final template = currentStage.template;
    ReportActionSnapshot? matchingAction;
    if (template != null) {
      for (final action in template.actions) {
        if (action.key == task.code) {
          matchingAction = action;
          break;
        }
      }
    }

    final actionFields =
        ((matchingAction != null && matchingAction.fields.isNotEmpty)
                ? matchingAction.fields
                : (template?.fields
                          .where(
                            (f) =>
                                f.scope.toUpperCase() == 'CHECKPOINT' &&
                                f.actionKey == task.code,
                          )
                          .toList() ??
                      const <TemplateFieldSnapshot>[]))
            .where((f) => f.scope.toUpperCase() != 'MOVEMENT')
            .toList();

    final actionPhotos =
        ((matchingAction != null && matchingAction.photoSlots.isNotEmpty)
                ? matchingAction.photoSlots
                : (template?.photoSlots
                          .where(
                            (p) =>
                                p.scope.toUpperCase() == 'CHECKPOINT' &&
                                p.actionKey == task.code,
                          )
                          .toList() ??
                      const <PhotoSlotSnapshot>[]))
            .where((p) => p.scope.toUpperCase() != 'MOVEMENT')
            .toList();

    if (actionFields.isEmpty && actionPhotos.isEmpty) {
      return localOverride ?? 'not_started';
    }

    final anyFilled =
        actionFields.any((f) => isFieldFilled(f.fieldKey)) ||
        actionPhotos.any((p) => isPhotoFilled(p.fieldKey));
    if (!anyFilled) return localOverride ?? 'not_started';

    final rawActionStatuses = generalReport.fieldValues['__action_statuses'];
    if (rawActionStatuses is Map) {
      final serverActionStatus = rawActionStatuses[task.code]
          ?.toString()
          .toLowerCase()
          .trim();
      if (serverActionStatus == 'completed') return 'completed';
      if (serverActionStatus == 'draft') return 'draft';
    }

    return isReportCompleted ? 'completed' : 'draft';
  }

  Future<void> _openGeneralReportTask(
    MockReportTask task,
    String checkpointId,
    AssignmentActivity currentStage, {
    required bool isStagePic,
  }) async {
    final result = await Navigator.of(context).push<MockReportTask>(
      MaterialPageRoute(
        builder: (context) => ReportTaskFormScreen(
          task: task,
          movementName: 'Laporan Umum ${currentStage.title}',
          movementId: 'general',
          sessionId: widget.assignmentId,
          checkpointId: checkpointId,
          sequence: _selectedSequence,
          stepTitle: currentStage.title,
          isReadOnly:
              !isStagePic ||
              currentStage.status == 'completed' ||
              task.status == 'completed',
          templateSnapshot: currentStage.template,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _generalTaskStatusOverrides['$checkpointId:${task.code}'] =
            result.status;
      });
    }
    if (mounted) {
      ref.invalidate(
        checkpointGeneralReportProvider((
          sessionId: widget.assignmentId,
          checkpointId: checkpointId,
        )),
      );
      ref.invalidate(assignmentDetailProvider(widget.assignmentId));
      ref.invalidate(assignmentListProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(recentActivitiesProvider);
      setState(() {});
    }
  }
}
