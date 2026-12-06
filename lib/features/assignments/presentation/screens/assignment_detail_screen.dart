import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/error_constants.dart';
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
import '../../../reports/presentation/models/mock_report_task.dart';
import '../../../reports/presentation/providers/report_providers.dart';
import '../../../reports/presentation/screens/report_task_form_screen.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/entities/assignment_activity.dart';
import '../../domain/entities/movement.dart';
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
import '../widgets/shipment_progress_card.dart';
import 'movement_detail_screen.dart';

/// Clean operational Assignment Detail Screen featuring 4-stage operational checkpoint stepper,
/// armada-based movement management (Tongkang/Truck), and direct per-armada reporting.
class AssignmentDetailScreen extends ConsumerStatefulWidget {
  const AssignmentDetailScreen({super.key, required this.assignmentId});

  final String assignmentId;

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
  bool _hasInitializedSequence = false;
  bool _isCompletingStage = false;
  bool _hasPrecachedArmadaIcons = false;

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
          onSubmit: (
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
      GtdTopToast.show(
        context,
        title: 'Armada berhasil ditambahkan',
        description: '$createdName telah masuk ke daftar tahap ini.',
      );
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

  Future<void> _completeStage(
    Assignment assignment,
    AssignmentActivity currentStage,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
          title: Text(
            'Selesaikan Tahap ${currentStage.title}?',
            style: AppTypography.titleLarge,
          ),
          content: Text(
            'Semua laporan armada pada tahap ini telah selesai. Tahap ini akan ditandai selesai dan alur logistik akan berlanjut ke tahap berikutnya.',
            style: AppTypography.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Selesaikan & Lanjut'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusSuccess,
            behavior: SnackBarBehavior.floating,
            content: Text(
              'Tahap ${currentStage.title} berhasil diselesaikan!',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        );

        if (_selectedSequence < 4) {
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
        centerTitle: true,
        leading: IconButton(
          icon: const GtdIcon(
            AppIcons.arrowBack,
            size: 22,
            color: AppColors.textPrimary,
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
            icon: const GtdIcon(
              AppIcons.refresh,
              size: 20,
              color: AppColors.textPrimary,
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

            final authUser = ref.watch(globalAuthProvider.select((s) => s.user));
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

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                ref.invalidate(assignmentDetailProvider(widget.assignmentId));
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
                    .read(assignmentDetailProvider(widget.assignmentId).future)
                    .then((_) {}, onError: (_) {});
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 12,
                ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Reference-Style Tracking ID Header Row
                  _buildTrackingHeader(assignment),

                  const SizedBox(height: 22),

                  // 2. 4-Stage Operational Checkpoint Stepper (Direct on White Background)
                  AssignmentStageStepper(
                    stages: assignment.activities,
                    selectedSequence: _selectedSequence,
                    onStageSelected: (seq) {
                      setState(() {
                        _selectedSequence = seq;
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  // 2b. Overall Shipment & Active Stage Percentage Progress Card
                  ShipmentProgressCard(
                    assignment: assignment,
                    selectedSequence: _selectedSequence,
                    currentStage: currentStage,
                    movements: movementsAsync.valueOrNull,
                  ),

                  const SizedBox(height: 16),

                  // 3. Full-Width Dark Pill Action Button (Packing List)
                  _buildPackingListButton(assignment),

                  const SizedBox(height: 18),

                  // 4. Reference-Style "Delivery Details" Grouped Key-Value Card
                  _buildShipmentDetailsCard(
                    cargoDisplay: cargoDisplay,
                    totalQtyDisplay: totalQtyDisplay,
                    routeDisplay: routeDisplay,
                  ),

                  const SizedBox(height: 16),

                  // 5. General Report Card (scope: CHECKPOINT)
                  _buildGeneralReportCard(
                    assignment,
                    currentStage,
                    checkpointId,
                  ),

                  // 6. Authoritative Packing List Progress Card (Step 1-4)
                  // Falls back to legacy QuantityProgressCard only when packing-list-progress API returns null (mock fixtures)
                  packingProgressAsync.maybeWhen(
                    data: (plProgress) {
                      if (plProgress != null) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: PackingListProgressCard(progress: plProgress),
                        );
                      }
                      if (_selectedSequence > 3) {
                        return const SizedBox.shrink();
                      }
                      return movementsAsync.maybeWhen(
                        data: (movList) {
                          final hasMovementQty = movList.any(
                            (m) =>
                                (m.allocatedQuantity ?? 0.0) > 0 ||
                                (m.movedQuantity ?? 0.0) > 0,
                          );
                          if (_selectedSequence != 3 && !hasMovementQty) {
                            return const SizedBox.shrink();
                          }

                          final totalAllocatedQty = movList.fold<double>(
                            0.0,
                            (acc, m) => acc + (m.allocatedQuantity ?? 0.0),
                          );
                          final totalTargetQty = totalAllocatedQty > 0
                              ? totalAllocatedQty
                              : (assignment.totalQuantity ?? 0.0);

                          final double totalReportedQty = movList.fold<double>(
                            0.0,
                            (acc, m) => acc + (m.movedQuantity ?? 0.0),
                          );

                          final truckItems = movList.map((m) {
                            final actualMoved = m.movedQuantity ?? 0.0;
                            return QuantityTruckProgressItem(
                              truckName: m.movementName,
                              tonnage:
                                  (m.status == 'completed' || actualMoved > 0)
                                  ? actualMoved
                                  : (m.allocatedQuantity ?? 0.0),
                              isReported: m.status == 'completed',
                            );
                          }).toList();

                          if (totalTargetQty <= 0) {
                            return const SizedBox.shrink();
                          }

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: QuantityProgressCard(
                              totalQuantity: totalTargetQty,
                              reportedQuantity: totalReportedQty,
                              unit: assignment.unit ?? 'Ton',
                              trucks: truckItems,
                              isWaterborne: _selectedSequence <= 2,
                            ),
                          );
                        },
                        orElse: () => const SizedBox.shrink(),
                      );
                    },
                    orElse: () => const SizedBox.shrink(),
                  ),

                  // 7. Movements Section Header & "+ Tambah Armada" Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedSequence <= 2
                            ? 'Daftar Armada Tongkang'
                            : 'Daftar Armada Truk',
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (canAddMovement)
                        Material(
                          color: AppColors.primarySoft,
                          borderRadius: AppRadius.borderPill,
                          child: InkWell(
                            onTap: () => _openAddMovementDialog(
                              assignment,
                              currentStage,
                            ),
                            borderRadius: AppRadius.borderPill,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: Text(
                                _selectedSequence == 1
                                    ? '+ Tambah Tongkang'
                                    : '+ Tambah Truk',
                                style: AppTypography.labelSmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // 8. Movements List / Soft Pill Cards
                  movementsAsync.when(
                    data: (movements) {
                      if (movements.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Image.asset(
                            AppAssets.notAvailableIconPath,
                            width: double.infinity,
                            fit: BoxFit.contain,
                            cacheWidth: 720,
                            gaplessPlayback: true,
                            filterQuality: FilterQuality.medium,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        );
                      }

                      final allReportsCompleted =
                          movements.isNotEmpty &&
                          movements.every((m) => m.status == 'completed');

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!isStagePic) ...[
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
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
                                      style: AppTypography.bodySmall.copyWith(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          ...movements.map((mov) {
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: 10,
                              ),
                              child: MovementCard(
                                movement: mov,
                                sequence: _selectedSequence,
                                template: currentStage.template,
                                parentMovementName: mov.parentMovementId != null
                                    ? 'Tongkang Parent'
                                    : null,
                                isDisabled: !isStagePic,
                                unit: assignment.unit,
                                onDeletePressed:
                                    (isStagePic &&
                                        (_selectedSequence == 1 ||
                                            _selectedSequence == 3) &&
                                        currentStage.status != 'completed' &&
                                        mov.status != 'completed')
                                    ? () => _confirmDeleteMovement(
                                        assignment,
                                        currentStage,
                                        mov,
                                      )
                                    : null,
                                onCardTapped: () =>
                                    _openMovementDetail(mov, currentStage),
                                onReportPressed: () =>
                                    _openMovementDetail(mov, currentStage),
                              ),
                            );
                          }),

                          // 9. Complete Stage Action Button
                          if (isStagePic &&
                              currentStage.status == 'in_progress' &&
                              allReportsCompleted) ...[
                            const SizedBox(height: AppSpacing.md),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.statusSuccessDark,
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(48),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: AppSpacing.lg,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 0,
                              ),
                              onPressed: _isCompletingStage
                                  ? null
                                  : () => _completeStage(
                                      assignment,
                                      currentStage,
                                    ),
                              child: _isCompletingStage
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const GtdIcon(
                                          AppIcons.checkCircle,
                                          size: AppIconSize.action,
                                          color: Colors.white,
                                          filled: true,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Selesaikan Tahap ${currentStage.title} & Lanjut',
                                          style: AppTypography.buttonText
                                              .copyWith(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        ],
                      );
                    },
                    loading: () => const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Center(
                        child: GtdLoading(message: 'Memuat armada...'),
                      ),
                    ),
                    error: (err, _) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: GtdErrorState(
                        title: ErrorConstants.resolveError(err).title,
                        message: ErrorConstants.resolveError(err).message,
                        onRetry: () {
                          final movKey = (
                            sessionId: assignment.id,
                            sequence: _selectedSequence,
                            checkpointId: checkpointId,
                          );
                          ref.invalidate(checkpointMovementsProvider(movKey));
                          ref.invalidate(watchCheckpointMovementsProvider(movKey));
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
              ),
            );
          },
          loading: () => const Center(
            child: GtdLoading(message: 'Memuat detail assignment...'),
          ),
          error: (err, stack) => Padding(
            padding: AppSpacing.paddingLg,
            child: GtdErrorState(
              title: ErrorConstants.resolveError(err).title,
              message: ErrorConstants.resolveError(err).message,
              onRetry: () =>
                  ref.invalidate(assignmentDetailProvider(widget.assignmentId)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrackingHeader(Assignment assignment) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            color: Color(0xFFF3F4F6),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const GtdIcon(
            AppIcons.cargo,
            size: 22,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Shipment ID:',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                assignment.assignmentNumber,
                style: AppTypography.titleLarge.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.2,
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
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 7,
          ),
        ),
      ],
    );
  }

  Widget _buildShipmentDetailsCard({
    required String cargoDisplay,
    required String? totalQtyDisplay,
    required String routeDisplay,
  }) {
    final activeStageText =
        'Tahap $_selectedSequence: ${AssignmentStageStepper.stageTitles[_selectedSequence - 1]} (${AssignmentStageStepper.stageSubtitles[_selectedSequence - 1]})';

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                const GtdIcon(
                  AppIcons.truck,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Informasi Pengiriman',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _buildDetailKeyValueRow(
                  label: 'MUATAN',
                  value: cargoDisplay,
                ),
                if (totalQtyDisplay != null) ...[
                  const SizedBox(height: 10),
                  _buildDetailKeyValueRow(
                    label: 'Kuantitas',
                    value: totalQtyDisplay,
                  ),
                ],
                const SizedBox(height: 10),
                _buildDetailKeyValueRow(
                  label: 'RUTE',
                  value: routeDisplay,
                ),
                const SizedBox(height: 10),
                _buildDetailKeyValueRow(
                  label: 'TAHAP OPERASIONAL',
                  value: activeStageText,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailKeyValueRow({
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTypography.bodyMedium.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Future<void> _openMovementDetail(
    Movement mov,
    AssignmentActivity currentStage,
  ) async {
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
          checkpointId: mov.originCheckpointId,
          templateSnapshot: currentStage.template,
          parentMovementName: mov.parentMovementId != null
              ? 'Tongkang Parent'
              : null,
          origin: _selectedSequence == 1
              ? 'Mother Vessel A'
              : 'Tongkang Maju Jaya',
          destination: _selectedSequence <= 2
              ? 'Pelabuhan Tanjung Priok'
              : 'Site Smelter Cilegon',
          quantityText: _selectedSequence <= 2 ? '1,250 Ton' : '25 Ton',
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
      ref.invalidate(assignmentDetailProvider(widget.assignmentId));
      ref.invalidate(assignmentListProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(recentActivitiesProvider);
    }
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

  Widget _buildPackingListButton(Assignment assignment) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: () {
          PackingListBottomSheet.show(
            context,
            sessionId: assignment.id,
            assignmentNumber: assignment.assignmentNumber,
            cargoName: assignment.cargoName,
            totalQuantity: assignment.totalQuantity,
            unit: assignment.unit,
            stageSequence: _selectedSequence,
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const GtdIcon(
              AppIcons.packingList,
              size: 18,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Text(
              'Packing List',
              style: AppTypography.buttonText.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneralReportCard(
    Assignment assignment,
    AssignmentActivity currentStage,
    String checkpointId,
  ) {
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
    final isCompleted = reportStatus == 'completed';
    final isDraft =
        reportStatus == 'draft' || reportStatus == 'in_progress';

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F6F8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  const GtdIcon(
                    AppIcons.report,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Laporan Umum Tahap',
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: List.generate(generalTasks.length, (idx) {
                  final task = generalTasks[idx];
                  final taskStatus = isCompleted
                      ? 'completed'
                      : (isDraft ? 'draft' : 'not_started');
                  final currentTask = task.copyWith(status: taskStatus);

                  return Column(
                    children: [
                      if (idx > 0)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.borderSubtle,
                        ),
                      InkWell(
                        onTap: () => _openGeneralReportTask(
                          currentTask,
                          checkpointId,
                          currentStage,
                        ),
                        borderRadius: BorderRadius.vertical(
                          top: idx == 0
                              ? const Radius.circular(16)
                              : Radius.zero,
                          bottom: idx == generalTasks.length - 1
                              ? const Radius.circular(16)
                              : Radius.zero,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  task.title,
                                  style: AppTypography.titleSmall.copyWith(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isCompleted
                                      ? AppColors.surfaceSubtle
                                      : AppColors.primarySoft,
                                  borderRadius: AppRadius.borderPill,
                                ),
                                child: Text(
                                  isCompleted
                                      ? 'Lihat'
                                      : (isDraft ? 'Edit' : 'Lapor'),
                                  style: AppTypography.labelSmall.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isCompleted
                                        ? AppColors.textSecondary
                                        : AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openGeneralReportTask(
    MockReportTask task,
    String checkpointId,
    AssignmentActivity currentStage,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ReportTaskFormScreen(
          task: task,
          movementName: 'Laporan Umum ${currentStage.title}',
          movementId: 'general',
          sessionId: widget.assignmentId,
          checkpointId: checkpointId,
          sequence: _selectedSequence,
          stepTitle: currentStage.title,
          isReadOnly: currentStage.status == 'completed',
        ),
      ),
    );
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
