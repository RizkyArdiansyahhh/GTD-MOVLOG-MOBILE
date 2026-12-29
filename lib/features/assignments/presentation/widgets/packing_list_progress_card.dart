import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/packing_list_progress.dart';

/// Compact, lightweight master Packing List Progress Card focused on overall progress.
/// Tapping the card opens a lazy, searchable bottom sheet with per-item & per-armada breakdown.
class PackingListProgressCard extends StatelessWidget {
  const PackingListProgressCard({super.key, required this.progress});

  final PackingListProgress progress;

  static String _fmtQty(double v, String measureType) {
    if (measureType == 'COUNT' || v % 1 == 0) {
      return v.toInt().toString();
    }
    return v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  static String _fmtPct(double pct) {
    if (pct % 1 == 0) return '${pct.toInt()}%';
    return '${pct.toStringAsFixed(1)}%';
  }

  static bool _isItemDone(PackingListProgressItem item) =>
      item.percentage >= 100 || item.isWithinTolerance;

  void _openDetailSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PackingListDetailSheet(progress: progress),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overall = progress.overall;
    final totalItems = progress.items.length;
    final completedItems = progress.items.where(_isItemDone).length;
    final hasOver100 =
        overall.isOver100 || progress.items.any((i) => i.isOver100);
    final isComplete =
        !hasOver100 && (overall.isWithinTolerance || overall.percentage >= 100);

    final badgeBg = hasOver100
        ? const Color(0xFFFEF2F2)
        : (isComplete ? AppColors.primary : const Color(0xFFF8FAFC));
    final badgeFg = hasOver100
        ? const Color(0xFFDC2626)
        : (isComplete ? Colors.white : AppColors.textPrimary);

    final summaryText = totalItems == 0
        ? 'Belum ada item packing list'
        : '$completedItems dari $totalItems item selesai';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () => _openDetailSheet(context),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header: Icon + Master Packing List + Stage + Percentage Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      alignment: Alignment.center,
                      child: const HugeIcon(
                        icon: HugeIcons.strokeRoundedClipboard,
                        size: 19,
                        color: AppColors.primary,
                        strokeWidth: 2.0,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Master Packing List',
                            style: AppTypography.titleSmall.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tahap ${progress.checkpointSequence} • ${progress.stageLabel}',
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
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: AppRadius.borderPill,
                        border: hasOver100 || isComplete
                            ? null
                            : Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        overall.isWithinTolerance && overall.percentage < 100
                            ? '${_fmtPct(overall.percentage)} • Selesai'
                            : _fmtPct(overall.percentage),
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: badgeFg,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Overall Linear Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (overall.percentage / 100.0).clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      hasOver100 ? const Color(0xFFDC2626) : AppColors.primary,
                    ),
                  ),
                ),

                // Compact warning indicator when needed
                if (progress.warnings.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          AppIcons.warning,
                          size: 15,
                          color: Color(0xFFD97706),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            progress.warnings.first.message,
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 11.5,
                              color: const Color(0xFF92400E),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 10),

                // Footer: compact item completion summary + tap hint
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        summaryText,
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Lihat rincian',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ],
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
}

enum _DetailTab { all, pending, done, movements }

class _PackingListDetailSheet extends StatefulWidget {
  const _PackingListDetailSheet({required this.progress});

  final PackingListProgress progress;

  @override
  State<_PackingListDetailSheet> createState() =>
      _PackingListDetailSheetState();
}

