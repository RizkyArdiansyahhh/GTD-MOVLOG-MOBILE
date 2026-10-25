import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../../shared/widgets/gtd_text_field.dart';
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
  });

  final String sessionId;
  final String checkpointId;
  final String movementId;
  final double allocatedQuantity;
  final String unit;
  final bool enabled;

  @override
  ConsumerState<DischargeProgressLoggerWidget> createState() =>
      _DischargeProgressLoggerWidgetState();
}

class _DischargeProgressLoggerWidgetState
    extends ConsumerState<DischargeProgressLoggerWidget> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(reportRepositoryProvider).refreshDischargeProgress(
          sessionId: widget.sessionId,
          checkpointId: widget.checkpointId,
          movementId: widget.movementId,
        );
      }
    });
  }

  void _openAddProgressDialog() {
    final qtyController = TextEditingController();
    final notesController = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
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
                      color: const Color(0xFF06283A),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Masukkan jumlah tonase bongkar yang baru diselesaikan.',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              GtdTextField(
                label: 'JUMLAH TONASE (${widget.unit}) *',
                hint: 'Contoh: 250.00',
                controller: qtyController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                prefixIcon: const Icon(Icons.scale_rounded, size: 20),
              ),
              const SizedBox(height: AppSpacing.md),
              GtdTextField(
                label: 'CATATAN PEMBONGKARAN (OPSIONAL)',
                hint: 'Contoh: Palka 1 selesai dibongkar ke tongkang',
                controller: notesController,
                maxLines: 2,
                prefixIcon: const Icon(Icons.notes_rounded, size: 20),
              ),
              const SizedBox(height: AppSpacing.lg),
              GtdButton(
                label: 'Simpan Catatan Bongkar',
                icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 18),
                onPressed: () async {
                  final rawText = qtyController.text.trim().replaceAll(',', '.');
                  final parsedQty = double.tryParse(rawText);
                  if (parsedQty == null || parsedQty <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Masukkan kuantitas tonase valid (> 0).'),
                        backgroundColor: AppColors.statusError,
                      ),
                    );
                    return;
                  }

                  Navigator.of(ctx).pop();

                  final repo = ref.read(reportRepositoryProvider);
                  await repo.recordDischargeProgress(
                    sessionId: widget.sessionId,
                    checkpointId: widget.checkpointId,
                    movementId: widget.movementId,
                    quantity: parsedQty,
                    eventAt: DateTime.now(),
                    notes: notesController.text.trim().isNotEmpty
                        ? notesController.text.trim()
                        : null,
                  );

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Catatan bongkar $parsedQty ${widget.unit} berhasil disimpan!',
                        ),
                        backgroundColor: AppColors.statusSuccess,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(
      dischargeProgressLogsStreamProvider(widget.movementId),
    );

    return logsAsync.when(
      data: (logs) => _buildContent(logs),
      loading: () => _buildContent([]),
      error: (_, __) => _buildContent([]),
    );
  }

  Widget _buildContent(List<DischargeProgressLogEntity> logs) {
    final totalReported = logs.fold<double>(
      0.0,
      (sum, item) => sum + item.quantity,
    );
    final allocated = widget.allocatedQuantity > 0
        ? widget.allocatedQuantity
        : (totalReported > 0 ? totalReported : 1000.0);
    final pct = (totalReported / allocated * 100).clamp(0.0, 100.0);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF06283A).withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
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
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.5,
                      fontSize: 10.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${totalReported.toStringAsFixed(1)} / ${allocated.toStringAsFixed(1)} ${widget.unit}',
                    style: AppTypography.headlineMedium.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF06283A),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: pct >= 100
                      ? AppColors.statusSuccess.withValues(alpha: 0.12)
                      : AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: AppRadius.borderPill,
                ),
                child: Text(
                  '${pct.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: pct >= 100 ? AppColors.statusSuccess : AppColors.primary,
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
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(
                pct >= 100 ? AppColors.statusSuccess : AppColors.primary,
              ),
            ),
          ),

          // Add Progress Button (only when editing is enabled)
          if (widget.enabled) ...[
            const SizedBox(height: AppSpacing.md),
            InkWell(
              onTap: _openAddProgressDialog,
              borderRadius: AppRadius.borderMd,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  borderRadius: AppRadius.borderMd,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_circle_outline_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Catat Progress Bongkar Baru',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Past Logs List
          if (logs.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            const Divider(color: Color(0xFFE2E8F0), height: 16),
            Text(
              'RIWAYAT CATATAN BONGKAR (${logs.length})',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            ...logs.map((log) {
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: AppRadius.borderSm,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.scale_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '+${log.quantity.toStringAsFixed(1)} ${widget.unit}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF06283A),
                                ),
                              ),
                              Text(
                                log.isPendingSync ? 'Pending Sync' : 'Synced',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: log.isPendingSync
                                      ? AppColors.secondaryVariant
                                      : AppColors.statusSuccess,
                                ),
                              ),
                            ],
                          ),
                          if (log.notes != null && log.notes!.isNotEmpty) ...[
                            const SizedBox(height: 1),
                            Text(
                              log.notes!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                              maxLines: 1,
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
}
