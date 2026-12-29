import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/packing_list_item.dart';

/// Selected Packing List item together with its confirmed quantity.
class SelectedPackingListEntry {
  const SelectedPackingListEntry({required this.item, required this.quantity});

  final PackingListItem item;
  final double quantity;
}

/// Opens a fixed-height, lazy-rendered Packing List picker bottom sheet supporting:
/// - Single tap: quick pick (instant return when remaining == 1; inline qty confirm when > 1)
/// - Long press (with haptic feedback) or "Pilih banyak" button: modern multi-select mode
/// - 150ms debounced search by Marks Number or item name
/// - Inline qty stepper/editor for items with remaining > 1 (or bulk)
Future<List<SelectedPackingListEntry>?> showPackingListMultiSelectSheet(
  BuildContext context, {
  required List<PackingListItem> items,
  required double Function(PackingListItem item) maxQuantityFor,
  Set<String>? preferredItemIds,
  String preferredTabLabel = 'Muatan Armada Ini',
  double Function(PackingListItem item)? preferredMaxQuantityFor,
  String title = 'Pilih Barang Packing List',
  String submitPrefix = 'Tambahkan',
}) {
  return showModalBottomSheet<List<SelectedPackingListEntry>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _PackingListMultiSelectSheet(
      items: items,
      maxQuantityFor: maxQuantityFor,
      preferredItemIds: preferredItemIds,
      preferredTabLabel: preferredTabLabel,
      preferredMaxQuantityFor: preferredMaxQuantityFor,
      title: title,
      submitPrefix: submitPrefix,
    ),
  );
}

enum _SheetScopeTab { preferred, all, selected }

class _PackingListMultiSelectSheet extends StatefulWidget {
  const _PackingListMultiSelectSheet({
    required this.items,
    required this.maxQuantityFor,
    this.preferredItemIds,
    required this.preferredTabLabel,
    this.preferredMaxQuantityFor,
    required this.title,
    required this.submitPrefix,
  });

  final List<PackingListItem> items;
  final double Function(PackingListItem item) maxQuantityFor;
  final Set<String>? preferredItemIds;
  final String preferredTabLabel;
  final double Function(PackingListItem item)? preferredMaxQuantityFor;
  final String title;
  final String submitPrefix;

  @override
  State<_PackingListMultiSelectSheet> createState() =>
      _PackingListMultiSelectSheetState();
}

