import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../assignments/domain/entities/packing_list_progress.dart';
import '../../../assignments/presentation/providers/packing_list_progress_providers.dart';
import '../../domain/entities/discharge_session_entity.dart';
import '../../domain/entities/packing_list_item.dart';
import '../providers/report_providers.dart';
import '../screens/discharge_session_detail_screen.dart';
import 'searchable_packing_list_picker.dart';

/// Per-session unloading report manager for Tongkang Step 1 (`bongkar_mv`) and Step 2 (`discharge_port`).
class DischargeSessionManagerWidget extends ConsumerStatefulWidget {
  const DischargeSessionManagerWidget({
    super.key,
    required this.sessionId,
    required this.checkpointId,
    required this.movementId,
    required this.allocatedQuantity,
    required this.photoFieldKey,
    this.unit = 'TON',
    this.enabled = true,
  });

  final String sessionId;
  final String checkpointId;
  final String movementId;
  final double allocatedQuantity;
  final String photoFieldKey;
  final String unit;
  final bool enabled;

  @override
  ConsumerState<DischargeSessionManagerWidget> createState() =>
      _DischargeSessionManagerWidgetState();
}

class _DischargeSessionManagerWidgetState
    extends ConsumerState<DischargeSessionManagerWidget> {
  bool _isBusy = false;
  String? _conflictMessage;
  List<DischargeSessionWarning> _warnings = const [];
  final Set<String> _expandedSessionIds = {};

  ({String sessionId, String checkpointId, String movementId}) get _key => (
        sessionId: widget.sessionId,
        checkpointId: widget.checkpointId,
        movementId: widget.movementId,
      );

  void _refresh() {
    ref.invalidate(dischargeSessionsOverviewProvider(_key));
    ref.invalidate(
      checkpointPackingListProgressProvider((
        sessionId: widget.sessionId,
        checkpointId: widget.checkpointId,
      )),
    );
  }

  void _handleApiError(Object err) {
    if (!mounted) return;
    if (err is ApiException && (err.isConflict || err.errorCode == 'VERSION_CONFLICT')) {
      setState(() {
        _conflictMessage = err.message.isNotEmpty
            ? err.message
            : 'Versi sesi bongkar telah berubah oleh PIC lain. Silakan muat ulang.';
      });
      return;
    }
    final msg = err is ApiException
        ? err.message
        : err.toString().replaceFirst('Exception: ', '');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
    );
  }

  Future<void> _createQuickSession() async {
    setState(() {
      _isBusy = true;
      _conflictMessage = null;
    });
    try {
      final res = await ref.read(reportRepositoryProvider).createDischargeSession(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
          );
      if (!mounted) return;
      setState(() => _warnings = res.warnings);
      _refresh();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openSessionDetail(
    DischargeSessionEntity session,
    String effectiveUnit,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DischargeSessionDetailScreen(
          sessionId: widget.sessionId,
          checkpointId: widget.checkpointId,
          movementId: widget.movementId,
          dischargeSessionId: session.id,
          photoFieldKey: widget.photoFieldKey,
          unit: effectiveUnit,
          enabled: widget.enabled,
        ),
      ),
    );
    if (mounted) _refresh();
  }

  Future<void> _openNewSessionDialog(List<PackingListItem> packingItems) async {
    final notesCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    PackingListItem? selectedItem =
        packingItems.length == 1 ? packingItems.first : null;
    bool addInitialItem = packingItems.isNotEmpty;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
              Text(
                'Buka Sesi Bongkar Baru',
                style: AppTypography.headlineMedium.copyWith(fontSize: 16),
              ),
              const SizedBox(height: AppSpacing.md),
              if (packingItems.isNotEmpty) ...[
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Langsung catat barang awal', style: TextStyle(fontSize: 13)),
                  value: addInitialItem,
                  onChanged: (v) => setModalState(() => addInitialItem = v),
                ),
              ],
              if (addInitialItem || packingItems.isEmpty) ...[
                if (packingItems.isNotEmpty)
                  SearchablePackingListPicker(
                    items: packingItems,
                    selectedItem: selectedItem,
                    hintText: 'Pilih barang packing list (opsional)',
                    onChanged: (val) => setModalState(() => selectedItem = val),
                  ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Jumlah (${selectedItem?.unit ?? widget.unit})',
                    hintText: 'Contoh: 12.5',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Catatan Sesi (Opsional)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: GtdButton(
                      label: 'Buka Sesi',
                      onPressed: () => Navigator.pop(ctx, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    final parsedQty = double.tryParse(qtyCtrl.text.trim().replaceAll(',', '.'));
    final items = <Map<String, dynamic>>[];
    if (parsedQty != null && parsedQty > 0) {
      items.add({
        if (selectedItem != null) 'packing_list_item_id': selectedItem!.id,
        'quantity': parsedQty,
        'unit': selectedItem?.unit ?? widget.unit,
      });
    }

    setState(() {
      _isBusy = true;
      _conflictMessage = null;
    });
    try {
      final res = await ref.read(reportRepositoryProvider).createDischargeSession(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
            items: items,
            notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _warnings = res.warnings;
        _expandedSessionIds.add(res.session.id);
      });
      _refresh();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openItemModal(
    DischargeSessionEntity session,
    List<PackingListItem> packingItems, {
    DischargeSessionItemLogEntity? replaceLog,
  }) async {
    final qtyCtrl = TextEditingController(
      text: replaceLog != null ? replaceLog.quantity.toString() : '',
    );
    final notesCtrl = TextEditingController(text: replaceLog?.notes ?? '');
    PackingListItem? selectedItem;
    if (replaceLog?.packingListItemId != null) {
      for (final p in packingItems) {
        if (p.id == replaceLog!.packingListItemId) {
          selectedItem = p;
          break;
        }
      }
    } else if (packingItems.length == 1) {
      selectedItem = packingItems.first;
    }

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
              Text(
                replaceLog != null ? 'Ubah Item Sesi #${session.sessionNumber}' : 'Tambah Barang ke Sesi #${session.sessionNumber}',
                style: AppTypography.headlineMedium.copyWith(fontSize: 16),
              ),
              const SizedBox(height: AppSpacing.md),
              if (packingItems.isNotEmpty) ...[
                SearchablePackingListPicker(
                  items: packingItems,
                  selectedItem: selectedItem,
                  hintText: 'Pilih barang packing list (opsional)',
                  onChanged: (val) => setModalState(() => selectedItem = val),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              TextField(
                controller: qtyCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Jumlah (${selectedItem?.unit ?? replaceLog?.unit ?? widget.unit})',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Catatan Item (Opsional)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: GtdButton(
                      label: replaceLog != null ? 'Simpan Perubahan' : 'Tambahkan',
                      onPressed: () => Navigator.pop(ctx, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    final parsedQty = double.tryParse(qtyCtrl.text.trim().replaceAll(',', '.'));
    if (parsedQty == null || parsedQty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan jumlah lebih dari 0.')),
      );
      return;
    }

    setState(() {
      _isBusy = true;
      _conflictMessage = null;
    });
    try {
      final repo = ref.read(reportRepositoryProvider);
      final payload = {
        if (selectedItem != null) 'packing_list_item_id': selectedItem!.id,
        'quantity': parsedQty,
        'unit': selectedItem?.unit ?? replaceLog?.unit ?? widget.unit,
        if (notesCtrl.text.trim().isNotEmpty) 'notes': notesCtrl.text.trim(),
      };
      final res = replaceLog != null
          ? await repo.updateDischargeSessionItems(
              sessionId: widget.sessionId,
              checkpointId: widget.checkpointId,
              movementId: widget.movementId,
              dischargeSessionId: session.id,
              baseVersion: session.version,
              replaceItems: [
                {'log_id': replaceLog.id, ...payload},
              ],
            )
          : await repo.updateDischargeSessionItems(
              sessionId: widget.sessionId,
              checkpointId: widget.checkpointId,
              movementId: widget.movementId,
              dischargeSessionId: session.id,
              baseVersion: session.version,
              addItems: [payload],
            );
      if (!mounted) return;
      setState(() => _warnings = res.warnings);
      _refresh();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _pickAndUploadPhoto(DischargeSessionEntity session) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    if (picked == null || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final photo = await ref.read(reportRepositoryProvider).uploadDischargeSessionPhoto(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
            dischargeSessionId: session.id,
            fieldKey: widget.photoFieldKey,
            filePath: picked.path,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            photo.lateUpload
                ? 'Foto susulan berhasil diunggah ke Sesi #${session.sessionNumber}.'
                : 'Foto berhasil diunggah ke Sesi #${session.sessionNumber}.',
          ),
        ),
      );
      _refresh();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _closeSession(DischargeSessionEntity session) async {
    setState(() {
      _isBusy = true;
      _conflictMessage = null;
    });
    try {
      final res = await ref.read(reportRepositoryProvider).closeDischargeSession(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
            dischargeSessionId: session.id,
            baseVersion: session.version,
          );
      if (!mounted) return;
      setState(() => _warnings = res.warnings);
      _refresh();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _voidSession(DischargeSessionEntity session) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Batalkan Sesi #${session.sessionNumber}?'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Alasan pembatalan (min. 5 karakter)',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Konfirmasi Void')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isBusy = true;
      _conflictMessage = null;
    });
    try {
      await ref.read(reportRepositoryProvider).voidDischargeSession(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
            dischargeSessionId: session.id,
            baseVersion: session.version,
            voidReason: reasonCtrl.text.trim(),
          );
      _refresh();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _finishBongkar() async {
    setState(() => _isBusy = true);
    try {
      await ref.read(reportRepositoryProvider).finishBongkar(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
          );
      _refresh();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _reopenBongkar() async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buka Kembali Proses Bongkar?'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Alasan buka kembali (min. 5 karakter)',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Buka Kembali')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await ref.read(reportRepositoryProvider).reopenBongkar(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
            reopenReason: reasonCtrl.text.trim(),
          );
      _refresh();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(reportRepositoryProvider);
    if (!repo.supportsDischargeSessions) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: Colors.amber.shade300),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HugeIcon(icon: HugeIcons.strokeRoundedAlertCircle, color: Colors.amber.shade800, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LAPORAN BONGKAR PER SESI (MODE ONLINE)',
                    style: AppTypography.labelSmall.copyWith(
                      color: Colors.amber.shade900,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Laporan bongkar per sesi belum tersedia pada mode Offline. Aktifkan mode Online untuk membuka, menambah item, menutup, atau menyelesaikan sesi bongkar.',
                    style: AppTypography.bodySmall.copyWith(color: Colors.black87),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final overviewAsync = ref.watch(dischargeSessionsOverviewProvider(_key));
    final packingAsync = ref.watch(packingListItemsProvider(widget.sessionId));
    final packingItems = packingAsync.valueOrNull ?? const <PackingListItem>[];
    final progressAsync = ref.watch(
      checkpointPackingListProgressProvider((
        sessionId: widget.sessionId,
        checkpointId: widget.checkpointId,
      )),
    );
    final packingProgress = progressAsync.valueOrNull;

    return overviewAsync.when(
      loading: () => Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (err, _) => Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              err.toString().replaceFirst('UnsupportedError: ', ''),
              style: AppTypography.bodySmall.copyWith(color: Colors.red.shade700),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton.icon(
              onPressed: _refresh,
              icon: const HugeIcon(icon: HugeIcons.strokeRoundedRefresh, size: 16, color: AppColors.primary),
              label: const Text('Muat Ulang'),
            ),
          ],
        ),
      ),
      data: (overview) {
        String fmtQty(double v) =>
            v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2);
        final effectiveUnit =
            (packingProgress?.overall.unit?.trim().isNotEmpty ?? false)
            ? packingProgress!.overall.unit!.trim()
            : (packingItems.isNotEmpty &&
                      packingItems.first.unit.trim().isNotEmpty
                  ? packingItems.first.unit.trim()
                  : widget.unit);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── CARD MASTER (Terpisah dari daftar card sesi) ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PROGRES BONGKAR PER SESI',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 10,
                                letterSpacing: 0.5,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Total ${fmtQty(overview.totalQuantity)} $effectiveUnit',
                              style: AppTypography.titleMedium.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _BongkarBadge(status: overview.bongkarStatus),
                    ],
                  ),
                  if (packingProgress != null) ...[
                    const SizedBox(height: 12),
                    _buildDynamicCargoTarget(
                      packingProgress,
                      overview.totalQuantity,
                      fmtQty,
                    ),
                  ],
                  if (_conflictMessage != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.secondarySoft,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: AppColors.secondary.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        children: [
                          const HugeIcon(
                            icon: HugeIcons.strokeRoundedAlertCircle,
                            color: AppColors.statusWarning,
                            size: 18,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              _conflictMessage!,
                              style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setState(() => _conflictMessage = null);
                              _refresh();
                            },
                            child: const Text('Muat Ulang'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (widget.enabled) ...[
                    () {
                      final activePlItems =
                          packingProgress?.items
                              .where((i) => i.isActive)
                              .toList() ??
                          const [];
                      final allPackingListFulfilled =
                          activePlItems.isNotEmpty &&
                          activePlItems.every(
                            (i) => i.availableQuantity <= 0.0001,
                          );
                      final hasEmptyOpenSession = overview.sessions.any(
                        (s) =>
                            s.isOpen &&
                            !s.isVoided &&
                            s.items.where((i) => !i.isVoided).isEmpty &&
                            s.photos.isEmpty,
                      );
                      final showOpenNew =
                          overview.bongkarStatus != 'FINISHED' &&
                          !allPackingListFulfilled;

                      if (!showOpenNew) {
                        return const SizedBox.shrink();
                      }

                      return Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            OutlinedButton.icon(
                              onPressed: (_isBusy || hasEmptyOpenSession)
                                  ? null
                                  : _createQuickSession,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                backgroundColor: Colors.white,
                                side: const BorderSide(
                                  color: AppColors.border,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                  horizontal: 12,
                                ),
                              ),
                              icon: HugeIcon(
                                icon: HugeIcons.strokeRoundedAddCircle,
                                size: 17,
                                color: (_isBusy || hasEmptyOpenSession)
                                    ? AppColors.textMuted
                                    : AppColors.primary,
                              ),
                              label: const Text(
                                'Buka Sesi Bongkar Baru',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (hasEmptyOpenSession) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Lengkapi atau batalkan sesi kosong yang sedang berjalan sebelum membuka sesi baru.',
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }(),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── DAFTAR CARD SESI (Terpisah dari Card Master) ──
            if (overview.sessions.isEmpty && overview.legacyNotes == null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'Belum ada sesi bongkar. Ketuk "Buka Sesi Bongkar Baru" untuk memulai.',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
              ),

            ...overview.sessions.map((s) {
              final activeItemsCount = s.items.where((i) => !i.isVoided).length;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: s.isVoided
                        ? AppColors.statusError.withValues(alpha: 0.35)
                        : AppColors.border,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _openSessionDetail(s, effectiveUnit),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Sesi ${s.sessionNumber}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: AppColors.textPrimary,
                                  decoration: s.isVoided ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _SessionStatusChip(session: s),
                              const Spacer(),
                              Text(
                                '${fmtQty(s.totalQuantity)} $effectiveUnit',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const HugeIcon(
                                icon: HugeIcons.strokeRoundedArrowRight01,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$activeItemsCount barang · ${s.photos.length} foto',
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (s.formattedTimeRange != null) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const HugeIcon(
                                  icon: HugeIcons.strokeRoundedClock01,
                                  size: 13,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    s.formattedTimeRange!,
                                    style: AppTypography.bodySmall.copyWith(
                                      fontSize: 11.5,
                                      color: AppColors.textMuted,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (s.isVoided && s.voidReason != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Dibatalkan: ${s.voidReason}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.statusErrorDark,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),

            if (overview.legacyNotes != null)
              Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                elevation: 0,
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: ExpansionTile(
                  title: Text(
                    overview.legacyNotes!.label,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${overview.legacyNotes!.items.length} catatan · ${overview.legacyNotes!.totalQuantity}',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: overview.legacyNotes!.items
                      .map((item) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(item.displayTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            subtitle: item.displaySubtitle != null
                                ? Text(item.displaySubtitle!, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))
                                : null,
                            trailing: Text('${item.quantity} ${item.unit}', style: const TextStyle(fontSize: 12)),
                          ))
                      .toList(),
                ),
              ),
          ],
        );
      },
    );
  }
  void _showMovementManifestSheet(
    PackingListProgress progress,
    Map<String, MovementManifestItem> manifest,
    String Function(double) fmtQty,
  ) {
    final itemsById = {for (final item in progress.items) item.id: item};
    final rows = manifest.entries
        .map((e) => (item: itemsById[e.key], itemId: e.key, entry: e.value))
        .toList()
      ..sort((a, b) {
        final lineA = a.item?.lineNo ?? 999999;
        final lineB = b.item?.lineNo ?? 999999;
        return lineA.compareTo(lineB);
      });

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final screenHeight = MediaQuery.sizeOf(ctx).height;
        final sheetHeight = (screenHeight * 0.72).clamp(320.0, 620.0);

        return SizedBox(
          height: sheetHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 8),
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: AppRadius.borderPill,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Muatan Tongkang dari Tahap 1',
                            style: AppTypography.titleMedium.copyWith(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${rows.length} barang terdaftar di armada ini',
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: AppColors.borderSubtle),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(
                    height: 16,
                    thickness: 1,
                    color: AppColors.borderSubtle,
                  ),
                  itemBuilder: (_, index) {
                    final row = rows[index];
                    final item = row.item;
                    final m = row.entry;
                    final unit = item?.unit ?? widget.unit;
                    final title = item?.displayTitle ?? row.itemId;
                    final subtitle = item?.displaySubtitle;
                    final isDone = m.remainingQuantity <= 0.0001;

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: AppTypography.bodyMedium.copyWith(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (subtitle != null && subtitle.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  subtitle,
                                  style: AppTypography.bodySmall.copyWith(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const SizedBox(height: 2),
                              Text(
                                'Dimuat ${fmtQty(m.loadedQuantity)} $unit · Dibongkar ${fmtQty(m.dischargedQuantity)} $unit',
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isDone
                                ? AppColors.primary
                                : const Color(0xFFF8FAFC),
                            borderRadius: AppRadius.borderPill,
                            border: isDone
                                ? null
                                : Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            isDone
                                ? 'Selesai'
                                : 'Sisa ${fmtQty(m.remainingQuantity)} $unit',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isDone
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDynamicCargoTarget(
    PackingListProgress progress,
    double currentSessionTotal,
    String Function(double) fmtQty,
  ) {
    final manifest = progress.manifestForMovement(widget.movementId);
    if (manifest != null && manifest.isNotEmpty) {
      final itemsById = {for (final item in progress.items) item.id: item};
      final units = manifest.keys
          .map((id) => itemsById[id]?.unit.trim().toUpperCase())
          .whereType<String>()
          .where((u) => u.isNotEmpty)
          .toSet();
      final isSingleUnit = units.length <= 1;
      final manifestUnit = manifest.keys
              .map((id) => itemsById[id]?.unit.trim())
              .whereType<String>()
              .where((u) => u.isNotEmpty)
              .firstOrNull ??
          ((progress.overall.unit?.trim().isNotEmpty ?? false)
              ? progress.overall.unit!.trim()
              : widget.unit);

      final manifestLoadedTotal = manifest.values.fold<double>(
        0.0,
        (sum, m) => sum + m.loadedQuantity,
      );
      final doneItemCount = manifest.values
          .where((m) => m.remainingQuantity <= 0.0001)
          .length;
      final isOverTarget = isSingleUnit &&
          manifestLoadedTotal > 0 &&
          currentSessionTotal > manifestLoadedTotal + 0.0001;
      final remainingQty = isSingleUnit
          ? (manifestLoadedTotal - currentSessionTotal)
              .clamp(0.0, double.infinity)
          : 0.0;
      final excessQty = isSingleUnit
          ? (currentSessionTotal - manifestLoadedTotal)
              .clamp(0.0, double.infinity)
          : 0.0;
      final ratio = isSingleUnit
          ? (manifestLoadedTotal > 0
              ? (currentSessionTotal / manifestLoadedTotal).clamp(0.0, 1.0)
              : 0.0)
          : (manifest.isNotEmpty
              ? (doneItemCount / manifest.length).clamp(0.0, 1.0)
              : 0.0);

      final leftLabel = isSingleUnit
          ? 'Muatan Tongkang · ${fmtQty(manifestLoadedTotal)} $manifestUnit (${manifest.length} item)'
          : 'Muatan Tongkang · ${manifest.length} item dari Tahap 1';
      final rightLabel = isSingleUnit
          ? (isOverTarget
              ? 'Melebihi +${fmtQty(excessQty)} $manifestUnit'
              : (remainingQty <= 0.0001
                  ? 'Selesai'
                  : 'Sisa ${fmtQty(remainingQty)} $manifestUnit'))
          : '$doneItemCount dari ${manifest.length} selesai';

      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOverTarget
                ? AppColors.statusError.withValues(alpha: 0.4)
                : AppColors.borderSubtle,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    leftLabel,
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  rightLabel,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isOverTarget
                        ? AppColors.statusErrorDark
                        : AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: AppRadius.borderPill,
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor: AppColors.borderSubtle,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOverTarget ? AppColors.statusError : AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Divider(
              height: 1,
              thickness: 1,
              color: AppColors.borderSubtle,
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _showMovementManifestSheet(progress, manifest, fmtQty),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Lihat ${manifest.length} barang muatan dari Tahap 1',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final totalArmadas = progress.movements.length;
    final overall = progress.overall;

    if (overall.calculationMode == 'single_unit' &&
        overall.totalQuantity != null &&
        overall.totalQuantity! > 0) {
      final totalPl = overall.totalQuantity!;
      final plUnit = (overall.unit?.trim().isNotEmpty ?? false)
          ? overall.unit!.trim()
          : widget.unit;

      final otherReported = progress.movements
          .where((m) => m.id != widget.movementId)
          .fold<double>(0.0, (sum, m) => sum + m.reportedQuantity);

      final maxReceivable = totalArmadas <= 1
          ? totalPl
          : (totalPl - otherReported).clamp(0.0, double.infinity);

      final isOverTarget = currentSessionTotal > maxReceivable + 0.0001;
      final remaining = (maxReceivable - currentSessionTotal).clamp(
        0.0,
        double.infinity,
      );
      final excess = (currentSessionTotal - maxReceivable).clamp(
        0.0,
        double.infinity,
      );
      final ratio = maxReceivable > 0
          ? (currentSessionTotal / maxReceivable).clamp(0.0, 1.0)
          : 0.0;

      final targetLabel = totalArmadas <= 1
          ? '1 armada · Target ${fmtQty(maxReceivable)} $plUnit'
          : '$totalArmadas armada · Maks. angkut ${fmtQty(maxReceivable)} $plUnit';

      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOverTarget
                ? AppColors.statusError.withValues(alpha: 0.4)
                : AppColors.borderSubtle,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    targetLabel,
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isOverTarget
                      ? 'Melebihi +${fmtQty(excess)} $plUnit'
                      : 'Sisa ${fmtQty(remaining)} $plUnit',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isOverTarget
                        ? AppColors.statusErrorDark
                        : AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: AppRadius.borderPill,
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor: AppColors.borderSubtle,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOverTarget ? AppColors.statusError : AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final activeItems = progress.items.where((i) => i.isActive).toList();
    if (activeItems.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            totalArmadas <= 1
                ? 'Sisa Muatan Packing List (1 Armada)'
                : 'Sisa Muatan Packing List ($totalArmadas Armada)',
            style: AppTypography.labelSmall.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          ...activeItems.take(4).map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.displayTitle,
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (item.displaySubtitle != null)
                              Text(
                                item.displaySubtitle!,
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 10.5,
                                  color: AppColors.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Sisa ${fmtQty(item.remainingQuantity)} dari ${fmtQty(item.totalQuantity)} ${item.unit}',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _BongkarBadge extends StatelessWidget {
  const _BongkarBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final upper = status.toUpperCase();
    final (label, bg, fg, border) = switch (upper) {
      'FINISHED' => (
        'Selesai Bongkar',
        AppColors.primary,
        Colors.white,
        null as Border?,
      ),
      'IN_PROGRESS' => (
        'Dalam Proses',
        AppColors.secondarySoft,
        AppColors.statusWarning,
        Border.all(color: AppColors.secondary.withValues(alpha: 0.55)),
      ),
      _ => (
        'Belum Mulai',
        Colors.white,
        AppColors.textSecondary,
        Border.all(color: AppColors.border),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.borderPill,
        border: border,
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _SessionStatusChip extends StatelessWidget {
  const _SessionStatusChip({required this.session});
  final DischargeSessionEntity session;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg, border) = session.isVoided
        ? (
            'Dibatalkan',
            Colors.white,
            AppColors.statusErrorDark,
            Border.all(color: AppColors.statusError.withValues(alpha: 0.35)),
          )
        : session.isOpen
            ? (
                'Berjalan',
                AppColors.secondarySoft,
                AppColors.statusWarning,
                Border.all(color: AppColors.secondary.withValues(alpha: 0.55)),
              )
            : (
                'Selesai',
                AppColors.primary,
                Colors.white,
                null as Border?,
              );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.borderPill,
        border: border,
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

/// Sticky elevated bottom action bar for discharge-session tasks (`Selesai Bongkar` / `Buka Kembali` / `Kembali`).
class DischargeSessionBottomActionBar extends ConsumerStatefulWidget {
  const DischargeSessionBottomActionBar({
    super.key,
    required this.sessionId,
    required this.checkpointId,
    required this.movementId,
    required this.enabled,
    required this.onBack,
  });

  final String sessionId;
  final String checkpointId;
  final String movementId;
  final bool enabled;
  final VoidCallback onBack;

  @override
  ConsumerState<DischargeSessionBottomActionBar> createState() =>
      _DischargeSessionBottomActionBarState();
}

class _DischargeSessionBottomActionBarState
    extends ConsumerState<DischargeSessionBottomActionBar> {
  bool _isBusy = false;

  ({String sessionId, String checkpointId, String movementId}) get _key => (
        sessionId: widget.sessionId,
        checkpointId: widget.checkpointId,
        movementId: widget.movementId,
      );

  void _refresh() {
    ref.invalidate(dischargeSessionsOverviewProvider(_key));
    ref.invalidate(
      checkpointPackingListProgressProvider((
        sessionId: widget.sessionId,
        checkpointId: widget.checkpointId,
      )),
    );
  }

  void _showError(Object err) {
    if (!mounted) return;
    final msg = err is ApiException
        ? err.message
        : err.toString().replaceFirst('Exception: ', '');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.statusError),
    );
  }

  Future<void> _finishBongkar() async {
    setState(() => _isBusy = true);
    try {
      await ref.read(reportRepositoryProvider).finishBongkar(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
          );
      _refresh();
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _reopenBongkar() async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final len = reasonCtrl.text.trim().length;
          final canConfirm = len >= 5;
          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 12,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: AppRadius.borderPill,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Buka Kembali Proses Bongkar?',
                    style: AppTypography.titleMedium.copyWith(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: reasonCtrl,
                    minLines: 2,
                    maxLines: 3,
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Alasan buka kembali (minimal 5 karakter)',
                      filled: true,
                      fillColor: Colors.white,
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
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          onPressed: canConfirm
                              ? () => Navigator.of(ctx).pop(true)
                              : null,
                          child: const Text('Buka Kembali'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await ref.read(reportRepositoryProvider).reopenBongkar(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
            reopenReason: reasonCtrl.text.trim(),
          );
      _refresh();
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final overview =
        ref.watch(dischargeSessionsOverviewProvider(_key)).valueOrNull;
    final showFinish = widget.enabled && (overview?.canFinishBongkar ?? false);
    final showReopen = widget.enabled && (overview?.canReopenBongkar ?? false);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          child: showFinish
              ? SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _isBusy ? null : _finishBongkar,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    icon: _isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const HugeIcon(
                            icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                            size: 18,
                            color: Colors.white,
                          ),
                    label: const Text(
                      'Selesai Bongkar',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              : showReopen
                  ? SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _isBusy ? null : _reopenBongkar,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.border),
                          shape: const StadiumBorder(),
                        ),
                        icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedLockPassword,
                          size: 17,
                          color: AppColors.primary,
                        ),
                        label: const Text(
                          'Buka Kembali Bongkar',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  : SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: widget.onBack,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Kembali',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
        ),
      ),
    );
  }
}
