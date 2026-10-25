import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../master_data/domain/entities/master_entities.dart';
import '../../../master_data/presentation/providers/master_data_providers.dart';
import '../../domain/entities/movement.dart';

/// Modal dialog for adding a new physical movement (Tongkang on Step 1, Truck on Step 3)
/// backed by authoritative master data from local offline cache.
class AddMovementDialog extends ConsumerStatefulWidget {
  const AddMovementDialog({
    super.key,
    required this.sequence,
    required this.defaultName,
    this.availableParents = const [],
    required this.onSubmit,
  });

  final int sequence;
  final String defaultName;
  final List<Movement> availableParents;
  final Future<void> Function(
    String movementName,
    String? parentMovementId, {
    dynamic bargeId,
    dynamic truckId,
  }) onSubmit;

  @override
  ConsumerState<AddMovementDialog> createState() => _AddMovementDialogState();
}

class _AddMovementDialogState extends ConsumerState<AddMovementDialog> {
  String? _selectedParentId;
  String? _selectedBargeId;
  String? _selectedTruckId;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.sequence == 3 && widget.availableParents.isNotEmpty) {
      _selectedParentId = widget.availableParents.first.id;
    }
  }

  Future<void> _handleSubmit({
    required String selectedName,
    dynamic bargeId,
    dynamic truckId,
  }) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await widget.onSubmit(
        selectedName,
        _selectedParentId,
        bargeId: bargeId,
        truckId: truckId,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$selectedName berhasil ditambahkan'),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Gagal menambahkan armada: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isStep1 = widget.sequence <= 2;
    final dialogTitle = isStep1
        ? 'Tambah Tongkang Baru'
        : 'Tambah Armada Truk Baru';
    final armadaTypeLabel = isStep1 ? 'Tongkang' : 'Truk';

    final bargesAsync = isStep1 ? ref.watch(masterBargesProvider) : null;
    final trucksAsync = !isStep1 ? ref.watch(masterTrucksProvider) : null;

    final List<MasterBarge> barges = bargesAsync?.value ?? [];
    final List<MasterTruck> trucks = trucksAsync?.value ?? [];
    final bool isMasterLoading = (isStep1 ? bargesAsync?.isLoading : trucksAsync?.isLoading) ?? false;
    final bool isMasterEmpty = isStep1 ? (barges.isEmpty && !isMasterLoading) : (trucks.isEmpty && !isMasterLoading);

    // Auto-select first item if not yet selected
    if (isStep1 && barges.isNotEmpty && _selectedBargeId == null) {
      _selectedBargeId = barges.first.id;
    } else if (!isStep1 && trucks.isNotEmpty && _selectedTruckId == null) {
      _selectedTruckId = trucks.first.id;
    }

    final MasterBarge? selectedBarge = isStep1 && _selectedBargeId != null
        ? barges.firstWhere((b) => b.id == _selectedBargeId, orElse: () => barges.first)
        : (barges.isNotEmpty ? barges.first : null);

    final MasterTruck? selectedTruck = !isStep1 && _selectedTruckId != null
        ? trucks.firstWhere((t) => t.id == _selectedTruckId, orElse: () => trucks.first)
        : (trucks.isNotEmpty ? trucks.first : null);

    final String selectedDisplayName = isStep1
        ? (selectedBarge?.name ?? widget.defaultName)
        : (selectedTruck?.licensePlate ?? widget.defaultName);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
      child: Container(
        padding: AppSpacing.paddingLg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs + 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: AppRadius.borderSm,
                  ),
                  child: Icon(
                    isStep1
                        ? Icons.directions_boat_outlined
                        : Icons.local_shipping_outlined,
                    size: 22,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dialogTitle,
                        style: AppTypography.headlineMedium.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Step ${widget.sequence} Operasional (Master Data)',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_isLoading)
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(false),
                    tooltip: 'Tutup',
                  ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.md),

            // Error Message Banner if any
            if (_errorMessage != null) ...[
              Container(
                padding: AppSpacing.paddingSm,
                decoration: BoxDecoration(
                  color: AppColors.statusError.withValues(alpha: 0.1),
                  borderRadius: AppRadius.borderSm,
                  border: Border.all(
                    color: AppColors.statusError.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  _errorMessage!,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.statusError,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],

            // Empty master cache error state
            if (isMasterEmpty) ...[
              Container(
                padding: AppSpacing.paddingSm,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: AppRadius.borderSm,
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Data master $armadaTypeLabel belum tersedia di cache offline. Silakan lakukan sinkronisasi data master sebelum menambahkan armada.',
                        style: const TextStyle(
                          color: Color(0xFFB91C1C),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // Master Data Selection Section
            Text(
              'PILIH MASTER $armadaTypeLabel *',
              style: AppTypography.labelSmall.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondary,
                fontSize: 12,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),

            if (isMasterLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              )
            else if (isStep1 && barges.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF94A3B8), width: 1.2),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedBargeId ?? barges.first.id,
                    isExpanded: true,
                    icon: const Icon(Icons.arrow_drop_down_rounded, size: 28, color: AppColors.primary),
                    items: barges.map((barge) {
                      return DropdownMenuItem<String>(
                        value: barge.id,
                        child: Text(
                          barge.name,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: _isLoading
                        ? null
                        : (val) {
                            setState(() {
                              _selectedBargeId = val;
                            });
                          },
                  ),
                ),
              ),
            ] else if (!isStep1 && trucks.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF94A3B8), width: 1.2),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedTruckId ?? trucks.first.id,
                    isExpanded: true,
                    icon: const Icon(Icons.arrow_drop_down_rounded, size: 28, color: AppColors.primary),
                    items: trucks.map((truck) {
                      final vendorInfo = truck.vendorName != null
                          ? ' - ${truck.vendorName}'
                          : '';
                      return DropdownMenuItem<String>(
                        value: truck.id,
                        child: Text(
                          '${truck.licensePlate}$vendorInfo',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: _isLoading
                        ? null
                        : (val) {
                            setState(() {
                              _selectedTruckId = val;
                            });
                          },
                  ),
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.md),

            // Step 3 Parent Dropdown: Tongkang Asal (if available)
            if (!isStep1 && widget.availableParents.isNotEmpty) ...[
              Text(
                'MUATAN DARI TONGKANG ASAL',
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF94A3B8), width: 1.2),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedParentId,
                    isExpanded: true,
                    icon: const Icon(Icons.arrow_drop_down_rounded, size: 28, color: AppColors.primary),
                    items: widget.availableParents.map((parent) {
                      return DropdownMenuItem<String>(
                        value: parent.id,
                        child: Text(
                          parent.movementName,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: _isLoading
                        ? null
                        : (val) {
                            setState(() {
                              _selectedParentId = val;
                            });
                          },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            const SizedBox(height: AppSpacing.sm),

            // Submit Button with Loading & Empty Cache State
            GtdButton(
              label: isStep1 ? 'TAMBAH TONGKANG' : 'TAMBAH TRUK',
              isLoading: _isLoading,
              onPressed: (_isLoading || isMasterEmpty)
                  ? null
                  : () => _handleSubmit(
                        selectedName: selectedDisplayName,
                        bargeId: isStep1 ? (_selectedBargeId ?? barges.firstOrNull?.id) : null,
                        truckId: !isStep1 ? (_selectedTruckId ?? trucks.firstOrNull?.id) : null,
                      ),
            ),
          ],
        ),
      ),
    );
  }
}
