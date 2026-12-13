import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../domain/entities/discharge_session_entity.dart';
import '../../domain/entities/packing_list_item.dart';
import '../providers/report_providers.dart';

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
                  DropdownButtonFormField<PackingListItem>(
                    value: selectedItem,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Barang Packing List (Opsional)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: packingItems
                        .map((p) => DropdownMenuItem(
                              value: p,
                              child: Text('${p.rawName} (${p.quantity} ${p.unit})', overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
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
                DropdownButtonFormField<PackingListItem>(
                  value: selectedItem,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Barang Packing List (Opsional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: packingItems
                      .map((p) => DropdownMenuItem(
                            value: p,
                            child: Text('${p.rawName} (${p.quantity} ${p.unit})', overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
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
            Icon(Icons.cloud_off_outlined, color: Colors.amber.shade800, size: 20),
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

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: overviewAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        error: (err, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              err.toString().replaceFirst('UnsupportedError: ', ''),
              style: AppTypography.bodySmall.copyWith(color: Colors.red.shade700),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Muat Ulang'),
            ),
          ],
        ),
        data: (overview) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header status + total
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LAPORAN BONGKAR PER SESI',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Total: ${overview.totalQuantity.toStringAsFixed(2)} ${widget.unit}',
                        style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  _BongkarBadge(status: overview.bongkarStatus),
                ],
              ),

              if (_conflictMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: Colors.amber.shade300),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 18),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          _conflictMessage!,
                          style: const TextStyle(fontSize: 12, color: Colors.black87),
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

              if (_warnings.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                ..._warnings.map((w) => Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Text(
                        w.message,
                        style: TextStyle(fontSize: 11.5, color: Colors.orange.shade900),
                      ),
                    )),
              ],

              const SizedBox(height: AppSpacing.sm),

              // Sessions list
              if (overview.sessions.isEmpty && overview.legacyNotes == null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Text(
                    'Belum ada sesi bongkar. Ketuk "Buka Sesi Bongkar Baru" untuk memulai.',
                    style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
                ),

              ...overview.sessions.map((s) {
                final expanded = _expandedSessionIds.contains(s.id) || s.isOpen;
                return Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: BorderSide(
                      color: s.isVoided ? Colors.red.shade200 : AppColors.border,
                    ),
                  ),
                  child: ExpansionTile(
                    initiallyExpanded: expanded,
                    onExpansionChanged: (v) {
                      setState(() {
                        if (v) {
                          _expandedSessionIds.add(s.id);
                        } else {
                          _expandedSessionIds.remove(s.id);
                        }
                      });
                    },
                    title: Row(
                      children: [
                        Text(
                          'Sesi #${s.sessionNumber}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            decoration: s.isVoided ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _SessionStatusChip(session: s),
                        const Spacer(),
                        Text(
                          '${s.totalQuantity.toStringAsFixed(2)} ${widget.unit}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    children: [
                      if (s.isVoided && s.voidReason != null)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Text(
                            'Dibatalkan: ${s.voidReason}',
                            style: TextStyle(fontSize: 11.5, color: Colors.red.shade800),
                          ),
                        ),
                      ...s.items.map((item) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              item.itemName,
                              style: TextStyle(
                                fontSize: 12.5,
                                decoration: item.isVoided ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            subtitle: item.isModified
                                ? const Text('diubah', style: TextStyle(fontSize: 10.5, color: Colors.orange))
                                : null,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${item.quantity} ${item.unit}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12.5,
                                    decoration: item.isVoided ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                                if (widget.enabled && s.isOpen && !item.isVoided)
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 16),
                                    onPressed: _isBusy
                                        ? null
                                        : () => _openItemModal(s, packingItems, replaceLog: item),
                                  ),
                              ],
                            ),
                          )),
                      if (s.photos.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: s.photos
                                .map((p) => Chip(
                                      label: Text(
                                        p.lateUpload ? 'Foto (Susulan)' : 'Foto',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      avatar: const Icon(Icons.photo, size: 14),
                                    ))
                                .toList(),
                          ),
                        ),
                      ],
                      if (widget.enabled && !s.isVoided) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (s.isOpen)
                              OutlinedButton.icon(
                                onPressed: _isBusy ? null : () => _openItemModal(s, packingItems),
                                icon: const Icon(Icons.add, size: 15),
                                label: const Text('Tambah Barang', style: TextStyle(fontSize: 12)),
                              ),
                            OutlinedButton.icon(
                              onPressed: _isBusy ? null : () => _pickAndUploadPhoto(s),
                              icon: const Icon(Icons.camera_alt_outlined, size: 15),
                              label: Text(
                                s.isClosed ? 'Foto Susulan' : 'Tambah Foto',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            if (s.isOpen)
                              ElevatedButton(
                                onPressed: _isBusy ? null : () => _closeSession(s),
                                child: const Text('Tutup Sesi', style: TextStyle(fontSize: 12)),
                              ),
                            TextButton(
                              onPressed: _isBusy ? null : () => _voidSession(s),
                              style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
                              child: const Text('Void Sesi', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              }),

              if (overview.legacyNotes != null)
                Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  elevation: 0,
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
                              title: Text(item.itemName, style: const TextStyle(fontSize: 12)),
                              trailing: Text('${item.quantity} ${item.unit}', style: const TextStyle(fontSize: 12)),
                            ))
                        .toList(),
                  ),
                ),

              if (widget.enabled) ...[
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    if (overview.bongkarStatus != 'FINISHED')
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isBusy ? null : () => _openNewSessionDialog(packingItems),
                          icon: const Icon(Icons.add_circle_outline, size: 17),
                          label: const Text('Buka Sesi Bongkar Baru'),
                        ),
                      ),
                    if (overview.canFinishBongkar) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isBusy ? null : _finishBongkar,
                          icon: const Icon(Icons.check_circle_outline, size: 17),
                          label: const Text('Selesai Bongkar'),
                        ),
                      ),
                    ],
                    if (overview.canReopenBongkar)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isBusy ? null : _reopenBongkar,
                          icon: const Icon(Icons.lock_open, size: 17),
                          label: const Text('Buka Kembali Bongkar'),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          );
        },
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
    final (label, color) = switch (upper) {
      'FINISHED' => ('Selesai Bongkar', Colors.green),
      'IN_PROGRESS' => ('Dalam Proses', Colors.amber.shade800),
      _ => ('Belum Mulai', Colors.grey.shade600),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}

class _SessionStatusChip extends StatelessWidget {
  const _SessionStatusChip({required this.session});
  final DischargeSessionEntity session;

  @override
  Widget build(BuildContext context) {
    final (label, color) = session.isVoided
        ? ('Dibatalkan', Colors.red)
        : session.isOpen
            ? ('OPEN', Colors.orange)
            : ('CLOSED', Colors.green);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
