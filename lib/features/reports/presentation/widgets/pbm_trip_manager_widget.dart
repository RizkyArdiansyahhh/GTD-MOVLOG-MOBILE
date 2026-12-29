import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/constants/error_constants.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/pbm_trip_entity.dart';
import '../providers/report_providers.dart';

class PbmTripManagerWidget extends ConsumerStatefulWidget {
  const PbmTripManagerWidget({
    super.key,
    required this.sessionId,
    required this.checkpointId,
    this.enabled = true,
  });

  final String sessionId;
  final String checkpointId;
  final bool enabled;

  @override
  ConsumerState<PbmTripManagerWidget> createState() =>
      _PbmTripManagerWidgetState();
}

class _PbmTripManagerWidgetState extends ConsumerState<PbmTripManagerWidget> {
  bool _isLoading = true;
  bool _isCreating = false;
  String? _busyTripMilestoneKey;
  String? _errorMessage;
  bool _ciqpCleared = false;
  List<PbmTripEntity> _trips = const [];
  final Set<String> _expandedTripIds = {};

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final overview = await ref
          .read(reportRepositoryProvider)
          .getPbmTrips(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
          );
      if (!mounted) return;
      setState(() {
        _ciqpCleared = overview.ciqpCleared;
        _trips = overview.trips;
        _expandedTripIds.clear();
        for (final t in overview.trips) {
          if (t.status == 'in_progress') {
            _expandedTripIds.add(t.id);
          }
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = ErrorConstants.resolveError(e).message;
      });
    }
  }

  Future<void> _createTrip() async {
    if (_isCreating || !widget.enabled || !_ciqpCleared) return;
    setState(() => _isCreating = true);
    try {
      final trip = await ref
          .read(reportRepositoryProvider)
          .createPbmTrip(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            clientEventId: IdGenerator.generateUlid(),
          );
      if (!mounted) return;
      setState(() {
        _trips = [..._trips.where((t) => t.id != trip.id), trip]
          ..sort((a, b) => a.tripNo.compareTo(b.tripNo));
        _expandedTripIds.add(trip.id);
        _isCreating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCreating = false);
      _showSnack(ErrorConstants.resolveError(e).message, isError: true);
    }
  }

  Future<void> _recordMilestone(
    PbmTripEntity trip,
    String milestone,
    String label,
  ) async {
    if (!widget.enabled || !_ciqpCleared || trip.isVoid) return;
    if (_busyTripMilestoneKey != null) return;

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
              Text(
                'Konfirmasi $label?',
                style: AppTypography.titleMedium.copyWith(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Waktu dan koordinat GPS perangkat Anda saat ini akan langsung dicatat ke server.',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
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
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text(
                        'Ya, Konfirmasi',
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

    final busyKey = '${trip.id}:$milestone';
    setState(() => _busyTripMilestoneKey = busyKey);
    final capturedAt = DateTime.now();

    try {
      final coords = await LocationService.getCurrentCoordinates();
      if (!coords.hasCoordinates ||
          coords.latitude == null ||
          coords.longitude == null) {
        if (!mounted) return;
        setState(() => _busyTripMilestoneKey = null);
        _showSnack(
          coords.errorMessage ??
              'Koordinat GPS belum tersedia. Nyalakan GPS perangkat.',
          isError: true,
        );
        return;
      }

      final updated = await ref
          .read(reportRepositoryProvider)
          .recordPbmMilestone(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            tripId: trip.id,
            milestone: milestone,
            latitude: coords.latitude!,
            longitude: coords.longitude!,
            eventAt: capturedAt,
          );
      if (!mounted) return;
      setState(() {
        _trips = _trips.map((t) => t.id == updated.id ? updated : t).toList();
        _busyTripMilestoneKey = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyTripMilestoneKey = null);
      _showSnack(ErrorConstants.resolveError(e).message, isError: true);
    }
  }

  Future<void> _voidTrip(PbmTripEntity trip) async {
    if (!widget.enabled || trip.isVoid) return;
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
                              'Batalkan Perjalanan #${trip.tripNo}?',
                              style: AppTypography.titleMedium.copyWith(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Perjalanan yang dibatalkan tidak dapat diubah kembali.',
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
                      hintText: 'Contoh: Cuaca buruk / salah tekan',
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
                            'Batalkan Perjalanan',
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
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();

    if (confirmed != true || reason.isEmpty || !mounted) return;

    setState(() => _busyTripMilestoneKey = '${trip.id}:void');
    try {
      final voided = await ref
          .read(reportRepositoryProvider)
          .voidPbmTrip(
            sessionId: widget.sessionId,
            checkpointId: widget.checkpointId,
            tripId: trip.id,
            reason: reason,
          );
      if (!mounted) return;
      setState(() {
        _trips = _trips.map((t) => t.id == voided.id ? voided : t).toList();
        _busyTripMilestoneKey = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyTripMilestoneKey = null);
      _showSnack(ErrorConstants.resolveError(e).message, isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: isError
              ? AppColors.statusError
              : AppColors.statusSuccess,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _fmtTime(DateTime? dt) {
    if (dt == null) return '-';
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final mo = local.month.toString().padLeft(2, '0');
    return '$dd/$mo $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            Text(
              _errorMessage!,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.statusError,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _loadTrips,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_ciqpCleared)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Text(
              'Menunggu CIQP Clearance berstatus CLEARED sebelum mencatat perjalanan PBM.',
              style: AppTypography.bodySmall.copyWith(
                fontSize: 12.5,
                color: const Color(0xFF92400E),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

        if (widget.enabled) ...[
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed:
                  (!_ciqpCleared ||
                      _isCreating ||
                      _trips.any((t) => t.status == 'in_progress'))
                  ? null
                  : _createTrip,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _isCreating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const HugeIcon(
                      icon: HugeIcons.strokeRoundedAdd01,
                      size: 18,
                      color: Colors.white,
                    ),
              label: Text(
                _isCreating ? 'Membuat...' : 'Perjalanan Baru',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          if (_trips.any((t) => t.status == 'in_progress')) ...[
            const SizedBox(height: 6),
            Text(
              'Selesaikan atau batalkan perjalanan yang sedang berjalan sebelum membuat perjalanan baru.',
              style: AppTypography.bodySmall.copyWith(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],

        const SizedBox(height: 14),

        if (_trips.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              'Belum ada perjalanan PBM. Tekan "Perjalanan Baru" untuk mencatat keberangkatan.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          )
        else
          ..._trips.map((trip) => _buildTripCard(trip)),
      ],
    );
  }

  Widget _buildTripCard(PbmTripEntity trip) {
    final badgeLabel = trip.isVoid
        ? 'Dibatalkan'
        : trip.isCompleted
        ? 'Selesai'
        : 'Berjalan';
    final badgeBg = trip.isVoid
        ? const Color(0xFFFEE2E2)
        : trip.isCompleted
        ? const Color(0xFFECFDF5)
        : const Color(0xFFF1F5F9);
    final badgeFg = trip.isVoid
        ? const Color(0xFFB91C1C)
        : trip.isCompleted
        ? const Color(0xFF047857)
        : AppColors.primary;

    final completedSteps =
        (trip.hasDeparted ? 1 : 0) +
        (trip.hasArrived ? 1 : 0) +
        (trip.hasOnboard ? 1 : 0);

    String subtitleText;
    if (trip.isVoid) {
      subtitleText = trip.voidedByName != null && trip.voidedByName!.isNotEmpty
          ? 'Dibatalkan oleh ${trip.voidedByName}'
          : 'Perjalanan dibatalkan';
    } else if (trip.hasDeparted && trip.hasOnboard) {
      final mins = trip.onboardAt!.difference(trip.departedAt!).inMinutes;
      subtitleText = mins >= 0
          ? '3/3 selesai · Durasi $mins menit'
          : '3/3 tahap selesai';
    } else if (completedSteps == 0) {
      subtitleText = 'Belum dimulai · 0/3 tahap';
    } else {
      subtitleText = '$completedSteps/3 tahap selesai';
    }

    final isExpanded = _expandedTripIds.contains(trip.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedTripIds.remove(trip.id);
                } else {
                  _expandedTripIds.add(trip.id);
                }
              });
            },
            borderRadius: BorderRadius.circular(10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Perjalanan #${trip.tripNo}',
                        style: AppTypography.titleSmall.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitleText,
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeLabel,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: badgeFg,
                    ),
                  ),
                ),
                if (widget.enabled && !trip.isVoid) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Batalkan (Void)',
                    onPressed: () => _voidTrip(trip),
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedCancelCircle,
                      size: 18,
                      strokeWidth: 1.9,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                HugeIcon(
                  icon: isExpanded
                      ? HugeIcons.strokeRoundedArrowUp01
                      : HugeIcons.strokeRoundedArrowDown01,
                  size: 18,
                  strokeWidth: 1.9,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          if (isExpanded) ...[
            if (trip.isVoid && (trip.voidReason?.isNotEmpty ?? false)) ...[
              const SizedBox(height: 8),
              Text(
                'Alasan void: ${trip.voidReason}',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 12,
                  color: const Color(0xFFB91C1C),
                ),
              ),
            ],
            const SizedBox(height: 14),
            _buildMilestoneRow(
              stepNo: 1,
              trip: trip,
              milestone: 'departed',
              label: 'PBM ke Anchorage Point',
              done: trip.hasDeparted,
              enabled: widget.enabled && _ciqpCleared && !trip.isVoid,
              lockedHint: !_ciqpCleared ? 'Menunggu CIQP Cleared' : null,
              at: trip.departedAt,
              byName: trip.departedByName,
              lat: trip.departedLat,
              lng: trip.departedLng,
            ),
            const SizedBox(height: 12),
            _buildMilestoneRow(
              stepNo: 2,
              trip: trip,
              milestone: 'arrived',
              label: 'PBM Tiba Mother Vessel',
              done: trip.hasArrived,
              enabled:
                  widget.enabled &&
                  _ciqpCleared &&
                  !trip.isVoid &&
                  trip.hasDeparted,
              lockedHint: !trip.hasDeparted
                  ? 'Konfirmasi berangkat ke anchorage dulu'
                  : null,
              at: trip.arrivedAt,
              byName: trip.arrivedByName,
              lat: trip.arrivedLat,
              lng: trip.arrivedLng,
            ),
            const SizedBox(height: 12),
            _buildMilestoneRow(
              stepNo: 3,
              trip: trip,
              milestone: 'onboard',
              label: 'PBM Onboard Mother Vessel',
              done: trip.hasOnboard,
              enabled:
                  widget.enabled &&
                  _ciqpCleared &&
                  !trip.isVoid &&
                  trip.hasArrived,
              lockedHint: !trip.hasArrived
                  ? 'Konfirmasi tiba di Mother Vessel dulu'
                  : null,
              at: trip.onboardAt,
              byName: trip.onboardByName,
              lat: trip.onboardLat,
              lng: trip.onboardLng,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMilestoneRow({
    required int stepNo,
    required PbmTripEntity trip,
    required String milestone,
    required String label,
    required bool done,
    required bool enabled,
    String? lockedHint,
    DateTime? at,
    String? byName,
    double? lat,
    double? lng,
  }) {
    final isBusy = _busyTripMilestoneKey == '${trip.id}:$milestone';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: done
              ? AppColors.primary.withValues(alpha: 0.25)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$stepNo. $label',
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (done) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const HugeIcon(
                        icon: HugeIcons.strokeRoundedClock01,
                        size: 13,
                        strokeWidth: 1.9,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _fmtTime(at),
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  if (lat != null && lng != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const HugeIcon(
                          icon: HugeIcons.strokeRoundedLocation01,
                          size: 13,
                          strokeWidth: 1.9,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (byName != null && byName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const HugeIcon(
                          icon: HugeIcons.strokeRoundedUser,
                          size: 13,
                          strokeWidth: 1.9,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            byName,
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ] else if (!trip.isVoid) ...[
                  const SizedBox(height: 6),
                  Text(
                    enabled
                        ? 'Siap dikonfirmasi dengan GPS'
                        : (lockedHint ?? 'Menunggu tahap sebelumnya'),
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (done)
            const HugeIcon(
              icon: HugeIcons.strokeRoundedCheckmarkCircle02,
              color: Color(0xFF059669),
              size: 22,
              strokeWidth: 2,
            )
          else
            SizedBox(
              height: 34,
              child: ElevatedButton(
                onPressed: (!enabled || isBusy)
                    ? null
                    : () => _recordMilestone(trip, milestone, label),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: isBusy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Konfirmasi',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}
