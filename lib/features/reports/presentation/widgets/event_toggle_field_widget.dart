import 'dart:convert';
import 'package:flutter/material.dart';

import '../../../../core/services/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Interactive event toggle widget with GPS coordinates capture & timestamp badge.
/// Complies with backend requirement that event toggles must include valid GPS coordinates.
/// Strictly rejects fake/default coordinates; event remains pending if GPS is unavailable.
class EventToggleFieldWidget extends StatefulWidget {
  const EventToggleFieldWidget({
    super.key,
    required this.fieldKey,
    required this.label,
    this.initialValue = '',
    required this.onChanged,
    this.currentLatitude,
    this.currentLongitude,
    this.enabled = true,
  });

  final String fieldKey;
  final String label;
  final dynamic initialValue;
  final ValueChanged<Map<String, dynamic>> onChanged;
  final double? currentLatitude;
  final double? currentLongitude;
  final bool enabled;

  @override
  State<EventToggleFieldWidget> createState() => _EventToggleFieldWidgetState();
}

class _EventToggleFieldWidgetState extends State<EventToggleFieldWidget> {
  bool _isConfirmed = false;
  bool _isPendingGps = false;
  bool _isFetchingGps = false;
  double? _latitude;
  double? _longitude;
  DateTime? _eventAt;

  @override
  void initState() {
    super.initState();
    _parseInitialValue();
  }

