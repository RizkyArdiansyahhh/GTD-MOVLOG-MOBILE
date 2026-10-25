import 'dart:convert';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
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
              (decoded['checked'] == true || decoded['status'] == 'confirmed') &&
                  hasGps;
          _isPendingGps =
              (decoded['checked'] == true || decoded['status'] == 'pending_gps') &&
                  !hasGps;
          return;
        }
      } catch (_) {}
      final lower = val.toLowerCase();
      final wantsConfirm =
          lower == 'true' || lower == '1' || lower == 'confirmed' || lower == 'ya';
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

  void _toggle(bool value) {
    if (!widget.enabled) return;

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

    final activeLat = _latitude ?? widget.currentLatitude;
    final activeLng = _longitude ?? widget.currentLongitude;

    if (activeLat == null || activeLng == null) {
      setState(() {
        _isConfirmed = false;
        _isPendingGps = true;
      });
      _notifyChange();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Koordinat GPS belum tersedia. Nyalakan GPS perangkat untuk mengonfirmasi event.',
          ),
          backgroundColor: AppColors.statusPending,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
      return;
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

  void _refreshGps() {
    if (!widget.enabled) return;

    if (widget.currentLatitude != null && widget.currentLongitude != null) {
      setState(() {
        _latitude = widget.currentLatitude;
        _longitude = widget.currentLongitude;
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
        const SnackBar(
          content: Text('Gagal memperbarui GPS: Sinyal lokasi perangkat belum ditemukan.'),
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
        color: _isConfirmed
            ? AppColors.primary.withValues(alpha: 0.04)
            : Colors.white,
        borderRadius: AppRadius.borderMd,
        border: Border.all(
          color: _isConfirmed
              ? AppColors.primary.withValues(alpha: 0.4)
              : const Color(0xFFCBD5E1),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _isConfirmed
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : (_isPendingGps
                          ? AppColors.statusPending.withValues(alpha: 0.12)
                          : const Color(0xFFF1F5F9)),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isConfirmed
                      ? Icons.check_circle_rounded
                      : (_isPendingGps
                          ? Icons.warning_amber_rounded
                          : Icons.radio_button_unchecked_rounded),
                  color: _isConfirmed
                      ? AppColors.primary
                      : (_isPendingGps
                          ? AppColors.statusPending
                          : const Color(0xFF94A3B8)),
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.label,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isConfirmed
                          ? 'Terkonfirmasi dengan GPS'
                          : (_isPendingGps
                              ? 'GPS tidak tersedia (Pending)'
                              : 'Belum dikonfirmasi'),
                      style: TextStyle(
                        fontSize: 11,
                        color: _isConfirmed
                            ? AppColors.primary
                            : (_isPendingGps
                                ? AppColors.statusPending
                                : AppColors.textSecondary),
                        fontWeight:
                            _isConfirmed || _isPendingGps ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: AppRadius.borderSm,
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 14,
                    color: AppColors.statusSuccess,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'GPS: ${_latitude?.toStringAsFixed(4) ?? "-"}, ${_longitude?.toStringAsFixed(4) ?? "-"}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: _refreshGps,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Text(
                        'Refresh',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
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
                color: AppColors.statusPending.withValues(alpha: 0.1),
                borderRadius: AppRadius.borderSm,
                border: Border.all(
                  color: AppColors.statusPending.withValues(alpha: 0.4),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.location_off_rounded,
                    size: 14,
                    color: AppColors.statusPending,
                  ),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Lokasi GPS wajib aktif untuk konfirmasi event.',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFB45309),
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
