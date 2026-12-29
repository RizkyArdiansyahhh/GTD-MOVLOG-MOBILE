import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/packing_list_item.dart';

/// Clean dropdown-styled field that opens a searchable modal bottom sheet
/// for selecting a Packing List item by Marks Number (primary) or item name (subtitle).
class SearchablePackingListPicker extends StatelessWidget {
  const SearchablePackingListPicker({
    super.key,
    required this.items,
    required this.selectedItem,
    required this.onChanged,
    this.hintText = 'Cari atau pilih nomor marking',
    this.sheetTitle = 'Pilih Barang Packing List',
    this.trailingTextBuilder,
    this.readOnly = false,
  });

  final List<PackingListItem> items;
  final PackingListItem? selectedItem;
  final ValueChanged<PackingListItem?> onChanged;
  final String hintText;
  final String sheetTitle;
  final String Function(PackingListItem item)? trailingTextBuilder;
  final bool readOnly;

  String _formatDefaultQty(PackingListItem item) {
    final qty = item.quantity;
    final qtyStr = (qty - qty.round()).abs() < 0.0001
        ? qty.round().toString()
        : qty.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    return '$qtyStr ${item.unit}';
  }

  String _trailingFor(PackingListItem item) {
    return trailingTextBuilder?.call(item) ?? _formatDefaultQty(item);
  }

  Future<void> _openSheet(BuildContext context) async {
    if (readOnly || items.isEmpty) return;

    final picked = await showModalBottomSheet<PackingListItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _SearchablePackingListSheet(
        items: items,
        selectedItem: selectedItem,
        sheetTitle: sheetTitle,
        trailingBuilder: _trailingFor,
      ),
    );

    if (picked != null) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = selectedItem;

    return Material(
      color: readOnly ? AppColors.surfaceSubtle : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: readOnly ? null : () => _openSheet(context),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: selected == null
                    ? Text(
                        hintText,
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 13.5,
                          color: AppColors.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  selected.displayTitle,
                                  style: AppTypography.bodyMedium.copyWith(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _trailingFor(selected),
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          if (selected.displaySubtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              selected.displaySubtitle!,
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: readOnly ? AppColors.textMuted : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchablePackingListSheet extends StatefulWidget {
  const _SearchablePackingListSheet({
    required this.items,
    required this.selectedItem,
    required this.sheetTitle,
    required this.trailingBuilder,
  });

  final List<PackingListItem> items;
  final PackingListItem? selectedItem;
  final String sheetTitle;
  final String Function(PackingListItem item) trailingBuilder;

  @override
  State<_SearchablePackingListSheet> createState() =>
      _SearchablePackingListSheetState();
}

class _SearchablePackingListSheetState
    extends State<_SearchablePackingListSheet> {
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
    final filtered = _query.trim().isEmpty
        ? widget.items
        : widget.items.where((item) => item.matchesQuery(_query)).toList();

    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = (screenHeight * 0.78).clamp(
      320.0,
      (screenHeight - bottomInset - 32).clamp(320.0, screenHeight * 0.82),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(
          height: sheetHeight,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 10, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.sheetTitle,
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Cari nomor marking atau nama barang...',
                    hintStyle: AppTypography.bodySmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 19,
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
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
              ),
              const Divider(height: 1, color: AppColors.borderSubtle),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: 24,
                          ),
                          child: Text(
                            'Tidak ada barang yang cocok dengan "$_query".',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: AppColors.borderSubtle,
                        ),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final isSelected = widget.selectedItem?.id == item.id;
                          final trailing = widget.trailingBuilder(item);

                          return InkWell(
                            onTap: () => Navigator.of(context).pop(item),
                            child: Container(
                              color: isSelected
                                  ? AppColors.primarySoft.withValues(alpha: 0.6)
                                  : Colors.transparent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.displayTitle,
                                          style: AppTypography.bodyMedium
                                              .copyWith(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textPrimary,
                                              ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (item.displaySubtitle != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            item.displaySubtitle!,
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                                  fontSize: 12,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceMuted,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      trailing,
                                      style: AppTypography.labelSmall.copyWith(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (isSelected) ...[
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
