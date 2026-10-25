import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../shared/widgets/gtd_card.dart';
import '../../../../shared/widgets/gtd_error_state.dart';
import '../../../../shared/widgets/gtd_loading.dart';
import '../../../../shared/widgets/gtd_status_badge.dart';
import '../../../reports/presentation/models/mock_report_task.dart';
import '../../../reports/presentation/providers/report_providers.dart';
import '../../../reports/presentation/screens/report_task_form_screen.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/entities/assignment_activity.dart';
import '../../domain/entities/movement.dart';
import '../providers/assignment_providers.dart';
import '../providers/movement_providers.dart';
import '../widgets/add_movement_dialog.dart';
import '../widgets/assignment_stage_stepper.dart';
import '../widgets/movement_card.dart';
import '../widgets/quantity_progress_card.dart';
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

  /// Returns a clean separate total-unit label (e.g. 'Total: 2 Unit') if valid quantity exists.
  static String? formatTotalUnit(double? totalQuantity, String? unit) {
    if (totalQuantity == null || totalQuantity <= 0) return null;
    final qtyStr = totalQuantity.toStringAsFixed(
      totalQuantity.truncateToDouble() == totalQuantity ? 0 : 1,
    );
    final unitStr = (unit != null && unit.trim().isNotEmpty)
        ? ' ${unit.trim()}'
        : '';
    return 'Total: $qtyStr$unitStr';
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

  void _initSelectedSequence(Assignment assignment) {
    if (_hasInitializedSequence) return;
    _hasInitializedSequence = true;

    // Default to the currently active stage if present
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

    // Query current movements for this stage to determine sequence count accurately
    final currentMovements = await movRepo.getMovementsForCheckpoint(
      sessionId: assignment.id,
      sequence: _selectedSequence,
      checkpointId: checkpointId,
    );
    final count = currentMovements.length > existingCount
        ? currentMovements.length
        : existingCount;

    // For Step 3 (Trucking), resolve Step 1 Tongkang movements as available parents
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

    await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AddMovementDialog(
          sequence: _selectedSequence,
          defaultName: defaultNewName,
          availableParents: availableParents,
          onSubmit: (movementName, parentMovementId, {bargeId, truckId}) async {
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
                );

            // Immediately synchronize new armada to Laravel backend server
            await ref.read(syncEngineProvider).syncNow();
          },
        );
      },
    );
  }

  Future<void> _completeStage(
    Assignment assignment,
    AssignmentActivity currentStage,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
          title: Text(
            'Selesaikan Tahap ${currentStage.title}?',
            style: AppTypography.headlineMedium.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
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

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusSuccess,
            content: Text(
              'Tahap ${currentStage.title} berhasil diselesaikan!',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        );

        // Advance to next stage in UI stepper
        if (_selectedSequence < 4) {
          setState(() => _selectedSequence += 1);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusError,
            content: Text('Gagal menyelesaikan tahap: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCompletingStage = false);
      }
    }
  }

  String _getStageDescription(int seq) {
    switch (seq) {
      case 1:
        return 'Bongkar muatan dari Mother Vessel ke armada Tongkang / LCT.';
      case 2:
        return 'Kedatangan dan sandar dermaga Pelindo untuk pembongkaran.';
      case 3:
        return 'Pemuatan ke armada truk darat menuju site penyerahan.';
      case 4:
        return 'Serah terima akhir cargo di site dan tanda tangan berita acara POD.';
      default:
        return 'Pelaporan operasional checkpoint logistik.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignmentAsync = ref.watch(
      assignmentDetailProvider(widget.assignmentId),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Detail Shipment',
          style: AppTypography.headlineMedium.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Refresh Detail',
            onPressed: () =>
                ref.invalidate(assignmentDetailProvider(widget.assignmentId)),
          ),
        ],
      ),
      body: SafeArea(
        child: assignmentAsync.when(
          data: (assignment) {
            _initSelectedSequence(assignment);

            // Find current stage activity for selectedSequence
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

            final checkpointId = currentStage.checkpointId ?? currentStage.id;
            final canAddMovement =
                (_selectedSequence == 1 || _selectedSequence == 3) &&
                currentStage.status != 'completed';

            final cargoDisplay = AssignmentDetailScreen.formatCargo(assignment);
            final totalQtyDisplay =
                AssignmentDetailScreen.formatTotalUnitSubtitle(assignment);
            final routeDisplay = AssignmentDetailScreen.formatRoute(assignment);

            // Watch reactive movements for this checkpoint stage
            final movementsAsync = ref.watch(
              watchCheckpointMovementsProvider((
                sessionId: assignment.id,
                sequence: _selectedSequence,
                checkpointId: checkpointId,
              )),
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Structured Session Information Header Card
                  GtdCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Section 1: Header (ID & Status Badge)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                assignment.assignmentNumber,
                                style: AppTypography.headlineMedium.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            GtdStatusBadge(
                              status: assignment.status,
                              backgroundColor: AppColors.primary,
                              textColor: Colors.white,
                              fontSize: 11.5,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3.5,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.border,
                        ),
                        const SizedBox(height: 10),

                        // Section 2: MUATAN (Cargo)
                        Text(
                          'MUATAN',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          cargoDisplay,
                          style: AppTypography.bodyLarge.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (totalQtyDisplay != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            totalQtyDisplay,
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],

                        const SizedBox(height: 10),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.border,
                        ),
                        const SizedBox(height: 10),

                        // Section 3: RUTE (Route)
                        Text(
                          'RUTE',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                routeDisplay,
                                style: AppTypography.bodyMedium.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 2. 4-Stage Operational Checkpoint Stepper
                  Text(
                    'TAHAP OPERASIONAL',
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.6,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AssignmentStageStepper(
                    stages: assignment.activities,
                    selectedSequence: _selectedSequence,
                    onStageSelected: (seq) {
                      setState(() {
                        _selectedSequence = seq;
                      });
                    },
                  ),

                  const SizedBox(height: 12),

                  // 3. Compact Stage Header & Description (restrained, no redundant duplicate icon or card borders)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tahap $_selectedSequence: ${AssignmentStageStepper.stageTitles[_selectedSequence - 1]} (${AssignmentStageStepper.stageSubtitles[_selectedSequence - 1]})',
                          style: AppTypography.headlineMedium.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _getStageDescription(_selectedSequence),
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 3.5 General Report Card (scope: CHECKPOINT)
                  _buildGeneralReportCard(assignment, currentStage, checkpointId),

                  const SizedBox(height: 12),

                  // 3.6 Quantity-based Progress Card for Step 3 (Trucking)
                  if (_selectedSequence == 3) ...[
                    movementsAsync.maybeWhen(
                      data: (movList) {
                        final totalAllocatedQty = movList.fold<double>(
                          0.0,
                          (acc, m) => acc + (m.allocatedQuantity ?? 0.0),
                        );
                        final totalTargetQty = totalAllocatedQty > 0
                            ? totalAllocatedQty
                            : (assignment.totalQuantity ?? 0.0);

                        // Real calculation: reported quantity = SUM(actual moved_quantity)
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

                        if (totalTargetQty <= 0) return const SizedBox.shrink();

                        return Column(
                          children: [
                            QuantityProgressCard(
                              totalQuantity: totalTargetQty,
                              reportedQuantity: totalReportedQty,
                              unit: assignment.unit ?? 'Ton',
                              trucks: truckItems,
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                        );
                      },
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ],

                  // 4. Movements Section Header & "+ Tambah Armada" Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedSequence <= 2
                            ? 'Daftar Armada Tongkang'
                            : 'Daftar Armada Truk',
                        style: AppTypography.headlineMedium.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      if (canAddMovement)
                        InkWell(
                          onTap: () =>
                              _openAddMovementDialog(assignment, currentStage),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.secondary,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.add_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _selectedSequence == 1
                                      ? '+ Tambah Tongkang'
                                      : '+ Tambah Truk',
                                  style: AppTypography.labelSmall.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.sm + 2),

                  // 5. Movements List / Clean Cards
                  movementsAsync.when(
                    data: (movements) {
                      if (movements.isEmpty) {
                        return GtdCard(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Center(
                            child: Column(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.08,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _selectedSequence <= 2
                                        ? Icons.directions_boat_outlined
                                        : Icons.local_shipping_outlined,
                                    size: 24,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Belum Ada Armada Terdaftar',
                                  style: AppTypography.headlineMedium.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  canAddMovement
                                      ? 'Klik tombol "+ Tambah Armada" di atas untuk mendaftarkan armada.'
                                      : 'Armada fisik akan diwarisi dari tahap sebelumnya.',
                                  style: AppTypography.bodyMedium.copyWith(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final allReportsCompleted =
                          movements.isNotEmpty &&
                          movements.every((m) => m.status == 'completed');

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...movements.map((mov) {
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm + 2,
                              ),
                              child: MovementCard(
                                movement: mov,
                                sequence: _selectedSequence,
                                template: currentStage.template,
                                parentMovementName: mov.parentMovementId != null
                                    ? 'Tongkang Parent'
                                    : null,
                                onCardTapped: () => _openMovementDetail(mov),
                                onReportPressed: () => _openMovementDetail(mov),
                              ),
                            );
                          }),

                          // 6. Complete Stage Action Button
                          if (currentStage.status == 'in_progress' &&
                              allReportsCompleted) ...[
                            const SizedBox(height: AppSpacing.md + 2),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.statusSuccess,
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(52),
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                  horizontal: AppSpacing.lg,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 1,
                              ),
                              onPressed: _isCompletingStage
                                  ? null
                                  : () => _completeStage(
                                      assignment,
                                      currentStage,
                                    ),
                              child: _isCompletingStage
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.check_circle_outline_rounded,
                                          size: 20,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Selesaikan Tahap ${currentStage.title} & Lanjut',
                                          style: AppTypography.buttonText
                                              .copyWith(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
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
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Text(
                        'Gagal memuat armada: $err',
                        style: const TextStyle(
                          color: AppColors.statusError,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            );
          },
          loading: () => const Center(
            child: GtdLoading(message: 'Memuat detail assignment...'),
          ),
          error: (err, stack) => Padding(
            padding: AppSpacing.paddingLg,
            child: GtdErrorState(
              title: 'Gagal Memuat Detail',
              message: err.toString(),
              onRetry: () =>
                  ref.invalidate(assignmentDetailProvider(widget.assignmentId)),
            ),
          ),
        ),
      ),
    );
  }

  void _openMovementDetail(Movement mov) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MovementDetailScreen(
          movementId: mov.id,
          movementName: mov.movementName,
          movementType: mov.movementType,
          sequence: _selectedSequence,
          sessionId: widget.assignmentId,
          checkpointId: mov.originCheckpointId,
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
    final checkpointMock =
        allMock.where((t) => t.scope.toUpperCase() == 'CHECKPOINT').toList();
    return checkpointMock;
  }

  Widget _buildGeneralReportCard(
    Assignment assignment,
    AssignmentActivity currentStage,
    String checkpointId,
  ) {
    final generalTasks =
        _getGeneralTasksForStage(currentStage, _selectedSequence);
    if (generalTasks.isEmpty) return const SizedBox.shrink();

    final generalReportAsync =
        ref.watch(generalReportStreamProvider(checkpointId));
    final generalReport = generalReportAsync.valueOrNull;
    final reportStatus = generalReport?.status ?? 'not_started';
    final isCompleted = reportStatus == 'completed';
    final isDraft = reportStatus == 'draft' ||
        (generalReport != null &&
            (generalReport.isPendingSync ||
                reportStatus == 'in_progress'));

    return GtdCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.assignment_turned_in_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Laporan Umum Tahap',
                          style: AppTypography.headlineMedium.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Kesiapan & kepatuhan administratif tahap (Scope: Checkpoint)',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? AppColors.statusSuccess.withValues(alpha: 0.12)
                          : isDraft
                              ? AppColors.secondaryVariant
                                  .withValues(alpha: 0.15)
                              : AppColors.border.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isCompleted
                          ? 'Selesai'
                          : isDraft
                              ? 'Tersimpan'
                              : 'Belum Dilaporkan',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isCompleted
                            ? AppColors.statusSuccess
                            : isDraft
                                ? AppColors.secondaryVariant
                                : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, thickness: 1, color: AppColors.border),
              const SizedBox(height: 8),
              ...generalTasks.asMap().entries.map((entry) {
                final task = entry.value;
                final taskStatus = isCompleted
                    ? 'completed'
                    : (isDraft ? 'draft' : 'not_started');
                final currentTask = task.copyWith(status: taskStatus);

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Icon(
                          task.icon,
                          size: 15,
                          color: isCompleted
                              ? AppColors.statusSuccess
                              : AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.title,
                              style: AppTypography.bodyMedium.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              task.description,
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => _openGeneralReportTask(
                          currentTask,
                          checkpointId,
                          currentStage,
                        ),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isCompleted
                                ? AppColors.statusSuccess.withValues(alpha: 0.1)
                                : isDraft
                                    ? AppColors.primary.withValues(alpha: 0.1)
                                    : AppColors.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isCompleted
                                ? 'Lihat'
                                : isDraft
                                    ? 'Edit'
                                    : 'Lapor',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isCompleted
                                  ? AppColors.statusSuccess
                                  : isDraft
                                      ? AppColors.primary
                                      : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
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
      setState(() {});
    }
  }
}
