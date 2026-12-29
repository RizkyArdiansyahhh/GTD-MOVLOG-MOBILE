import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/services/photo_picker_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../assignments/presentation/providers/packing_list_progress_providers.dart';
import '../../domain/entities/discharge_session_entity.dart';
import '../../domain/entities/packing_list_item.dart';
import '../providers/report_providers.dart';
import '../widgets/packing_list_multi_select_sheet.dart';
import '../widgets/searchable_packing_list_picker.dart';

/// Dedicated detail route for a single [DischargeSessionEntity].
class DischargeSessionDetailScreen extends ConsumerStatefulWidget {
  const DischargeSessionDetailScreen({
    super.key,
    required this.sessionId,
    required this.checkpointId,
    required this.movementId,
    required this.dischargeSessionId,
    required this.photoFieldKey,
    this.unit = 'Unit',
    this.enabled = true,
  });

  final String sessionId;
  final String checkpointId;
  final String movementId;
  final String dischargeSessionId;
  final String photoFieldKey;
  final String unit;
  final bool enabled;

  @override
  ConsumerState<DischargeSessionDetailScreen> createState() =>
      _DischargeSessionDetailScreenState();
}

class _DischargeSessionDetailScreenState
    extends ConsumerState<DischargeSessionDetailScreen> {
  final PhotoPickerService _photoPicker = PhotoPickerService();
  final ScrollController _itemsScrollController = ScrollController();
  bool _isBusy = false;
  String? _conflictMessage;

  @override
  void dispose() {
    _itemsScrollController.dispose();
    super.dispose();
  }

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
    if (err is ApiException &&
        (err.isConflict || err.errorCode == 'VERSION_CONFLICT')) {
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

  Future<void> _openMultiAddItems(
    DischargeSessionEntity session,
    List<PackingListItem> packingItems,
  ) async {
    if (packingItems.isEmpty) {
      await _openItemModal(session, packingItems);
      return;
    }

    var progress = ref
        .read(
          checkpointPackingListProgressProvider((
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
          )),
        )
        .valueOrNull;
    if (progress == null) {
      try {
        progress = await ref.read(
          checkpointPackingListProgressProvider((
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
          )).future,
        );
      } catch (_) {
        progress = null;
      }
      if (!mounted) return;
    }

    double remainingForItem(PackingListItem item) {
      if (progress == null) return item.quantity;
      final match = progress.items
          .where((pi) => pi.id == item.id)
          .firstOrNull;
      if (match == null) return item.quantity;
      return match.availableQuantity.clamp(0.0, double.infinity);
    }

    final availableItems = packingItems
        .where((item) => remainingForItem(item) > 0.0001)
        .toList();

    if (availableItems.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua barang di packing list sudah selesai diangkut.'),
        ),
      );
      return;
    }

    final manifest = progress?.manifestForMovement(widget.movementId);
    final preferredItemIds = manifest?.entries
        .where((e) => e.value.remainingQuantity > 0.0001)
        .map((e) => e.key)
        .toSet();

    final picked = await showPackingListMultiSelectSheet(
      context,
      items: availableItems,
      maxQuantityFor: remainingForItem,
      preferredItemIds:
          (preferredItemIds != null && preferredItemIds.isNotEmpty)
          ? preferredItemIds
          : null,
      preferredTabLabel: 'Muatan Tongkang Ini',
      preferredMaxQuantityFor: manifest == null
          ? null
          : (item) {
              final mEntry = manifest[item.id];
              final sessionRem = remainingForItem(item);
              if (mEntry == null || mEntry.remainingQuantity <= 0) {
                return sessionRem;
              }
              return mEntry.remainingQuantity < sessionRem
                  ? mEntry.remainingQuantity
                  : sessionRem;
            },
      title: 'Tambah Barang ke Sesi',
      submitPrefix: 'Tambahkan',
    );

    if (picked == null || picked.isEmpty || !mounted) return;

    setState(() {
      _isBusy = true;
      _conflictMessage = null;
    });
    try {
      final repo = ref.read(reportRepositoryProvider);
      final addPayloads = picked
          .map(
            (e) => {
              'packing_list_item_id': e.item.id,
              'quantity': e.quantity,
              'unit': e.item.unit,
            },
          )
          .toList();
      await repo.updateDischargeSessionItems(
        sessionId: widget.sessionId,
        checkpointId: widget.checkpointId,
        movementId: widget.movementId,
        dischargeSessionId: session.id,
        baseVersion: session.version,
        addItems: addPayloads,
      );
      if (!mounted) return;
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
    String fmtQty(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();

    var progress = ref
        .read(
          checkpointPackingListProgressProvider((
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
          )),
        )
        .valueOrNull;
    if (progress == null) {
      try {
        progress = await ref.read(
          checkpointPackingListProgressProvider((
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
          )).future,
        );
      } catch (_) {
        progress = null;
      }
      if (!mounted) return;
    }

    double? remainingForItem(PackingListItem item) {
      if (progress == null) return item.quantity;
      final match = progress.items
          .where((pi) => pi.id == item.id)
          .firstOrNull;
      if (match == null) return item.quantity;
      final editCredit = (replaceLog != null &&
              replaceLog.packingListItemId == item.id)
          ? replaceLog.quantity
          : 0.0;
      return (match.availableQuantity + editCredit).clamp(0.0, double.infinity);
    }

    final availableItems = packingItems.where((item) {
      final rem = remainingForItem(item);
      if (rem == null) return true;
      return rem > 0.0001 ||
          (replaceLog != null && replaceLog.packingListItemId == item.id);
    }).toList();

    PackingListItem? selectedItem = replaceLog?.packingListItemId != null
        ? availableItems
              .where((p) => p.id == replaceLog!.packingListItemId)
              .firstOrNull
        : (availableItems.length == 1 ? availableItems.first : null);
    final qtyCtrl = TextEditingController(
      text: replaceLog != null ? fmtQty(replaceLog.quantity) : '',
    );

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final activeUnit =
              selectedItem?.unit ?? replaceLog?.unit ?? widget.unit;
          final maxAvailable = selectedItem != null
              ? remainingForItem(selectedItem!)
              : null;
          final parsedQty = double.tryParse(
            qtyCtrl.text.trim().replaceAll(',', '.'),
          );
          final isZeroOrInvalid = parsedQty == null || parsedQty <= 0;
          final isExceeding = maxAvailable != null &&
              parsedQty != null &&
              parsedQty > maxAvailable + 0.0001;
          final isAllCompleted =
              packingItems.isNotEmpty && availableItems.isEmpty;
          final canSubmit = !isAllCompleted && !isZeroOrInvalid && !isExceeding;

          InputDecoration fieldDecoration({String? hint, String? errorText}) =>
              InputDecoration(
                hintText: hint,
                hintStyle: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 13.5,
                ),
                errorText: errorText,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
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
                    width: 1.5,
                  ),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.statusError),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.statusError,
                    width: 1.5,
                  ),
                ),
              );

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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        replaceLog != null
                            ? 'Ubah Item Sesi'
                            : 'Tambah Barang ke Sesi',
                        style: AppTypography.titleMedium.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      InkWell(
                        onTap: () => Navigator.of(ctx).pop(false),
                        borderRadius: BorderRadius.circular(10),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedCancel01,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (isAllCompleted) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const HugeIcon(
                            icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Semua barang di packing list sudah selesai diangkut.',
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ] else if (availableItems.isNotEmpty) ...[
                    Row(
                      children: [
                        Text(
                          'Barang Packing List',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '(Opsional)',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SearchablePackingListPicker(
                      items: availableItems,
                      selectedItem: selectedItem,
                      hintText: 'Cari atau pilih nomor marking',
                      trailingTextBuilder: (p) {
                        final rem = remainingForItem(p);
                        return rem != null
                            ? 'Sisa ${fmtQty(rem)} ${p.unit}'
                            : '${fmtQty(p.quantity)} ${p.unit}';
                      },
                      onChanged: (val) =>
                          setModalState(() => selectedItem = val),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    'Jumlah',
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: qtyCtrl,
                    enabled: !isAllCompleted,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    onChanged: (_) => setModalState(() {}),
                    decoration: fieldDecoration(
                      hint: 'Masukkan jumlah',
                      errorText: isExceeding
                          ? 'Melebihi sisa tersedia (${fmtQty(maxAvailable)} $activeUnit)'
                          : null,
                    ).copyWith(
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              activeUnit,
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (!isExceeding && maxAvailable != null && !isAllCompleted) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Tersedia: ${fmtQty(maxAvailable)} $activeUnit',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: GtdButton(
                      label: replaceLog != null
                          ? 'Simpan Perubahan'
                          : 'Tambahkan',
                      onPressed: canSubmit
                          ? () => Navigator.of(ctx).pop(true)
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (confirmed != true || !mounted) return;
    final qty = double.tryParse(qtyCtrl.text.trim().replaceAll(',', '.')) ?? 0;
    if (qty <= 0) return;

    setState(() {
      _isBusy = true;
      _conflictMessage = null;
    });
    try {
      final repo = ref.read(reportRepositoryProvider);
      final payload = {
        if (selectedItem != null) 'packing_list_item_id': selectedItem!.id,
        'quantity': qty,
        'unit': selectedItem?.unit ?? replaceLog?.unit ?? widget.unit,
      };
      if (replaceLog != null) {
        await repo.updateDischargeSessionItems(
          sessionId: widget.sessionId,
          checkpointId: widget.checkpointId,
          movementId: widget.movementId,
          dischargeSessionId: session.id,
          baseVersion: session.version,
          replaceItems: [
            {'log_id': replaceLog.id, ...payload},
          ],
        );
      } else {
        await repo.updateDischargeSessionItems(
          sessionId: widget.sessionId,
          checkpointId: widget.checkpointId,
          movementId: widget.movementId,
          dischargeSessionId: session.id,
          baseVersion: session.version,
          addItems: [payload],
        );
      }
      if (!mounted) return;
      _refresh();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _removeItem(
    DischargeSessionEntity session,
    DischargeSessionItemLogEntity item,
  ) async {
    String fmtQty(double v) =>
        v % 1 == 0 ? v.toInt().toString() : v.toString();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.statusErrorSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const HugeIcon(
                      icon: HugeIcons.strokeRoundedDelete02,
                      size: 20,
                      color: AppColors.statusErrorDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hapus Barang dari Sesi?',
                          style: AppTypography.titleMedium.copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.displayTitle} · ${fmtQty(item.quantity)} ${item.unit}',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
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
                      child: const Text(
                        'Batal',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.statusError,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text(
                        'Hapus',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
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

    setState(() {
      _isBusy = true;
      _conflictMessage = null;
    });
    try {
      await ref.read(reportRepositoryProvider).updateDischargeSessionItems(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
            dischargeSessionId: session.id,
            baseVersion: session.version,
            removeLogIds: [item.id],
          );
      if (!mounted) return;
      _refresh();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _uploadPhoto(DischargeSessionEntity session) async {
    final source = await showPhotoSourcePicker(context);
    if (source == null || !mounted) return;

    final picked = await () async {
      try {
        return await _photoPicker.pickPhoto(
          source: source,
          imageQuality: 85,
          maxWidth: 1600,
        );
      } on PhotoPickerException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.message),
              backgroundColor: AppColors.statusError,
            ),
          );
        }
        return null;
      }
    }();
    if (picked == null || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final photo = await ref
          .read(reportRepositoryProvider)
          .uploadDischargeSessionPhoto(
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
          backgroundColor: AppColors.primary,
          content: Text(
            photo.lateUpload
                ? 'Foto susulan berhasil diunggah ke Sesi ${session.sessionNumber}.'
                : 'Foto berhasil diunggah ke Sesi ${session.sessionNumber}.',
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

  Future<void> _confirmAndCloseSession(DischargeSessionEntity session) async {
    final hasPhotos = session.photos.isNotEmpty;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasPhotos
                      ? Icons.check_circle_outline_rounded
                      : Icons.photo_camera_outlined,
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                hasPhotos ? 'Tutup Sesi Bongkar?' : 'Tutup tanpa foto?',
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                hasPhotos
                    ? 'Sesi bongkar akan ditutup dan tidak dapat diubah lagi. Pastikan seluruh data kargo dan dokumentasi sudah sesuai.'
                    : 'Sesi ini belum memiliki dokumentasi foto. Foto bersifat opsional dan tetap dapat diunggah setelah sesi ditutup.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.border),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Batal'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: Text(hasPhotos ? 'Tutup Sesi' : 'Lanjutkan'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      await _closeSession(session);
    }
  }

  Future<void> _closeSession(DischargeSessionEntity session) async {
    setState(() {
      _isBusy = true;
      _conflictMessage = null;
    });
    try {
      await ref
          .read(reportRepositoryProvider)
          .closeDischargeSession(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
            dischargeSessionId: session.id,
            baseVersion: session.version,
          );
      if (!mounted) return;
      _refresh();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _voidSession(DischargeSessionEntity session) async {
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
          final trimmedLen = reasonCtrl.text.trim().length;
          final canConfirm = trimmedLen >= 5;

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
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.statusErrorSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: const HugeIcon(
                          icon: HugeIcons.strokeRoundedCancelCircle,
                          size: 20,
                          color: AppColors.statusErrorDark,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Batalkan Sesi ${session.sessionNumber}?',
                              style: AppTypography.titleMedium.copyWith(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Sesi yang dibatalkan tidak dihitung ke progres bongkar.',
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Alasan Pembatalan',
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: reasonCtrl,
                    minLines: 2,
                    maxLines: 3,
                    onChanged: (_) => setModalState(() {}),
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 13.5,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Contoh: Sesi terbuka tidak sengaja',
                      hintStyle: AppTypography.bodyMedium.copyWith(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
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
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  if (!canConfirm) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Minimal 5 karakter (saat ini $trimmedLen karakter).',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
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
                          child: const Text(
                            'Batal',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.statusError,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: AppColors.border,
                            disabledForegroundColor: AppColors.textMuted,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          onPressed: canConfirm
                              ? () => Navigator.of(ctx).pop(true)
                              : null,
                          child: const Text(
                            'Batalkan Sesi',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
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

    setState(() {
      _isBusy = true;
      _conflictMessage = null;
    });
    try {
      await ref
          .read(reportRepositoryProvider)
          .voidDischargeSession(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            movementId: widget.movementId,
            dischargeSessionId: session.id,
            baseVersion: session.version,
            voidReason: reasonCtrl.text.trim(),
          );
      _refresh();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      _handleApiError(e);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(dischargeSessionsOverviewProvider(_key));
    final packingAsync = ref.watch(packingListItemsProvider(widget.sessionId));
    // Keep checkpoint progress (including per-armada Step 2 manifest) alive and
    // synchronized while inside the detail screen.
    ref.watch(
      checkpointPackingListProgressProvider((
        sessionId: widget.sessionId,
        checkpointId: widget.checkpointId,
      )),
    );
    final packingItems = packingAsync.valueOrNull ?? const <PackingListItem>[];
    final currentSession = overviewAsync.valueOrNull?.sessions
        .where((s) => s.id == widget.dischargeSessionId)
        .firstOrNull;
    final showStickyActions =
        currentSession != null &&
        widget.enabled &&
        !currentSession.isVoided &&
        currentSession.isOpen;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            AppIcons.arrowBack,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Kembali',
        ),
        title: Text(
          'Detail Sesi Bongkar',
          style: AppTypography.titleMedium.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.border),
        ),
      ),
      body: overviewAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  err.toString(),
                  style: TextStyle(color: Colors.red.shade700),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton.icon(
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Muat Ulang'),
                ),
              ],
            ),
          ),
        ),
        data: (overview) {
          final session = overview.sessions
              .where((s) => s.id == widget.dischargeSessionId)
              .firstOrNull;
          if (session == null) {
            return const Center(child: Text('Sesi bongkar tidak ditemukan.'));
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              // Session Header Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: session.isVoided
                        ? Colors.red.shade200
                        : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Sesi ${session.sessionNumber}',
                                    style: AppTypography.titleMedium.copyWith(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                      decoration: session.isVoided
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _DetailSessionStatusChip(session: session),
                                ],
                              ),
                              if (session.formattedTimeRange != null) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const HugeIcon(
                                      icon: HugeIcons.strokeRoundedClock01,
                                      size: 13.5,
                                      color: AppColors.textMuted,
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        session.formattedTimeRange!,
                                        style: AppTypography.bodySmall.copyWith(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${session.totalQuantity % 1 == 0 ? session.totalQuantity.toInt() : session.totalQuantity.toStringAsFixed(2)} ${widget.unit}',
                                style: AppTypography.titleMedium.copyWith(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              Text(
                                '${session.items.where((i) => !i.isVoided).length} barang',
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (session.notes != null && session.notes!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        session.notes!,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    if (session.isVoided && session.voidReason != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          'Dibatalkan: ${session.voidReason}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red.shade800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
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
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.amber,
                        size: 18,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          _conflictMessage!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                          ),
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

              const SizedBox(height: AppSpacing.md),

              // Items Card (shows only active items; voided items stay in backend audit trail)
              () {
                String fmtQty(double v) =>
                    v % 1 == 0 ? v.toInt().toString() : v.toString();
                final activeItems = session.items
                    .where((i) => !i.isVoided)
                    .toList();
                final activeCount = activeItems.length;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Daftar Barang',
                            style: AppTypography.titleSmall.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: AppRadius.borderPill,
                            ),
                            child: Text(
                              '$activeCount',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (widget.enabled && session.isOpen)
                            Material(
                              color: AppColors.primarySoft,
                              borderRadius: AppRadius.borderPill,
                              child: InkWell(
                                borderRadius: AppRadius.borderPill,
                                onTap: _isBusy
                                    ? null
                                    : () => _openMultiAddItems(
                                          session,
                                          packingItems,
                                        ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const HugeIcon(
                                        icon: HugeIcons.strokeRoundedAdd01,
                                        size: 14,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Tambah',
                                        style: AppTypography.labelSmall
                                            .copyWith(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.borderSubtle,
                        ),
                      ),
                      if (activeItems.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Column(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF1F5F9),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const HugeIcon(
                                  icon: HugeIcons.strokeRoundedPackage,
                                  size: 20,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Belum ada barang dicatat',
                                style: AppTypography.bodyMedium.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Ketuk Tambah untuk memilih barang dari Packing List.',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        () {
                          final useScrollableBox = activeItems.length > 4;
                          final listWidget = ListView.separated(
                            controller: useScrollableBox
                                ? _itemsScrollController
                                : null,
                            shrinkWrap: !useScrollableBox,
                            physics: useScrollableBox
                                ? const AlwaysScrollableScrollPhysics()
                                : const NeverScrollableScrollPhysics(),
                            itemCount: activeItems.length,
                            separatorBuilder: (_, __) => const Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.borderSubtle,
                            ),
                            itemBuilder: (_, idx) {
                              final item = activeItems[idx];
                              final canEditItem =
                                  widget.enabled && session.isOpen;
                              return Padding(
                                padding: EdgeInsets.only(
                                  top: idx == 0 ? 0 : 10,
                                  bottom: idx == activeItems.length - 1
                                      ? 0
                                      : 10,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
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
                                              style: AppTypography.bodySmall
                                                  .copyWith(
                                                    fontSize: 11.5,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                          const SizedBox(height: 5),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFFF1F5F9,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  '${fmtQty(item.quantity)} ${item.unit}',
                                                  style: AppTypography
                                                      .labelSmall
                                                      .copyWith(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color:
                                                            AppColors.primary,
                                                      ),
                                                ),
                                              ),
                                              if (item.isModified)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        AppColors.secondarySoft,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          6,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    'Diubah',
                                                    style: AppTypography
                                                        .labelSmall
                                                        .copyWith(
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: AppColors
                                                              .statusWarning,
                                                        ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (canEditItem) ...[
                                      const SizedBox(width: 10),
                                      Tooltip(
                                        message: 'Ubah barang',
                                        child: Material(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            onTap: _isBusy
                                                ? null
                                                : () => _openItemModal(
                                                      session,
                                                      packingItems,
                                                      replaceLog: item,
                                                    ),
                                            child: Container(
                                              width: 32,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                  color: AppColors.border,
                                                ),
                                              ),
                                              alignment: Alignment.center,
                                              child: const HugeIcon(
                                                icon: HugeIcons
                                                    .strokeRoundedEdit02,
                                                size: 15,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Tooltip(
                                        message: 'Hapus barang',
                                        child: Material(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            onTap: _isBusy
                                                ? null
                                                : () => _removeItem(
                                                      session,
                                                      item,
                                                    ),
                                            child: Container(
                                              width: 32,
                                              height: 32,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                  color: AppColors.statusError
                                                      .withValues(alpha: 0.35),
                                                ),
                                              ),
                                              alignment: Alignment.center,
                                              child: const HugeIcon(
                                                icon: HugeIcons
                                                    .strokeRoundedDelete02,
                                                size: 15,
                                                color:
                                                    AppColors.statusErrorDark,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          );

                          if (!useScrollableBox) return listWidget;
                          return SizedBox(
                            height: 280,
                            child: Scrollbar(
                              controller: _itemsScrollController,
                              thumbVisibility: true,
                              child: listWidget,
                            ),
                          );
                        }(),
                    ],
                  ),
                );
              }(),

              const SizedBox(height: AppSpacing.md),

              // Photos Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Dokumentasi Foto',
                          style: AppTypography.titleSmall.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: AppRadius.borderPill,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            '${session.photos.length}',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (widget.enabled && !session.isVoided)
                          Material(
                            color: Colors.white,
                            borderRadius: AppRadius.borderPill,
                            child: InkWell(
                              borderRadius: AppRadius.borderPill,
                              onTap: _isBusy
                                  ? null
                                  : () => _uploadPhoto(session),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: AppRadius.borderPill,
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const HugeIcon(
                                      icon: HugeIcons.strokeRoundedCamera01,
                                      size: 14,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Tambah Foto',
                                      style: AppTypography.labelSmall.copyWith(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.borderSubtle,
                      ),
                    ),
                    if (session.photos.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            const HugeIcon(
                              icon: HugeIcons.strokeRoundedImage01,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Belum ada foto untuk sesi ini.',
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (session.photos.isNotEmpty)
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: session.photos
                            .map(
                              (p) => Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.network(
                                      p.photoUrl,
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 80,
                                        height: 80,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: AppColors.border,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: const HugeIcon(
                                          icon: HugeIcons.strokeRoundedImage01,
                                          size: 22,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (p.lateUpload)
                                    Positioned(
                                      bottom: 4,
                                      left: 4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.statusWarning,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          'Susulan',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            )
                            .toList(),
                      ),
                  ],
                ),
              ),

            ],
          );
        },
      ),
      bottomNavigationBar: showStickyActions
          ? () {
              final hasActiveItems = currentSession.items.any(
                (i) => !i.isVoided,
              );
              final canCloseSession = hasActiveItems && !_isBusy;
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: const Border(
                    top: BorderSide(color: AppColors.borderSubtle),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                      blurRadius: 14,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!hasActiveItems) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const HugeIcon(
                                icon: HugeIcons.strokeRoundedInformationCircle,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Tambahkan minimal 1 barang untuk menutup sesi',
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                        SizedBox(
                          height: 46,
                          child: GtdButton(
                            label: 'Tutup Sesi',
                            isLoading: _isBusy,
                            onPressed: canCloseSession
                                ? () => _confirmAndCloseSession(currentSession)
                                : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Center(
                          child: TextButton(
                            onPressed: _isBusy
                                ? null
                                : () => _voidSession(currentSession),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.statusErrorDark,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              minimumSize: const Size(0, 34),
                            ),
                            child: const Text(
                              'Batalkan Sesi',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }()
          : null,
    );
  }
}

class _DetailSessionStatusChip extends StatelessWidget {
  const _DetailSessionStatusChip({required this.session});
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
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
