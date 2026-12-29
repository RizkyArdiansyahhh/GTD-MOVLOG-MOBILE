import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/error_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../../shared/widgets/gtd_text_field.dart';
import '../../../assignments/presentation/providers/assignment_providers.dart';
import '../../../assignments/presentation/providers/packing_list_progress_providers.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
import '../../domain/entities/discharge_progress_log_entity.dart';
import '../providers/report_providers.dart';

/// Interactive UI widget displaying cumulative discharge progress and allowing
/// field workers to record repeated unloading tonnages (for Step 1 Kapal & Step 2 Tongkang).
class DischargeProgressLoggerWidget extends ConsumerStatefulWidget {
  const DischargeProgressLoggerWidget({
    super.key,
    required this.sessionId,
    required this.checkpointId,
    required this.movementId,
    required this.allocatedQuantity,
    this.unit = 'TON',
    this.enabled = true,
    this.bargeOrSourceName,
    this.initialReportedQuantity = 0.0,
  });

  final String sessionId;
  final String checkpointId;
  final String movementId;
  final double allocatedQuantity;
  final String unit;
  final bool enabled;
  final String? bargeOrSourceName;
  final double initialReportedQuantity;

  @override
  ConsumerState<DischargeProgressLoggerWidget> createState() =>
      _DischargeProgressLoggerWidgetState();
}

