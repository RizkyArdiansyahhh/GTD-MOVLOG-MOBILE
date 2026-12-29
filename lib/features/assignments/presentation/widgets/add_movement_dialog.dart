import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/constants/error_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../master_data/domain/entities/master_entities.dart';
import '../../../master_data/presentation/providers/master_data_providers.dart';
import '../../domain/entities/movement.dart';
import '../../domain/entities/packing_list_progress.dart';

/// Clean bottom sheet form for adding a physical armada (Tongkang on Step 1,
/// Truk on Step 3) backed by live master data with manual input fallback
/// ("Lainnya (Input Manual)") and duplicate detection.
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

  String? _selectedBargeId;
  String? _selectedTruckId;
  final TextEditingController _manualNameController = TextEditingController();
  final TextEditingController _callSignController = TextEditingController();
  final TextEditingController _brandModelController = TextEditingController();
  final TextEditingController _vendorNameController = TextEditingController();
  late final String _clientEventId;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _clientEventId = IdGenerator.generateUuid();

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
    _callSignController.dispose();
    _brandModelController.dispose();
    _vendorNameController.dispose();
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
    String? callSign,
    String? brandModel,
    String? vendorName,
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
        capacityTon: null,
        callSign: callSign,
        brandModel: brandModel,
        vendorName: vendorName,
        allocatedQuantity: null,
        allocatedUnit: null,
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
    final sheetTitle = isStep1 ? 'Tambah Tongkang' : 'Tambah Truk';
    final armadaTypeLabel = isStep1 ? 'Tongkang' : 'Truk';
    final armadaSubtitle = isStep1
        ? 'Pilih tongkang dari daftar atau input manual'
        : 'Pilih truk dari daftar atau input manual';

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

    final String selectedDisplayName = isManualMode
        ? _manualNameController.text.trim()
        : (isStep1
              ? (selectedBarge?.name ?? '')
              : (selectedTruck?.licensePlate ?? ''));

    final bool isDuplicateSelected = _isDuplicateName(selectedDisplayName);
    final bool isBusy = _isLoading || isMasterLoading;
    final bool canSubmit =
        !isBusy &&
        !isDuplicateSelected &&
        (!isManualMode || selectedDisplayName.isNotEmpty);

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
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag Handle
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),

                // Header
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      alignment: Alignment.center,
                      child: HugeIcon(
                        icon: isStep1
                            ? HugeIcons.strokeRoundedCargoShip
                            : HugeIcons.strokeRoundedContainerTruck01,
                        size: 20,
                        color: AppColors.primary,
                        strokeWidth: 2.0,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sheetTitle,
                            style: AppTypography.titleMedium.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            armadaSubtitle,
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_isLoading)
                      InkWell(
                        onTap: () => Navigator.of(context).pop(null),
                        borderRadius: BorderRadius.circular(10),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedCancel01,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, color: AppColors.borderSubtle),
                ),

                // Error State Banner (API Error / Validation / Duplicate Plate)
                if (_errorMessage != null || isDuplicateSelected) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          AppIcons.warning,
                          color: Color(0xFFDC2626),
                          size: 17,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage ??
                                (isStep1
                                    ? 'Tongkang "$selectedDisplayName" sudah terdaftar di tahap ini.'
                                    : 'Plat nomor "$selectedDisplayName" sudah terdaftar di tahap ini.'),
                            style: AppTypography.bodySmall.copyWith(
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
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(12),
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
                  'Pilih $armadaTypeLabel',
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 8),

                if (isMasterLoading)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                  )
                else if (isStep1 && barges.isNotEmpty) ...[
                  _buildDropdownContainer(
                    child: DropdownButton<String>(
                      value: isManualMode
                          ? _otherOptionValue
                          : selectedBarge?.id,
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      focusColor: Colors.transparent,
                      isExpanded: true,
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowDown01,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      items: [
                        ...barges.map((barge) {
                          return DropdownMenuItem<String>(
                            value: barge.id,
                            child: Row(
                              children: [
                                const HugeIcon(
                                  icon: HugeIcons.strokeRoundedCargoShip,
                                  size: 17,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    barge.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodyMedium.copyWith(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        DropdownMenuItem<String>(
                          value: _otherOptionValue,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.edit_note_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Lainnya (Input Manual)',
                                style: AppTypography.bodyMedium.copyWith(
                                  fontSize: 13.5,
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
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      focusColor: Colors.transparent,
                      isExpanded: true,
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowDown01,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      items: [
                        ...trucks.map((truck) {
                          final vendorInfo =
                              truck.vendorName != null &&
                                  truck.vendorName!.isNotEmpty
                              ? ' • ${truck.vendorName}'
                              : '';
                          return DropdownMenuItem<String>(
                            value: truck.id,
                            child: Row(
                              children: [
                                const HugeIcon(
                                  icon: HugeIcons.strokeRoundedContainerTruck01,
                                  size: 17,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${truck.licensePlate}$vendorInfo',
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodyMedium.copyWith(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        DropdownMenuItem<String>(
                          value: _otherOptionValue,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.edit_note_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Lainnya (Input Manual)',
                                style: AppTypography.bodyMedium.copyWith(
                                  fontSize: 13.5,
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
                  const SizedBox(height: 10),
                  _buildManualField(
                    controller: _manualNameController,
                    enabled: !isBusy,
                    icon: isStep1 ? AppIcons.vessel : AppIcons.truck,
                    hintText: isStep1
                        ? 'Nama tongkang (mis. TB. Nusantara)'
                        : 'Plat nomor truk (mis. B 9988 XYZ)',
                    capitalization: isStep1
                        ? TextCapitalization.words
                        : TextCapitalization.characters,
                    onChanged: (_) => setState(() => _errorMessage = null),
                  ),
                  if (isStep1) ...[
                    const SizedBox(height: 10),
                    _buildManualField(
                      controller: _callSignController,
                      enabled: !isBusy,
                      icon: Icons.badge_outlined,
                      hintText: 'Call sign kapal (opsional)',
                      capitalization: TextCapitalization.characters,
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    _buildManualField(
                      controller: _brandModelController,
                      enabled: !isBusy,
                      icon: Icons.local_shipping_outlined,
                      hintText: 'Merek dan tipe truk (opsional, mis. Hino 500)',
                      capitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 10),
                    _buildManualField(
                      controller: _vendorNameController,
                      enabled: !isBusy,
                      icon: Icons.business_outlined,
                      hintText: 'Nama vendor (opsional)',
                      capitalization: TextCapitalization.words,
                    ),
                  ],
                ],

                const SizedBox(height: 22),

                // Balanced Side-by-Side Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: OutlinedButton(
                          onPressed: _isLoading
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Batal',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFFCBD5E1),
                            disabledForegroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: !canSubmit
                              ? null
                              : () => _handleSubmit(
                                  selectedName: selectedDisplayName,
                                  parentMovementId: null,
                                  bargeId: isStep1 && !isManualMode
                                      ? selectedBarge?.id
                                      : null,
                                  truckId: !isStep1 && !isManualMode
                                      ? selectedTruck?.id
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
                                ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Text(
                                  sheetTitle,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildManualField({
    required TextEditingController controller,
    required bool enabled,
    required IconData icon,
    required String hintText,
    TextCapitalization capitalization = TextCapitalization.none,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      enabled: enabled,
      textCapitalization: capitalization,
      onChanged: onChanged,
      style: AppTypography.bodyMedium.copyWith(
        fontSize: 13.5,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, size: 19, color: AppColors.textSecondary),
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
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }

  Widget _buildDropdownContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: DropdownButtonHideUnderline(child: child),
    );
  }
}
