import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/error_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_empty_state.dart';
import '../../../../shared/widgets/gtd_error_state.dart';
import '../../../../shared/widgets/gtd_loading.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/assignment.dart';
import '../providers/assignment_providers.dart';
import '../widgets/assignment_card.dart';

/// Mode tampilan daftar tugas: hanya tugas aktif atau riwayat tugas selesai.
enum AssignmentListMode { active, history }

/// Operational Assignment List / "Daftar Shipment" Screen.
class AssignmentListScreen extends ConsumerStatefulWidget {
  const AssignmentListScreen({
    super.key,
    this.mode = AssignmentListMode.active,
  });

  final AssignmentListMode mode;

  @override
  ConsumerState<AssignmentListScreen> createState() =>
      _AssignmentListScreenState();
}

class _AssignmentListScreenState extends ConsumerState<AssignmentListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  final Set<String> _exportingIds = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _exportAssignmentPdf(Assignment assignment) async {
    if (_exportingIds.contains(assignment.id)) return;
    setState(() => _exportingIds.add(assignment.id));

    try {
      final bytes = await ref
          .read(apiClientProvider)
          .downloadBytes('/api/v1/sessions/${assignment.id}/pic-report/export');
      if (bytes.isEmpty) {
        throw const ApiException(message: 'File PDF kosong dari server.');
      }

      Directory targetDir;
      if (Platform.isIOS) {
        targetDir = await getApplicationDocumentsDirectory();
      } else {
        targetDir =
            await getDownloadsDirectory() ??
            await getApplicationDocumentsDirectory();
      }
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      final safeNo = assignment.assignmentNumber.replaceAll(
        RegExp(r'[^A-Za-z0-9_-]'),
        '_',
      );
      final file = File('${targetDir.path}/Laporan_PIC_$safeNo.pdf');
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Laporan PDF tersimpan: ${file.uri.pathSegments.last}'),
          backgroundColor: AppColors.statusSuccess,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await OpenFilex.open(file.path);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.statusError,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorConstants.resolveError(e).message),
          backgroundColor: AppColors.statusError,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exportingIds.remove(assignment.id));
      }
    }
  }

  void _navigateToDetail(BuildContext context, Assignment assignment) {
    context.push('/assignments/${assignment.id}');
  }

  bool _isCompleted(Assignment assignment) {
    final userId = ref.read(currentUserProvider)?.id;
    return assignment.isCompletedForUser(userId);
  }

  List<Assignment> _filterAssignments(List<Assignment> assignments) {
    final isHistory = widget.mode == AssignmentListMode.history;
    return assignments.where((assignment) {
      final completed = _isCompleted(assignment);
      if (isHistory && !completed) return false;
      if (!isHistory && completed) return false;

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
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text(
          widget.mode == AssignmentListMode.history
              ? 'Riwayat Tugas'
              : 'Tugas Aktif',
          style: AppTypography.headlineMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        actions: [
          assignmentsAsync.maybeWhen(
            data: (list) {
              final isHistory = widget.mode == AssignmentListMode.history;
              final count = list
                  .where((a) => isHistory ? _isCompleted(a) : !_isCompleted(a))
                  .length;
              return Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: AppRadius.borderPill,
                    ),
                    child: Text(
                      isHistory ? '$count Selesai' : '$count Aktif',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          IconButton(
            icon: const GtdIcon(
              AppIcons.refresh,
              size: 20,
              color: AppColors.textPrimary,
            ),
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
              final isHistory = widget.mode == AssignmentListMode.history;
              final modeScoped = assignments
                  .where((a) => isHistory ? _isCompleted(a) : !_isCompleted(a))
                  .toList();
              if (modeScoped.isEmpty) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: AppSpacing.paddingLg,
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height * 0.62,
                    child: Center(
                      child: GtdEmptyState(
                        title: isHistory
                            ? 'Belum Ada Riwayat'
                            : 'Tidak Ada Tugas Aktif',
                        description: isHistory
                            ? 'Tugas pengiriman yang sudah selesai akan muncul di sini.'
                            : 'Semua tugas Anda saat ini sudah selesai. Tarik ke bawah untuk memperbarui daftar.',
                      ),
                    ),
                  ),
                );
              }

              final filtered = _filterAssignments(assignments);
              final totalItemCount = filtered.length;

              return Column(
                children: [
                  // Search & Quick Filter Bar on clean white background
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      4,
                      AppSpacing.md,
                      12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Soft rounded Search Bar
                        Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F6F8),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (val) {
                              setState(() {
                                _searchQuery = val.trim();
                              });
                            },
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 12,
                              color: AppColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              filled: false,
                              hintText: 'Cari nomor shipment, kargo, tujuan...',
                              hintStyle: AppTypography.bodyMedium.copyWith(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                              prefixIcon: const Icon(
                                AppIcons.search,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        AppIcons.close,
                                        size: 16,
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
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),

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
                                  const GtdIconBadge(
                                    icon: AppIcons.searchOff,
                                    color: AppColors.textSecondary,
                                    backgroundColor: Color(0xFFF5F6F8),
                                    size: 52,
                                    iconSize: 24,
                                    borderRadius: 16,
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'Shipment Tidak Ditemukan',
                                    style: AppTypography.titleMedium.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Tidak ada shipment yang sesuai dengan filter atau kata kunci.',
                                    textAlign: TextAlign.center,
                                    style: AppTypography.bodySmall.copyWith(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              0,
                              AppSpacing.md,
                              AppSpacing.md,
                            ),
                            itemCount: totalItemCount,
                            itemBuilder: (context, index) {
                              final assignment = filtered[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: AssignmentCard(
                                  assignment: assignment,
                                  onTap: () =>
                                      _navigateToDetail(context, assignment),
                                  onExportPdf: isHistory
                                      ? () => _exportAssignmentPdf(assignment)
                                      : null,
                                  isExporting: _exportingIds.contains(
                                    assignment.id,
                                  ),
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
                title: ErrorConstants.resolveError(err).title,
                message: ErrorConstants.resolveError(err).message,
                onRetry: () => ref.invalidate(assignmentListProvider),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
