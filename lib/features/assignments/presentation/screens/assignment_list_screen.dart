import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_empty_state.dart';
import '../../../../shared/widgets/gtd_error_state.dart';
import '../../../../shared/widgets/gtd_loading.dart';
import '../../domain/entities/assignment.dart';
import '../providers/assignment_providers.dart';
import '../widgets/assignment_card.dart';

/// Operational Assignment List / "Daftar Shipment" Screen.
class AssignmentListScreen extends ConsumerStatefulWidget {
  const AssignmentListScreen({super.key});

  @override
  ConsumerState<AssignmentListScreen> createState() =>
      _AssignmentListScreenState();
}

class _AssignmentListScreenState extends ConsumerState<AssignmentListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'Semua'; // 'Semua', 'Aktif', 'Selesai'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _navigateToDetail(BuildContext context, Assignment assignment) {
    context.push('/assignments/${assignment.id}');
  }

  bool _isCompleted(Assignment assignment) {
    final st = assignment.status.toLowerCase().replaceAll('-', '_');
    return st == 'completed' || st == 'selesai' || st == 'delivered';
  }

  List<Assignment> _filterAssignments(List<Assignment> assignments) {
    return assignments.where((assignment) {
      // 1. Filter by status chip
      if (_selectedFilter == 'Aktif') {
        final st = assignment.status.toLowerCase();
        if (st == 'completed' || st == 'selesai' || st == 'delivered') {
          return false;
        }
      } else if (_selectedFilter == 'Selesai') {
        final st = assignment.status.toLowerCase();
        if (st != 'completed' && st != 'selesai' && st != 'delivered') {
          return false;
        }
      }

      // 2. Filter by search query
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchNum = assignment.assignmentNumber.toLowerCase().contains(q);
        final matchTitle = assignment.title.toLowerCase().contains(q);
        final matchCargo =
            (assignment.cargoName?.toLowerCase().contains(q) ?? false);
        final matchCustomer =
            (assignment.customerName?.toLowerCase().contains(q) ?? false);
        final matchLoc = assignment.location.toLowerCase().contains(q);

        if (!matchNum &&
            !matchTitle &&
            !matchCargo &&
            !matchCustomer &&
            !matchLoc) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final assignmentsAsync = ref.watch(assignmentListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daftar Shipment',
              style: AppTypography.headlineMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Pantau & laporkan penugasan operasional',
              style: AppTypography.labelSmall.copyWith(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          assignmentsAsync.maybeWhen(
            data: (list) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${list.length} Shipment',
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Refresh Assignments',
            onPressed: () => ref.invalidate(assignmentListProvider),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => ref.invalidate(assignmentListProvider),
          child: assignmentsAsync.when(
            data: (assignments) {
              if (assignments.isEmpty) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: AppSpacing.paddingLg,
                  child: GtdEmptyState(
                    title: 'Tidak Ada Tugas',
                    description:
                        'Belum ada assignment operasional yang perlu dikerjakan.',
                    actionLabel: 'Refresh Data',
                    onAction: () => ref.invalidate(assignmentListProvider),
                  ),
                );
              }

              final filtered = _filterAssignments(assignments);
              final activeList = filtered
                  .where((a) => !_isCompleted(a))
                  .toList();
              final completedList = filtered
                  .where((a) => _isCompleted(a))
                  .toList();
              final showDivider =
                  activeList.isNotEmpty && completedList.isNotEmpty;
              final totalItemCount =
                  activeList.length +
                  completedList.length +
                  (showDivider ? 1 : 0);

              return Column(
                children: [
                  // Search & Quick Filter Section
                  Container(
                    color: AppColors.surface,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      AppSpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Search bar
                        Container(
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.border,
                              width: 1.0,
                            ),
                          ),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (val) {
                              setState(() {
                                _searchQuery = val.trim();
                              });
                            },
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 13.5,
                              color: AppColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Cari nomor shipment...',
                              hintStyle: AppTypography.bodyMedium.copyWith(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.clear_rounded,
                                        size: 18,
                                        color: AppColors.textSecondary,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {
                                          _searchQuery = '';
                                        });
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Filter Chips
                        Row(
                          children: [
                            _buildFilterChip('Semua'),
                            const SizedBox(width: 8),
                            _buildFilterChip('Aktif'),
                            const SizedBox(width: 8),
                            _buildFilterChip('Selesai'),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1, color: AppColors.border),

                  // Filtered List or Filter Empty State
                  Expanded(
                    child: filtered.isEmpty
                        ? SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(height: 32),
                                  Container(
                                    width: 54,
                                    height: 54,
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.search_off_rounded,
                                      size: 28,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Shipment Tidak Ditemukan',
                                    style: AppTypography.headlineMedium
                                        .copyWith(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Tidak ada shipment yang sesuai dengan filter atau kata kunci.',
                                    textAlign: TextAlign.center,
                                    style: AppTypography.bodyMedium.copyWith(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(AppSpacing.md),
                            itemCount: totalItemCount,
                            itemBuilder: (context, index) {
                              if (index < activeList.length) {
                                final assignment = activeList[index];
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm,
                                  ),
                                  child: AssignmentCard(
                                    assignment: assignment,
                                    onTap: () =>
                                        _navigateToDetail(context, assignment),
                                  ),
                                );
                              }

                              if (showDivider && index == activeList.length) {
                                return Padding(
                                  key: const ValueKey(
                                    'completed_section_divider',
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.sm,
                                  ),
                                  child: Row(
                                    children: [
                                      const Expanded(
                                        child: Divider(
                                          color: AppColors.border,
                                          thickness: 1,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        child: Text(
                                          'Selesai',
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textSecondary,
                                              ),
                                        ),
                                      ),
                                      const Expanded(
                                        child: Divider(
                                          color: AppColors.border,
                                          thickness: 1,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              final completedIndex =
                                  index -
                                  activeList.length -
                                  (showDivider ? 1 : 0);
                              final assignment = completedList[completedIndex];
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: AssignmentCard(
                                  assignment: assignment,
                                  onTap: () =>
                                      _navigateToDetail(context, assignment),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
            loading: () => const Center(
              child: GtdLoading(
                message: 'Memuat daftar assignment operasional...',
              ),
            ),
            error: (err, stack) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.paddingLg,
              child: GtdErrorState(
                title: 'Gagal Memuat Assignment',
                message: err.toString(),
                onRetry: () => ref.invalidate(assignmentListProvider),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedFilter = label;
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.surface : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