class _PackingListDetailSheetState extends State<_PackingListDetailSheet> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  _DetailTab _activeTab = _DetailTab.all;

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
    final progress = widget.progress;
    final overall = progress.overall;
    final totalItems = progress.items.length;
    final completedCount = progress.items
        .where(PackingListProgressCard._isItemDone)
        .length;
    final pendingCount = totalItems - completedCount;

    final q = _query.trim().toLowerCase();
    final filteredItems = _activeTab == _DetailTab.movements
        ? const <PackingListProgressItem>[]
        : progress.items.where((item) {
            final isDone = PackingListProgressCard._isItemDone(item);
            if (_activeTab == _DetailTab.pending && isDone) return false;
            if (_activeTab == _DetailTab.done && !isDone) return false;
            if (q.isEmpty) return true;
            return (item.marksNumber?.toLowerCase().contains(q) ?? false) ||
                item.itemName.toLowerCase().contains(q) ||
                item.unit.toLowerCase().contains(q);
          }).toList();

    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = (screenHeight * 0.82).clamp(
      320.0,
      (screenHeight - bottomInset - 32).clamp(320.0, screenHeight * 0.85),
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

            // Sheet Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rincian Packing List',
                          style: AppTypography.titleMedium.copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tahap ${progress.checkpointSequence} • ${progress.stageLabel} • ${PackingListProgressCard._fmtPct(overall.percentage)}',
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

            // Full Warnings (if any)
            if (progress.warnings.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        AppIcons.warning,
                        size: 16,
                        color: Color(0xFFD97706),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          progress.warnings.first.message,
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11.5,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Filter Pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  _buildTabChip('Semua ($totalItems)', _DetailTab.all),
                  const SizedBox(width: 8),
                  _buildTabChip(
                    'Belum Selesai ($pendingCount)',
                    _DetailTab.pending,
                  ),
                  const SizedBox(width: 8),
                  _buildTabChip('Selesai ($completedCount)', _DetailTab.done),
                  if (progress.movements.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    _buildTabChip(
                      'Armada (${progress.movements.length})',
                      _DetailTab.movements,
                    ),
                  ],
                ],
              ),
            ),

            // Search Bar (shown on item tabs when there are items)
            if (_activeTab != _DetailTab.movements && totalItems > 1)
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

            const Divider(height: 1, color: AppColors.borderSubtle),

            // Lazy List Content
            Expanded(
              child: _activeTab == _DetailTab.movements
                  ? ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      itemCount: progress.movements.length,
                      itemBuilder: (_, idx) =>
                          _buildMovementCard(progress.movements[idx]),
                    )
                  : filteredItems.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 24,
                        ),
                        child: Text(
                          totalItems == 0
                              ? 'Belum ada item packing list terdaftar untuk sesi ini.'
                              : 'Tidak ada barang yang cocok dengan filter ini.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      itemCount: filteredItems.length,
                      itemBuilder: (_, idx) =>
                          _buildItemRow(filteredItems[idx]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabChip(String label, _DetailTab tab) {
    final active = _activeTab == tab;
    return InkWell(
      onTap: () => setState(() => _activeTab = tab),
      borderRadius: AppRadius.borderPill,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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

  Widget _buildItemRow(PackingListProgressItem item) {
    final doneStr = PackingListProgressCard._fmtQty(
      item.doneQuantity,
      item.measureType,
    );
    final totalStr = PackingListProgressCard._fmtQty(
      item.totalQuantity,
      item.measureType,
    );
    final remStr = PackingListProgressCard._fmtQty(
      item.remainingQuantity,
      item.measureType,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.displayTitle,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 13,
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
              const SizedBox(width: 8),
              Text(
                PackingListProgressCard._fmtPct(item.percentage),
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: item.isOver100
                      ? const Color(0xFFDC2626)
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sudah $doneStr dari $totalStr ${item.unit}',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                'Sisa: $remStr ${item.unit}',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (item.isWithinTolerance && item.percentage < 100) ...[
            const SizedBox(height: 4),
            Text(
              'Selesai (dalam toleransi)',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ] else if (item.isOver100) ...[
            const SizedBox(height: 4),
            Text(
              'Melebihi 100% dari total packing list',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFDC2626),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMovementCard(MovementProgressItem mov) {
    final progress = widget.progress;
    final isTruck =
        progress.checkpointSequence >= 3 ||
        mov.movementType.toUpperCase() == 'HAULING' ||
        mov.movementType.toUpperCase() == 'TRUCK';
    final repStr = PackingListProgressCard._fmtQty(
      mov.reportedQuantity,
      progress.cargoType,
    );

    String metricText;
    if (isTruck) {
      if (mov.parentAllocatedQuantity != null &&
          mov.parentProgressPercent != null) {
        final parentAllocStr = PackingListProgressCard._fmtQty(
          mov.parentAllocatedQuantity!,
          progress.cargoType,
        );
        final parentRepStr = PackingListProgressCard._fmtQty(
          mov.parentTrucksReportedQuantity ?? mov.reportedQuantity,
          progress.cargoType,
        );
        metricText =
            '$repStr ${mov.unit} • Induk $parentRepStr dari $parentAllocStr (${PackingListProgressCard._fmtPct(mov.parentProgressPercent!)})';
      } else {
        metricText = '$repStr ${mov.unit}';
      }
    } else {
      if (mov.allocatedQuantity != null && mov.progressPercent != null) {
        final allocStr = PackingListProgressCard._fmtQty(
          mov.allocatedQuantity!,
          progress.cargoType,
        );
        metricText =
            '$repStr dari $allocStr ${mov.allocatedUnit} • ${PackingListProgressCard._fmtPct(mov.progressPercent!)}';
      } else {
        metricText = '$repStr ${mov.unit}';
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              mov.movementName,
              style: AppTypography.bodySmall.copyWith(
                fontSize: 12.5,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            metricText,
            style: AppTypography.labelSmall.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