class _PackingListMultiSelectSheetState
    extends State<_PackingListMultiSelectSheet> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _isMultiMode = false;
  late _SheetScopeTab _activeTab;

  /// Selected item id -> entered quantity
  final Map<String, double> _selectedQuantities = {};
  final Map<String, TextEditingController> _qtyControllers = {};

  bool get _hasPreferred =>
      widget.preferredItemIds != null &&
      widget.preferredItemIds!.isNotEmpty &&
      widget.items.any((it) => widget.preferredItemIds!.contains(it.id));

  @override
  void initState() {
    super.initState();
    _activeTab = _hasPreferred ? _SheetScopeTab.preferred : _SheetScopeTab.all;
  }

  double _effectiveMaxFor(PackingListItem item) {
    if (_hasPreferred &&
        _activeTab == _SheetScopeTab.preferred &&
        widget.preferredMaxQuantityFor != null &&
        widget.preferredItemIds!.contains(item.id)) {
      return widget.preferredMaxQuantityFor!(item);
    }
    return widget.maxQuantityFor(item);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    for (final c in _qtyControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _fmtQty(double v) => (v - v.round()).abs() < 0.0001
      ? v.round().toString()
      : v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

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

  bool _needsQtyEditor(PackingListItem item, double maxQty) {
    return item.isBulk || maxQty > 1.0001;
  }

  void _selectItem(PackingListItem item, {bool enterMulti = true}) {
    final maxQty = _effectiveMaxFor(item);
    final defaultQty = maxQty > 0 ? maxQty : 1.0;
    setState(() {
      if (enterMulti) _isMultiMode = true;
      _selectedQuantities[item.id] = defaultQty;
      _qtyControllers.putIfAbsent(
        item.id,
        () => TextEditingController(text: _fmtQty(defaultQty)),
      );
      _qtyControllers[item.id]!.text = _fmtQty(defaultQty);
    });
  }

  void _deselectItem(String itemId) {
    setState(() {
      _selectedQuantities.remove(itemId);
      final ctrl = _qtyControllers.remove(itemId);
      ctrl?.dispose();
      if (_selectedQuantities.isEmpty) {
        _isMultiMode = false;
        if (_activeTab == _SheetScopeTab.selected) {
          _activeTab = _hasPreferred
              ? _SheetScopeTab.preferred
              : _SheetScopeTab.all;
        }
      }
    });
  }

  void _toggleItem(PackingListItem item) {
    if (_selectedQuantities.containsKey(item.id)) {
      _deselectItem(item.id);
    } else {
      _selectItem(item);
    }
  }

  void _handleItemTap(PackingListItem item) {
    if (_isMultiMode) {
      _toggleItem(item);
      return;
    }

    final maxQty = _effectiveMaxFor(item);
    if (!_needsQtyEditor(item, maxQty)) {
      // Quick single pick: 1 tap immediately picks the 1-unit item
      final qty = maxQty > 0 ? maxQty : 1.0;
      Navigator.of(context).pop([
        SelectedPackingListEntry(item: item, quantity: qty),
      ]);
      return;
    }

    // Item has remaining > 1 or is bulk -> select with inline qty editor so PIC confirms qty
    _selectItem(item, enterMulti: true);
  }

  void _handleItemLongPress(PackingListItem item) {
    HapticFeedback.mediumImpact();
    if (!_isMultiMode) {
      _selectItem(item, enterMulti: true);
    } else {
      _toggleItem(item);
    }
  }

  void _clearSelection() {
    setState(() {
      _selectedQuantities.clear();
      for (final c in _qtyControllers.values) {
        c.dispose();
      }
      _qtyControllers.clear();
      _isMultiMode = false;
      if (_activeTab == _SheetScopeTab.selected) {
        _activeTab = _hasPreferred
            ? _SheetScopeTab.preferred
            : _SheetScopeTab.all;
      }
    });
  }

  void _selectAllVisible(List<PackingListItem> visible) {
    if (visible.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isMultiMode = true;
      for (final item in visible) {
        if (_selectedQuantities.containsKey(item.id)) continue;
        final maxQty = _effectiveMaxFor(item);
        final defaultQty = maxQty > 0 ? maxQty : 1.0;
        _selectedQuantities[item.id] = defaultQty;
        _qtyControllers.putIfAbsent(
          item.id,
          () => TextEditingController(text: _fmtQty(defaultQty)),
        );
      }
    });
  }

  void _adjustCountQty(PackingListItem item, double delta) {
    final maxQty = _effectiveMaxFor(item);
    final current = _selectedQuantities[item.id] ?? 1.0;
    final next = (current + delta).clamp(1.0, maxQty > 0 ? maxQty : 999999.0);
    setState(() {
      _selectedQuantities[item.id] = next;
      _qtyControllers[item.id]?.text = _fmtQty(next);
    });
  }

  void _onQtyTextChanged(PackingListItem item, String raw) {
    final parsed = double.tryParse(raw.trim().replaceAll(',', '.'));
    setState(() {
      _selectedQuantities[item.id] = parsed ?? 0.0;
    });
  }

  bool _hasInvalidSelection() {
    if (_selectedQuantities.isEmpty) return true;
    final byId = {for (final i in widget.items) i.id: i};
    for (final entry in _selectedQuantities.entries) {
      final item = byId[entry.key];
      if (item == null) continue;
      final qty = entry.value;
      // Validate against session-wide available max so fallback tab remains usable
      final maxQty = widget.maxQuantityFor(item);
      if (qty <= 0 || qty > maxQty + 0.0001) {
        return true;
      }
    }
    return false;
  }

  void _submitSelection() {
    if (_hasInvalidSelection()) return;
    final result = <SelectedPackingListEntry>[];
    for (final item in widget.items) {
      final qty = _selectedQuantities[item.id];
      if (qty != null && qty > 0) {
        result.add(SelectedPackingListEntry(item: item, quantity: qty));
      }
    }
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim();
    final preferredCount = _hasPreferred
        ? widget.items
              .where((it) => widget.preferredItemIds!.contains(it.id))
              .length
        : 0;
    final filtered = widget.items.where((item) {
      if (_activeTab == _SheetScopeTab.preferred && _hasPreferred) {
        if (!widget.preferredItemIds!.contains(item.id)) return false;
      } else if (_activeTab == _SheetScopeTab.selected) {
        if (!_selectedQuantities.containsKey(item.id)) return false;
      }
      if (q.isEmpty) return true;
      return item.matchesQuery(q);
    }).toList();

    final selectedCount = _selectedQuantities.length;
    final hasInvalid = _isMultiMode && _hasInvalidSelection();
    final canSubmit = selectedCount > 0 && !hasInvalid;
    final showScopeBar = _hasPreferred || _isMultiMode;

    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = (screenHeight * 0.84).clamp(
      340.0,
      (screenHeight - bottomInset - 28).clamp(340.0, screenHeight * 0.86),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),

            // Header (switches smoothly between normal mode and multi-select mode)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isMultiMode
                              ? '$selectedCount barang dipilih'
                              : widget.title,
                          style: AppTypography.titleMedium.copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isMultiMode
                              ? 'Ketuk barang lain untuk memilih sekaligus'
                              : 'Ketuk untuk pilih 1 • Tekan lama untuk pilih banyak',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (_isMultiMode)
                    TextButton(
                      onPressed: _clearSelection,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else ...[
                    if (widget.items.length > 1)
                      TextButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _isMultiMode = true);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        child: const Text(
                          'Pilih banyak',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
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

            // Scope & Multi-select Filter Bar
            if (showScopeBar)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            if (_hasPreferred) ...[
                              _buildChip(
                                label:
                                    '${widget.preferredTabLabel} ($preferredCount)',
                                active: _activeTab == _SheetScopeTab.preferred,
                                onTap: () => setState(
                                  () => _activeTab = _SheetScopeTab.preferred,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            _buildChip(
                              label: _hasPreferred
                                  ? 'Semua (${widget.items.length})'
                                  : 'Tersedia (${widget.items.length})',
                              active: _activeTab == _SheetScopeTab.all,
                              onTap: () =>
                                  setState(() => _activeTab = _SheetScopeTab.all),
                            ),
                            if (_isMultiMode) ...[
                              const SizedBox(width: 8),
                              _buildChip(
                                label: 'Dipilih ($selectedCount)',
                                active: _activeTab == _SheetScopeTab.selected,
                                onTap: () => setState(
                                  () => _activeTab = _SheetScopeTab.selected,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (_activeTab != _SheetScopeTab.selected &&
                        filtered.isNotEmpty &&
                        (q.isNotEmpty ||
                            (_isMultiMode &&
                                _activeTab == _SheetScopeTab.preferred))) ...[
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => _selectAllVisible(filtered),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Text(
                            q.isNotEmpty
                                ? 'Pilih hasil (${filtered.length})'
                                : 'Pilih semua',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            const Divider(height: 1, color: AppColors.borderSubtle),

            // Lazy List Content
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          _activeTab == _SheetScopeTab.selected
                              ? 'Belum ada barang dipilih.'
                              : 'Tidak ada barang yang cocok dengan "$_query".',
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
                      itemBuilder: (_, index) => _buildRow(filtered[index]),
                    ),
            ),

            // Sticky Action Bar in Multi-Select Mode
            if (_isMultiMode)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
                child: SizedBox(
                  height: 46,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: canSubmit ? _submitSelection : null,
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
                    child: Text(
                      selectedCount == 0
                          ? 'Pilih minimal 1 barang'
                          : '${widget.submitPrefix} $selectedCount Barang',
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
      ),
    );
  }

  Widget _buildChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.borderPill,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surfaceSubtle,
          borderRadius: AppRadius.borderPill,
          border: active ? null : Border.all(color: AppColors.border),
        ),
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildRow(PackingListItem item) {
    final maxQty = _effectiveMaxFor(item);
    final sessionMaxQty = widget.maxQuantityFor(item);
    final isSelected = _selectedQuantities.containsKey(item.id);
    final currentQty = _selectedQuantities[item.id] ?? maxQty;
    final showQtyEditor = isSelected && _needsQtyEditor(item, maxQty);
    final isExceeding = isSelected && currentQty > sessionMaxQty + 0.0001;
    final isZeroOrInvalid = isSelected && currentQty <= 0;

    return Material(
      color: isSelected
          ? AppColors.primarySoft.withValues(alpha: 0.55)
          : Colors.white,
      child: InkWell(
        onTap: () => _handleItemTap(item),
        onLongPress: () => _handleItemLongPress(item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (_isMultiMode) ...[
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : const Color(0xFFCBD5E1),
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: isSelected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.displayTitle,
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 13.5,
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
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white
                          : AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(8),
                      border: isSelected
                          ? Border.all(color: AppColors.border)
                          : null,
                    ),
                    child: Text(
                      'Sisa ${_fmtQty(maxQty)} ${item.unit}',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),

              // Inline qty stepper / input for selected items with remaining > 1 or bulk
              if (showQtyEditor) ...[
                const SizedBox(height: 10),
                Padding(
                  padding: EdgeInsets.only(left: _isMultiMode ? 34 : 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Jumlah:',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          if (!item.isBulk)
                            _buildStepButton(
                              icon: Icons.remove_rounded,
                              onTap: currentQty > 1
                                  ? () => _adjustCountQty(item, -1)
                                  : null,
                            ),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: 78,
                            height: 34,
                            child: TextField(
                              controller: _qtyControllers[item.id],
                              onChanged: (v) => _onQtyTextChanged(item, v),
                              textAlign: TextAlign.center,
                              keyboardType: item.isBulk
                                  ? const TextInputType.numberWithOptions(
                                      decimal: true,
                                    )
                                  : TextInputType.number,
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(
                                    color: (isExceeding || isZeroOrInvalid)
                                        ? AppColors.statusError
                                        : AppColors.border,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(
                                    color: (isExceeding || isZeroOrInvalid)
                                        ? AppColors.statusError
                                        : AppColors.border,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (!item.isBulk)
                            _buildStepButton(
                              icon: Icons.add_rounded,
                              onTap: currentQty + 1 <= maxQty + 0.0001
                                  ? () => _adjustCountQty(item, 1)
                                  : null,
                            ),
                          const SizedBox(width: 8),
                          Text(
                            item.unit,
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      if (isExceeding) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Melebihi sisa tersedia (${_fmtQty(maxQty)} ${item.unit})',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11,
                            color: AppColors.statusErrorDark,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ] else if (isZeroOrInvalid) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Masukkan jumlah lebih dari 0',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11,
                            color: AppColors.statusErrorDark,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepButton({required IconData icon, VoidCallback? onTap}) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 16,
            color: onTap == null ? AppColors.textMuted : AppColors.primary,
          ),
        ),
      ),
    );
  }
}