  void _parseInitialValue() {
    final val = widget.initialValue;
    if (val == null) return;

    if (val is Map) {
      if (val['latitude'] != null) {
        _latitude = (val['latitude'] as num).toDouble();
      }
      if (val['longitude'] != null) {
        _longitude = (val['longitude'] as num).toDouble();
      }
      if (val['event_at'] != null) {
        _eventAt = DateTime.tryParse(val['event_at'].toString());
      }
      final hasGps = _latitude != null && _longitude != null;
      _isConfirmed =
          (val['checked'] == true || val['status'] == 'confirmed') && hasGps;
      _isPendingGps =
          (val['checked'] == true || val['status'] == 'pending_gps') && !hasGps;
    } else if (val is String && val.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(val);
        if (decoded is Map<String, dynamic>) {
          if (decoded['latitude'] != null) {
            _latitude = (decoded['latitude'] as num).toDouble();
          }
          if (decoded['longitude'] != null) {
            _longitude = (decoded['longitude'] as num).toDouble();
          }
          if (decoded['event_at'] != null) {
            _eventAt = DateTime.tryParse(decoded['event_at'].toString());
          }
          final hasGps = _latitude != null && _longitude != null;
          _isConfirmed =
              (decoded['checked'] == true ||
                  decoded['status'] == 'confirmed') &&
              hasGps;
          _isPendingGps =
              (decoded['checked'] == true ||
                  decoded['status'] == 'pending_gps') &&
              !hasGps;
          return;
        }
      } catch (_) {}
      final lower = val.toLowerCase();
      final wantsConfirm =
          lower == 'true' ||
          lower == '1' ||
          lower == 'confirmed' ||
          lower == 'ya';
      if (wantsConfirm) {
        if (widget.currentLatitude != null && widget.currentLongitude != null) {
          _latitude = widget.currentLatitude;
          _longitude = widget.currentLongitude;
          _isConfirmed = true;
          _eventAt = DateTime.now();
        } else {
          _isConfirmed = false;
          _isPendingGps = true;
        }
      }
    } else if (val is bool) {
      if (val) {
        if (widget.currentLatitude != null && widget.currentLongitude != null) {
          _latitude = widget.currentLatitude;
          _longitude = widget.currentLongitude;
          _isConfirmed = true;
          _eventAt = DateTime.now();
        } else {
          _isConfirmed = false;
          _isPendingGps = true;
        }
      }
    }
  }

  Future<void> _toggle(bool value) async {
    if (!widget.enabled || _isFetchingGps) return;

    if (!value) {
      setState(() {
        _isConfirmed = false;
        _isPendingGps = false;
        _latitude = null;
        _longitude = null;
        _eventAt = null;
      });
      _notifyChange();
      return;
    }

    var activeLat = _latitude ?? widget.currentLatitude;
    var activeLng = _longitude ?? widget.currentLongitude;

    if (activeLat == null || activeLng == null) {
      setState(() => _isFetchingGps = true);
      final result = await LocationService.getCurrentCoordinates();
      if (!mounted) return;
      setState(() => _isFetchingGps = false);

      if (result.hasCoordinates) {
        activeLat = result.latitude;
        activeLng = result.longitude;
      } else {
        setState(() {
          _isConfirmed = false;
          _isPendingGps = true;
        });
        _notifyChange();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.errorMessage ??
                  'Koordinat GPS belum tersedia. Nyalakan GPS perangkat untuk mengonfirmasi event.',
            ),
            backgroundColor: AppColors.statusPending,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
        return;
      }
    }

    setState(() {
      _isConfirmed = true;
      _isPendingGps = false;
      _latitude = activeLat;
      _longitude = activeLng;
      _eventAt = DateTime.now();
    });

    _notifyChange();
  }

  Future<void> _refreshGps() async {
    if (!widget.enabled || _isFetchingGps) return;

    double? nextLat = widget.currentLatitude;
    double? nextLng = widget.currentLongitude;
    String? errorMsg;

    if (nextLat == null || nextLng == null) {
      setState(() => _isFetchingGps = true);
      final result = await LocationService.getCurrentCoordinates();
      if (!mounted) return;
      setState(() => _isFetchingGps = false);
      nextLat = result.latitude;
      nextLng = result.longitude;
      errorMsg = result.errorMessage;
    }

    if (nextLat != null && nextLng != null) {
      setState(() {
        _latitude = nextLat;
        _longitude = nextLng;
        _eventAt = DateTime.now();
        _isConfirmed = true;
        _isPendingGps = false;
      });
      _notifyChange();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi GPS berhasil diperbarui'),
          duration: Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            errorMsg ??
                'Gagal memperbarui GPS: Sinyal lokasi perangkat belum ditemukan.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _notifyChange() {
    final nowIso = (_eventAt ?? DateTime.now()).toUtc().toIso8601String();
    final data = <String, dynamic>{
      'checked': _isConfirmed,
      'status': _isConfirmed
          ? 'confirmed'
          : (_isPendingGps ? 'pending_gps' : 'pending'),
      'latitude': _isConfirmed ? _latitude : null,
      'longitude': _isConfirmed ? _longitude : null,
      'event_at': _isConfirmed ? nowIso : null,
    };
    widget.onChanged(data);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.borderCard,
        border: Border.all(
          color: _isConfirmed ? AppColors.primary : AppColors.border,
          width: _isConfirmed ? 1.3 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GtdIconBadge(
                icon: _isConfirmed
                    ? AppIcons.checkCircle
                    : (_isPendingGps
                          ? AppIcons.warning
                          : AppIcons.radioUnchecked),
                color: _isConfirmed
                    ? AppColors.primary
                    : (_isPendingGps
                          ? AppColors.statusWarning
                          : AppColors.textMuted),
                backgroundColor: _isConfirmed
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : (_isPendingGps
                          ? AppColors.statusWarningSoft
                          : AppColors.surfaceSubtle),
                size: 38,
                iconSize: AppIconSize.form,
                borderRadius: 11,
                filled: _isConfirmed,
              ),
              const SizedBox(width: AppSpacing.sm2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.label,
                      style: AppTypography.titleSmall.copyWith(fontSize: 13.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isFetchingGps
                          ? 'Mengambil lokasi GPS...'
                          : (_isConfirmed
                                ? 'Terkonfirmasi dengan GPS'
                                : (_isPendingGps
                                      ? 'GPS tidak tersedia (Pending)'
                                      : 'Belum dikonfirmasi')),
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 11,
                        color: _isConfirmed
                            ? AppColors.primary
                            : (_isPendingGps
                                  ? AppColors.statusWarning
                                  : AppColors.textSecondary),
                        fontWeight: _isConfirmed || _isPendingGps
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isFetchingGps)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                )
              else
                Switch.adaptive(
                  value: _isConfirmed,
                  onChanged: widget.enabled ? _toggle : null,
                  activeColor: AppColors.primary,
                ),
            ],
          ),
          if (_isConfirmed) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AppRadius.borderSm,
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    AppIcons.location,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${_latitude?.toStringAsFixed(5) ?? "-"}, ${_longitude?.toStringAsFixed(5) ?? "-"}',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11.5,
                        color: AppColors.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: _refreshGps,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.refresh_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Perbarui',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_isPendingGps) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.statusWarningSoft,
                borderRadius: AppRadius.borderSm,
                border: Border.all(
                  color: AppColors.statusWarning.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    AppIcons.locationOff,
                    size: 14,
                    color: AppColors.statusWarning,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Lokasi GPS wajib aktif untuk konfirmasi event.',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.statusWarning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