class _DischargeProgressLoggerWidgetState
    extends ConsumerState<DischargeProgressLoggerWidget> {
  bool _isSaving = false;

  ({String sessionId, String checkpointId, String movementId}) get _logsKey =>
      (
        sessionId: widget.sessionId,
        checkpointId: widget.checkpointId,
        movementId: widget.movementId,
      );

  void _openAddProgressDialog() {
    final qtyController = TextEditingController();
    final notesController = TextEditingController();
    String? selectedEquipment = 'Excavator 1';
    String? modalError;
    bool modalSaving = false;
    final equipmentOptions = [
      'Excavator 1',
      'Excavator 2',
      'Crane 1',
      'Crane 2',
      'Forklift',
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                top: AppSpacing.lg,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.xl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Catat Progress Bongkar',
                        style: AppTypography.headlineMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          AppIcons.close,
                          size: AppIconSize.action,
                        ),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Masukkan jumlah tonase bongkar yang baru diselesaikan.',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // 1. Pilihan Alat Berat
                  Text(
                    'PILIH ALAT BERAT / EQUIPMENT',
                    style: AppTypography.overline,
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: equipmentOptions.map((eq) {
                        final isSelected = selectedEquipment == eq;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              eq,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.primary,
                            backgroundColor: AppColors.surfaceSubtle,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.borderPill,
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                            ),
                            onSelected: (selected) {
                              setModalState(() {
                                selectedEquipment = selected ? eq : null;
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // 2. Input Kuantitas
                  GtdTextField(
                    label: 'JUMLAH TONASE (${widget.unit})',
                    isRequired: true,
                    hint: 'Contoh: 250.00',
                    controller: qtyController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    prefixIcon: const Icon(
                      AppIcons.weight,
                      size: AppIconSize.form,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // 3. Catatan Opsional
                  GtdTextField(
                    label: 'CATATAN PEMBONGKARAN (OPSIONAL)',
                    hint: 'Contoh: Palka 1 selesai dibongkar ke tongkang',
                    controller: notesController,
                    maxLines: 2,
                    prefixIcon: const Icon(
                      AppIcons.notes,
                      size: AppIconSize.form,
                    ),
                  ),

                  if (modalError != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm2),
                      decoration: BoxDecoration(
                        color: AppColors.statusError.withValues(alpha: 0.08),
                        borderRadius: AppRadius.borderXs,
                        border: Border.all(
                          color: AppColors.statusError.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            AppIcons.error,
                            color: AppColors.statusError,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              modalError!,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.statusError,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: AppSpacing.lg),

                  GtdButton(
                    label: 'Simpan Catatan Bongkar',
                    isLoading: modalSaving,
                    icon: const Icon(
                      AppIcons.success,
                      color: Colors.white,
                      size: AppIconSize.action,
                    ),
                    onPressed: modalSaving
                        ? null
                        : () async {
                            final messenger = ScaffoldMessenger.of(this.context);
                            final rawText = qtyController.text.trim().replaceAll(
                              ',',
                              '.',
                            );
                            final parsedQty = double.tryParse(rawText);
                            if (parsedQty == null || parsedQty <= 0) {
                              setModalState(() {
                                modalError =
                                    'Masukkan kuantitas tonase valid (> 0).';
                              });
                              return;
                            }

                            final userNote = notesController.text.trim();
                            String? finalNote;
                            if (selectedEquipment != null &&
                                selectedEquipment!.isNotEmpty) {
                              finalNote = userNote.isNotEmpty
                                  ? '[$selectedEquipment] $userNote'
                                  : '[$selectedEquipment]';
                            } else {
                              finalNote = userNote.isNotEmpty ? userNote : null;
                            }

                            setModalState(() {
                              modalSaving = true;
                              modalError = null;
                            });
                            if (mounted) {
                              setState(() => _isSaving = true);
                            }

                            try {
                              final repo = ref.read(reportRepositoryProvider);
                              await repo.recordDischargeProgress(
                                sessionId: widget.sessionId,
                                checkpointId: widget.checkpointId,
                                movementId: widget.movementId,
                                quantity: parsedQty,
                                eventAt: DateTime.now(),
                                notes: finalNote,
                              );

                              ref.invalidate(
                                onlineDischargeProgressLogsProvider(_logsKey),
                              );
                              ref.invalidate(
                                checkpointPackingListProgressProvider((
                                  sessionId: widget.sessionId,
                                  checkpointId: widget.checkpointId,
                                )),
                              );
                              ref.invalidate(
                                assignmentDetailProvider(widget.sessionId),
                              );
                              ref.invalidate(assignmentListProvider);
                              ref.invalidate(dashboardSummaryProvider);

                              if (ctx.mounted) {
                                Navigator.of(ctx).pop();
                              }

                              if (mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Catatan bongkar $parsedQty ${widget.unit} berhasil disimpan ke server!',
                                    ),
                                    backgroundColor: AppColors.statusSuccess,
                                  ),
                                );
                              }
                            } catch (e) {
                              final msg = ErrorConstants.resolveError(e).message;
                              setModalState(() {
                                modalSaving = false;
                                modalError = 'Gagal menyimpan: $msg';
                              });
                            } finally {
                              if (mounted) {
                                setState(() => _isSaving = false);
                              }
                            }
                          },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(
      onlineDischargeProgressLogsProvider(_logsKey),
    );

    return logsAsync.when(
      data: (logs) => _buildContent(logs),
      loading: () => _buildContent(const [], isLoading: true),
      error: (err, _) => _buildContent(
        const [],
        errorMessage: ErrorConstants.resolveError(err).message,
      ),
    );
  }

  Widget _buildContent(
    List<DischargeProgressLogEntity> logs, {
    bool isLoading = false,
    String? errorMessage,
  }) {
    final logsTotal = logs.fold<double>(
      0.0,
      (sum, item) => sum + item.quantity,
    );
    final totalReported = logs.isNotEmpty
        ? logsTotal
        : widget.initialReportedQuantity;
    final allocated = widget.allocatedQuantity > 0
        ? widget.allocatedQuantity
        : (totalReported > 0 ? totalReported : 1000.0);
    final remaining = (allocated - totalReported).clamp(0.0, allocated);
    final pct = (totalReported / allocated * 100).clamp(0.0, 100.0);
    final isAllocationComplete =
        widget.allocatedQuantity > 0 && remaining <= 0.0001;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.borderCard,
        border: Border.all(color: AppColors.border, width: 1.0),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PROGRESS PEMBONGKARAN (REPEATED LOGS)',
                    style: AppTypography.overline,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${totalReported.toStringAsFixed(1)} / ${allocated.toStringAsFixed(1)} ${widget.unit}',
                    style: AppTypography.headlineMedium.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: pct >= 100
                      ? AppColors.statusSuccessSoft
                      : AppColors.primarySoft,
                  borderRadius: AppRadius.borderPill,
                ),
                child: Text(
                  '${pct.toStringAsFixed(1)}%',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: pct >= 100
                        ? AppColors.statusSuccessDark
                        : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct / 100,
              minHeight: 6,
              backgroundColor: AppColors.borderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(
                pct >= 100 ? AppColors.statusSuccess : AppColors.primary,
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Rekap Status Kargo
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: AppRadius.borderSm,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.statusSuccess,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Dipindahkan: ${totalReported.toStringAsFixed(1)} ${widget.unit}',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Tersisa: ${remaining.toStringAsFixed(1)} ${widget.unit}',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          if (isLoading)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sm),
              child: LinearProgressIndicator(minHeight: 2),
            ),

          if (errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.statusError.withValues(alpha: 0.08),
                borderRadius: AppRadius.borderXs,
                border: Border.all(
                  color: AppColors.statusError.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    AppIcons.error,
                    size: 16,
                    color: AppColors.statusError,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      errorMessage,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.statusError,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(
                      onlineDischargeProgressLogsProvider(_logsKey),
                    ),
                    child: const Text('Muat Ulang'),
                  ),
                ],
              ),
            ),
          ],

          // Add Progress Button (only when editing is enabled; disabled once allocation is 100% reached)
          if (widget.enabled) ...[
            const SizedBox(height: AppSpacing.md),
            InkWell(
              onTap: (_isSaving || isAllocationComplete)
                  ? null
                  : _openAddProgressDialog,
              borderRadius: AppRadius.borderXs,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  color: isAllocationComplete
                      ? const Color(0xFFF8FAFC)
                      : AppColors.primarySoft,
                  borderRadius: AppRadius.borderXs,
                  border: Border.all(
                    color: isAllocationComplete
                        ? const Color(0xFFE2E8F0)
                        : AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isAllocationComplete
                          ? AppIcons.checkCircle
                          : AppIcons.addCircle,
                      size: AppIconSize.status,
                      color: isAllocationComplete
                          ? AppColors.textSecondary
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isAllocationComplete
                          ? 'Alokasi Armada Terpenuhi (100%)'
                          : 'Catat Progress Bongkar Baru',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isAllocationComplete
                            ? AppColors.textSecondary
                            : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Past Logs List / Timeline Feed
          if (logs.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            const Divider(color: AppColors.borderSubtle, height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'RIWAYAT CATATAN BONGKAR (${logs.length})',
                  style: AppTypography.overline,
                ),
                Text(
                  'Timeline Aktual',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...logs.map((log) {
              final parsed = _parseNotesAndEquipment(log.notes);
              final timeStr = _formatTime(log.eventAt);

              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppRadius.borderSm,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const GtdIconBadge(
                      icon: AppIcons.weight,
                      color: AppColors.primary,
                      backgroundColor: AppColors.primarySoft,
                      size: 28,
                      iconSize: 14,
                      borderRadius: 8,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '+${log.quantity.toStringAsFixed(1)} ${widget.unit}',
                                    style: AppTypography.titleSmall.copyWith(
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  if (timeStr.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      '• $timeStr',
                                      style: AppTypography.bodySmall.copyWith(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                'Tercatat',
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.statusSuccessDark,
                                ),
                              ),
                            ],
                          ),
                          if (parsed.$1 != null) ...[
                            const SizedBox(height: 3),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                parsed.$1!,
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                          if (log.notes != null && log.notes!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              log.notes!,
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 11,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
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

  static (String? equipment, String cleanNote) _parseNotesAndEquipment(
    String? rawNotes,
  ) {
    if (rawNotes == null || rawNotes.trim().isEmpty) return (null, '');
    final match = RegExp(r'^\[(.*?)\]\s*(.*)$').firstMatch(rawNotes.trim());
    if (match != null) {
      return (match.group(1), match.group(2) ?? '');
    }
    return (null, rawNotes.trim());
  }

  static String _formatTime(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h.$m';
    } catch (_) {
      return '';
    }
  }
}
