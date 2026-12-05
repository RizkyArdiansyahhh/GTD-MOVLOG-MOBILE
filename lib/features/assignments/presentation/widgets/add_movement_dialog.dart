import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/error_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../master_data/domain/entities/master_entities.dart';
import '../../../master_data/presentation/providers/master_data_providers.dart';
import '../../domain/entities/movement.dart';
import '../../domain/entities/packing_list_progress.dart';

/// Bottom sheet form for adding a new physical movement (Tongkang on Step 1,
/// Truck on Step 3) backed by live master data from the API with manual
/// fallback ("Lainnya (Input Manual)"), duplicate detection, and clear
/// loading/error/success states.
class AddMovementDialog extends ConsumerStatefulWidget {
  const AddMovementDialog({
    super.key,
    required this.sequence,
    required this.defaultName,
    this.availableParents = const [],
    this.existingMovementNames = const {},
    this.remainingQuotaText,
    this.allocationSummary,
    required this.onSubmit,
  });

  final int sequence;
  final String defaultName;
  final List<Movement> availableParents;
  final Set<String> existingMovementNames;
  final String? remainingQuotaText;
  final AllocationSummary? allocationSummary;
  final Future<void> Function(
    String movementName,
    String? parentMovementId, {
    dynamic bargeId,
    dynamic truckId,
    double? capacityTon,
    String? callSign,
    String? brandModel,
    String? vendorName,
    double? allocatedQuantity,
    String? allocatedUnit,
    String? clientEventId,
  }) onSubmit;

  @override
  ConsumerState<AddMovementDialog> createState() => _AddMovementDialogState();
}

class _AddMovementDialogState extends ConsumerState<AddMovementDialog> {
  static const String _otherOptionValue = '__other__';

  String? _selectedParentId;
  String? _selectedBargeId;
  String? _selectedTruckId;
  final TextEditingController _manualNameController = TextEditingController();
  final TextEditingController _capacityController = TextEditingController();
  final TextEditingController _callSignController = TextEditingController();
  final TextEditingController _brandModelController = TextEditingController();
  final TextEditingController _vendorNameController = TextEditingController();
  final TextEditingController _allocationController = TextEditingController();
  late final String _clientEventId;
  bool _confirmedOverAllocation = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _clientEventId = IdGenerator.generateUuid();
    if (widget.sequence == 3 && widget.availableParents.isNotEmpty) {
      _selectedParentId = widget.availableParents.first.id;
    }

