import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_loading.dart';
import '../../../reports/domain/entities/packing_list_item.dart';
import '../../../reports/presentation/providers/report_providers.dart';

/// Clean, simple Bottom Sheet to inspect Cargo Packing List items for any operational step.
/// Fulfills meeting requirement: "packing list (dibuat menu terpisah yang simple di setiap step)".
class PackingListBottomSheet extends ConsumerStatefulWidget {
  const PackingListBottomSheet({
    super.key,
    required this.sessionId,
    this.assignmentNumber,
    this.cargoName,
    this.totalQuantity,
    this.unit,
    this.stageSequence,
  });

  final String sessionId;
  final String? assignmentNumber;
  final String? cargoName;
  final double? totalQuantity;
  final String? unit;
  final int? stageSequence;

  /// Helper to display this bottom sheet from anywhere.
  static Future<void> show(
    BuildContext context, {
    required String sessionId,
    String? assignmentNumber,
    String? cargoName,
    double? totalQuantity,
    String? unit,
    int? stageSequence,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PackingListBottomSheet(
        sessionId: sessionId,
        assignmentNumber: assignmentNumber,
        cargoName: cargoName,
        totalQuantity: totalQuantity,
        unit: unit,
        stageSequence: stageSequence,
      ),
    );
  }

  @override
  ConsumerState<PackingListBottomSheet> createState() =>
      _PackingListBottomSheetState();
}

class _PackingListBottomSheetState
    extends ConsumerState<PackingListBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    if (value.isEmpty) {
      if (_query.isNotEmpty) setState(() => _query = '');
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      setState(() => _query = value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final packingAsync = ref.watch(packingListItemsProvider(widget.sessionId));

    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = (screenHeight * 0.78).clamp(
      320.0,
      (screenHeight - bottomInset - 32).clamp(320.0, screenHeight * 0.82),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: sheetHeight,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // Drag handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header Row
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Packing List Kargo',
                          style: AppTypography.headlineMedium.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _buildSubtitle(),
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(AppIcons.close, size: AppIconSize.action),
                    color: AppColors.textSecondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            const Divider(color: AppColors.borderSubtle, height: 1),

            // Content
            Expanded(
              child: packingAsync.when(
                data: (items) => _buildItemList(context, items, ref),
                loading: () => const Center(
                  child: GtdLoading(message: 'Memuat data packing list...'),
                ),
                error: (err, _) => _buildErrorState(context, err, ref),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  String _buildSubtitle() {
    final parts = <String>[];
    if (widget.stageSequence != null) {
      parts.add('Tahap ${widget.stageSequence}');
    }
    if (widget.assignmentNumber != null &&
        widget.assignmentNumber!.isNotEmpty) {
      parts.add('Sesi ${widget.assignmentNumber}');
    }
    return parts.isEmpty ? 'Manifes kargo operasional' : parts.join(' • ');
  }

  Widget _buildItemList(
    BuildContext context,
    List<PackingListItem> items,
    WidgetRef ref,
  ) {
    // If no specific packing list items returned, fallback to primary cargo from session if available
    if (items.isEmpty) {
      if (widget.cargoName != null && widget.cargoName!.trim().isNotEmpty) {
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _buildSummaryBar(1),
            const SizedBox(height: AppSpacing.md),
            _buildItemCard(
              index: 1,
              title: widget.cargoName!.trim(),
              quantity: widget.totalQuantity,
              unit: widget.unit ?? 'Unit',
              isFallback: true,
            ),
          ],
        );
      }

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  AppIcons.cargo,
                  size: AppIconSize.xl,
                  color: Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Belum Ada Item Packing List',
                style: AppTypography.headlineMedium.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF06283A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Data manifes barang belum diunggah atau terverifikasi untuk sesi ini.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final filtered = _query.trim().isEmpty
        ? items
        : items.where((item) => item.matchesQuery(_query)).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Column(
            children: [
              _buildSummaryBar(
                items.length,
                filteredCount: _query.trim().isNotEmpty
                    ? filtered.length
                    : null,
              ),
              if (items.length > 5) ...[
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Cari nomor marking atau nama barang...',
                    hintStyle: AppTypography.bodySmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _debounce?.cancel();
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surfaceSubtle,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Text(
                      'Tidak ada barang yang cocok dengan "$_query".',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (_, idx) {
                    final item = filtered[idx];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildItemCard(
                        index: idx + 1,
                        title: item.displayTitle,
                        subtitle: item.displaySubtitle,
                        quantity: item.quantity,
                        unit: item.unit,
                        code: item.id.startsWith('DOC-PL') ? item.id : null,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSummaryBar(int totalItems, {int? filteredCount}) {
    final countLabel = filteredCount != null
        ? '$filteredCount dari $totalItems item'
        : '$totalItems item terdaftar';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'DAFTAR BARANG',
          style: AppTypography.labelSmall.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 11,
            color: AppColors.textMuted,
          ),
        ),
        Text(
          countLabel,
          style: AppTypography.labelSmall.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildItemCard({
    required int index,
    required String title,
    String? subtitle,
    double? quantity,
    required String unit,
    String? code,
    bool isFallback = false,
  }) {
    final qtyStr = quantity != null && quantity > 0
        ? (quantity % 1 == 0
              ? quantity.toInt().toString()
              : quantity.toStringAsFixed(1))
        : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$index',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.headlineMedium.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (code != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Kode: $code',
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (qtyStr != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: AppRadius.borderPill,
              ),
              child: Text(
                '$qtyStr $unit',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, Object err, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              AppIcons.warning,
              color: AppColors.statusError,
              size: AppIconSize.xl,
            ),
            const SizedBox(height: 10),
            Text(
              'Gagal memuat packing list',
              style: AppTypography.headlineMedium.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF06283A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              err.toString(),
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(AppIcons.refresh, size: AppIconSize.status),
              label: const Text('Coba Lagi'),
              onPressed: () {
                ref.invalidate(packingListItemsProvider(widget.sessionId));
              },
            ),
          ],
        ),
      ),
    );
  }
}