    // If a previous provider call errored (e.g. before login), invalidate on open
    // so live master data is fetched cleanly.
    Future.microtask(() {
      if (!mounted) return;
      final isStep1 = widget.sequence <= 2;
      final asyncVal = isStep1
          ? ref.read(masterBargesProvider)
          : ref.read(masterTrucksProvider);
      if (asyncVal.hasError) {
        ref.invalidate(isStep1 ? masterBargesProvider : masterTrucksProvider);
      }
    });
  }

  @override
  void dispose() {
    _manualNameController.dispose();
    _capacityController.dispose();
    _callSignController.dispose();
    _brandModelController.dispose();
    _vendorNameController.dispose();
    _allocationController.dispose();
    super.dispose();
  }

  bool _isDuplicateName(String candidate) {
    final normalized = candidate.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return widget.existingMovementNames.contains(normalized);
  }

  Future<void> _handleSubmit({
    required String selectedName,
    String? parentMovementId,
    dynamic bargeId,
    dynamic truckId,
    double? capacityTon,
    String? callSign,
    String? brandModel,
    String? vendorName,
    double? allocatedQuantity,
    String? allocatedUnit,
  }) async {
    final trimmed = selectedName.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _errorMessage = widget.sequence <= 2
            ? 'Nama tongkang wajib diisi.'
            : 'Plat nomor truk wajib diisi.';
      });
      return;
    }

    if (_isDuplicateName(trimmed)) {
      setState(() {
        _errorMessage = widget.sequence <= 2
            ? 'Tongkang "$trimmed" sudah terdaftar di tahap ini.'
            : 'Plat nomor "$trimmed" sudah terdaftar di tahap ini.';
      });
      return;
    }

    final allocSummary = widget.allocationSummary;
    if (widget.sequence <= 2 &&
        allocatedQuantity != null &&
        allocSummary != null &&
        allocSummary.totalPackingList > 0 &&
        allocatedQuantity > allocSummary.remainingUnallocated + 0.0005 &&
        !_confirmedOverAllocation) {
      setState(() {
        _confirmedOverAllocation = true;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await widget.onSubmit(
        trimmed,
        parentMovementId,
        bargeId: bargeId,
        truckId: truckId,
        capacityTon: capacityTon,
        callSign: callSign,
        brandModel: brandModel,
        vendorName: vendorName,
        allocatedQuantity: allocatedQuantity,
        allocatedUnit: allocatedUnit,
        clientEventId: _clientEventId,
      );
      if (!mounted) return;
      Navigator.of(context).pop(trimmed);
    } catch (e) {
      if (!mounted) return;
      final descriptor = ErrorConstants.resolveError(e);
      setState(() {
        _isLoading = false;
        _errorMessage = descriptor.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isStep1 = widget.sequence <= 2;
    final sheetTitle = isStep1
        ? 'Tambah Tongkang Baru'
        : 'Tambah Armada Truk Baru';
    final armadaTypeLabel = isStep1 ? 'Tongkang' : 'Truk';

    final bargesAsync = isStep1 ? ref.watch(masterBargesProvider) : null;
    final trucksAsync = !isStep1 ? ref.watch(masterTrucksProvider) : null;

    final List<MasterBarge> barges = bargesAsync?.valueOrNull ?? [];
    final List<MasterTruck> trucks = trucksAsync?.valueOrNull ?? [];
    final bool isMasterLoading =
        (isStep1 ? bargesAsync?.isLoading : trucksAsync?.isLoading) ?? false;
    final Object? masterError = isStep1
        ? bargesAsync?.error
        : trucksAsync?.error;

    final bool isManualMode = isStep1
        ? (_selectedBargeId == _otherOptionValue || barges.isEmpty)
        : (_selectedTruckId == _otherOptionValue || trucks.isEmpty);

    final MasterBarge? selectedBarge =
        isStep1 && barges.isNotEmpty && !isManualMode
        ? (barges.where((b) => b.id == _selectedBargeId).firstOrNull ??
              barges.first)
        : null;

    final MasterTruck? selectedTruck =
        !isStep1 && trucks.isNotEmpty && !isManualMode
        ? (trucks.where((t) => t.id == _selectedTruckId).firstOrNull ??
              trucks.first)
        : null;

    final Movement? selectedParent =
        !isStep1 && widget.availableParents.isNotEmpty
        ? (widget.availableParents
                  .where((p) => p.id == _selectedParentId)
                  .firstOrNull ??
              widget.availableParents.first)
        : null;

    final String selectedDisplayName = isManualMode
        ? _manualNameController.text.trim()
        : (isStep1
              ? (selectedBarge?.name ?? '')
              : (selectedTruck?.licensePlate ?? ''));

    final bool isDuplicateSelected = _isDuplicateName(selectedDisplayName);
    final bool isBusy = _isLoading || isMasterLoading;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              12,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag Handle
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // Header with Armada Icon
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: AppAssetIcon(
                        assetPath: isStep1
                            ? AppAssets.bargeIconPath
                            : AppAssets.truckIconPath,
                        size: 32,
                        cacheWidth: 96,
                        fallbackIcon: isStep1
                            ? AppIcons.vessel
                            : AppIcons.truck,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sheetTitle,
                            style: AppTypography.headlineMedium.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Pilih dari daftar master atau input manual',
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_isLoading)
                      IconButton(
                        icon: const Icon(
                          AppIcons.close,
                          size: AppIconSize.action,
                        ),
                        color: AppColors.textSecondary,
                        onPressed: () => Navigator.of(context).pop(null),
                        tooltip: 'Tutup',
                      ),
                  ],
                ),

                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1, color: AppColors.borderSubtle),
                const SizedBox(height: AppSpacing.md),

                // Allocation Summary Card (Decision 7a: Total, Allocated, Remaining)
                if (widget.allocationSummary != null &&
                    widget.allocationSummary!.totalPackingList > 0) ...[
                  _buildAllocationSummaryBox(widget.allocationSummary!),
                  const SizedBox(height: AppSpacing.md),
                ] else if (widget.remainingQuotaText != null &&
                    widget.remainingQuotaText!.isNotEmpty) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: AppRadius.borderSm,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          AppIcons.cargo,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Sisa kuota sesi belum dialokasikan: ${widget.remainingQuotaText}',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Error State Banner (API Error / Validation / Duplicate Plate)
                if (_errorMessage != null || isDuplicateSelected) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: AppRadius.borderSm,
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          AppIcons.warning,
                          color: Color(0xFFDC2626),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage ??
                                (isStep1
                                    ? 'Tongkang "$selectedDisplayName" sudah terdaftar di tahap ini.'
                                    : 'Plat nomor "$selectedDisplayName" sudah terdaftar di tahap ini.'),
                            style: AppTypography.bodyMedium.copyWith(
                              color: const Color(0xFFB91C1C),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Master Load Error Hint (without blocking manual input)
                if (masterError != null && !isMasterLoading) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: AppRadius.borderSm,
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          AppIcons.warning,
                          color: Color(0xFFD97706),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Master $armadaTypeLabel gagal dimuat. Anda tetap dapat menginput manual di bawah.',
                            style: AppTypography.bodySmall.copyWith(
                              color: const Color(0xFF92400E),
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Master Data Selection Label
                Text(
                  'PILIH $armadaTypeLabel *'.toUpperCase(),
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                    fontSize: 11,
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
                  _buildDropdownContainer(
                    child: DropdownButton<String>(
                      value: isManualMode
                          ? _otherOptionValue
                          : selectedBarge?.id,
                      isExpanded: true,
                      icon: const Icon(
                        AppIcons.arrowDropDown,
                        size: 24,
                        color: AppColors.primary,
                      ),
                      items: [
                        ...barges.map((barge) {
                          final cap =
                              barge.capacityTon != null &&
                                  barge.capacityTon! > 0
                              ? ' (${barge.capacityTon!.toInt()} Ton)'
                              : '';
                          return DropdownMenuItem<String>(
                            value: barge.id,
                            child: Row(
                              children: [
                                const AppAssetIcon(
                                  assetPath: AppAssets.bargeIconPath,
                                  size: 22,
                                  cacheWidth: 64,
                                  fallbackIcon: AppIcons.vessel,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    barge.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (cap.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    cap.trim(),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }),
                        const DropdownMenuItem<String>(
                          value: _otherOptionValue,
                          child: Row(
                            children: [
                              Icon(
                                Icons.edit_note_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Lainnya (Input Manual)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      onChanged: isBusy
                          ? null
                          : (val) {
                              setState(() {
                                _selectedBargeId = val;
                                _errorMessage = null;
                              });
                            },
                    ),
                  ),
                ] else if (!isStep1 && trucks.isNotEmpty) ...[
                  _buildDropdownContainer(
                    child: DropdownButton<String>(
                      value: isManualMode
                          ? _otherOptionValue
                          : selectedTruck?.id,
                      isExpanded: true,
                      icon: const Icon(
                        AppIcons.arrowDropDown,
                        size: 24,
                        color: AppColors.primary,
                      ),
                      items: [
                        ...trucks.map((truck) {
                          final vendorInfo =
                              truck.vendorName != null &&
                                  truck.vendorName!.isNotEmpty
                              ? ' - ${truck.vendorName}'
                              : '';
                          return DropdownMenuItem<String>(
                            value: truck.id,
                            child: Row(
                              children: [
                                const AppAssetIcon(
                                  assetPath: AppAssets.truckIconPath,
                                  size: 22,
                                  cacheWidth: 64,
                                  fallbackIcon: AppIcons.truck,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${truck.licensePlate}$vendorInfo',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const DropdownMenuItem<String>(
                          value: _otherOptionValue,
                          child: Row(
                            children: [
                              Icon(
                                Icons.edit_note_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Lainnya (Input Manual)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      onChanged: isBusy
                          ? null
                          : (val) {
                              setState(() {
                                _selectedTruckId = val;
                                _errorMessage = null;
                              });
                            },
                    ),
                  ),
                ],

                // Manual Input Fields
                if (!isMasterLoading && isManualMode) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _buildManualField(
                    controller: _manualNameController,
                    enabled: !isBusy,
                    icon: isStep1 ? AppIcons.vessel : AppIcons.truck,
                    hintText: isStep1
                        ? 'Nama tongkang * (mis. TB. Nusantara)'
                        : 'Plat nomor truk * (mis. B 9988 XYZ)',
                    capitalization: isStep1
                        ? TextCapitalization.words
                        : TextCapitalization.characters,
                    onChanged: (_) => setState(() => _errorMessage = null),
                  ),
                  if (isStep1) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _buildManualField(
                      controller: _callSignController,
                      enabled: !isBusy,
                      icon: Icons.badge_outlined,
                      hintText: 'Call sign kapal (opsional)',
                      capitalization: TextCapitalization.characters,
                    ),
                  ] else ...[
                    const SizedBox(height: AppSpacing.sm),
                    _buildManualField(
                      controller: _brandModelController,
                      enabled: !isBusy,
                      icon: Icons.local_shipping_outlined,
                      hintText: 'Merek / tipe truk (opsional, mis. Hino 500)',
                      capitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _buildManualField(
                      controller: _vendorNameController,
                      enabled: !isBusy,
                      icon: Icons.business_outlined,
                      hintText: 'Nama vendor (opsional)',
                      capitalization: TextCapitalization.words,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  _buildManualField(
                    controller: _capacityController,
                    enabled: !isBusy,
                    icon: Icons.scale_outlined,
                    hintText: isStep1
                        ? 'Kapasitas tongkang dalam Ton (opsional)'
                        : 'Kapasitas truk dalam Ton (opsional)',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                    ],
                  ),
                ],

                // Step 1 Optional Allocation Input (Tongkang only; Truck does not set allocation per Decision 7c)
                if (isStep1 && !isMasterLoading) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'ALOKASI MUATAN TONGKANG (OPSIONAL)',
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildManualField(
                    controller: _allocationController,
                    enabled: !isBusy,
                    icon: Icons.pie_chart_outline_rounded,
                    hintText:
                        'Alokasi (${widget.allocationSummary?.unit ?? "Ton"}, opsional)',
                    keyboardType:
                        (widget.allocationSummary?.cargoType == 'COUNT')
                        ? TextInputType.number
                        : const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters:
                        (widget.allocationSummary?.cargoType == 'COUNT')
                        ? [FilteringTextInputFormatter.digitsOnly]
                        : [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
                    onChanged: (_) {
                      if (_confirmedOverAllocation) {
                        setState(() => _confirmedOverAllocation = false);
                      }
                    },
                  ),
                  if (_confirmedOverAllocation &&
                      widget.allocationSummary != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: AppRadius.borderSm,
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            AppIcons.warning,
                            color: Color(0xFFD97706),
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Alokasi melebihi sisa kuota belum dialokasikan (${widget.allocationSummary!.remainingUnallocated} ${widget.allocationSummary!.unit}). Ketuk tombol di bawah lagi untuk melanjutkan.',
                              style: AppTypography.bodySmall.copyWith(
                                color: const Color(0xFF92400E),
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],

                const SizedBox(height: AppSpacing.md),

                // Step 3 Parent Dropdown: Tongkang Asal (if available)
                if (!isStep1 && widget.availableParents.isNotEmpty) ...[
                  Text(
                    'MUATAN DARI TONGKANG ASAL',
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildDropdownContainer(
                    child: DropdownButton<String>(
                      value: selectedParent?.id,
                      isExpanded: true,
                      icon: const Icon(
                        AppIcons.arrowDropDown,
                        size: 24,
                        color: AppColors.primary,
                      ),
                      items: widget.availableParents.map((parent) {
                        return DropdownMenuItem<String>(
                          value: parent.id,
                          child: Row(
                            children: [
                              const AppAssetIcon(
                                assetPath: AppAssets.bargeIconPath,
                                size: 20,
                                cacheWidth: 64,
                                fallbackIcon: AppIcons.vessel,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  parent.movementName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: isBusy
                          ? null
                          : (val) {
                              setState(() {
                                _selectedParentId = val;
                              });
                            },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                const SizedBox(height: AppSpacing.sm),

                // Submit Button
                GtdButton(
                  label: isStep1 ? 'TAMBAH TONGKANG' : 'TAMBAH TRUK',
                  isLoading: _isLoading,
                  onPressed:
                      (isBusy ||
                          isDuplicateSelected ||
                          (isManualMode && selectedDisplayName.isEmpty))
                      ? null
                      : () => _handleSubmit(
                          selectedName: selectedDisplayName,
                          parentMovementId: selectedParent?.id,
                          bargeId: isStep1 && !isManualMode
                              ? selectedBarge?.id
                              : null,
                          truckId: !isStep1 && !isManualMode
                              ? selectedTruck?.id
                              : null,
                          capacityTon: isManualMode
                              ? double.tryParse(_capacityController.text.trim())
                              : null,
                          callSign: isStep1 && isManualMode
                              ? _callSignController.text.trim()
                              : null,
                          brandModel: !isStep1 && isManualMode
                              ? _brandModelController.text.trim()
                              : null,
                          vendorName: !isStep1 && isManualMode
                              ? _vendorNameController.text.trim()
                              : null,
                          allocatedQuantity: isStep1
                              ? double.tryParse(
                                  _allocationController.text.trim(),
                                )
                              : null,
                          allocatedUnit: isStep1
                              ? widget.allocationSummary?.unit
                              : null,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAllocationSummaryBox(AllocationSummary summary) {
    String fmt(double v) =>
        v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
    final unit = summary.unit;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Packing List',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${fmt(summary.totalPackingList)} $unit',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dialokasikan',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${fmt(summary.allocatedQuantity)} $unit',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sisa Kuota',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${fmt(summary.remainingUnallocated)} $unit',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManualField({
    required TextEditingController controller,
    required bool enabled,
    required IconData icon,
    required String hintText,
    TextCapitalization capitalization = TextCapitalization.none,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      enabled: enabled,
      textCapitalization: capitalization,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, size: 20, color: AppColors.textSecondary),
        hintText: hintText,
        hintStyle: AppTypography.bodySmall.copyWith(
          color: AppColors.textMuted,
          fontSize: 13,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildDropdownContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: DropdownButtonHideUnderline(child: child),
    );
  }
}
