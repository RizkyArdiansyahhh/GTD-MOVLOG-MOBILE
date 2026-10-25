import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../models/mock_report_task.dart';
import '../providers/report_providers.dart';
import '../widgets/discharge_progress_logger_widget.dart';
import '../widgets/event_toggle_field_widget.dart';

/// Focused, task-specific report form screen.
/// Allows the worker to fill and report a single granular action requirement
/// (e.g. CIQP, Lashing, Quantity, etc.) with support for multiple photos,
/// repeated discharge logs, dynamic packing list, and SQLite draft saving.
class ReportTaskFormScreen extends ConsumerStatefulWidget {
  const ReportTaskFormScreen({
    super.key,
    required this.task,
    required this.movementName,
    this.movementId = 'MV-001',
    this.sessionId,
    this.checkpointId,
    this.stepTitle = 'Step 1: Kapal',
    this.sequence,
    this.isReadOnly = false,
  });

  final MockReportTask task;
  final String movementName;
  final String movementId;
  final String? sessionId;
  final String? checkpointId;
  final String stepTitle;
  final int? sequence;
  final bool isReadOnly;

  @override
  ConsumerState<ReportTaskFormScreen> createState() => _ReportTaskFormScreenState();
}

class _ReportTaskFormScreenState extends ConsumerState<ReportTaskFormScreen> {
  late MockReportTask _currentTask;

  // Form Controllers
  final _textController1 = TextEditingController();
  final _textController2 = TextEditingController();
  final _recipientController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedDropdown = 'Sudah dilakukan & aman';
  String? _selectedPackingListItem;
  List<String> _selectedEquipments = ['Forklift', 'Sling', 'Hook', 'Fender'];
  Map<String, dynamic>? _eventToggleValue;
  final Map<String, Map<String, dynamic>> _eventToggles = {};
  final Map<String, String> _slotPhotos = {};
  late List<String> _photos;

  String? _conflictMessage;
  bool _isLoadingReport = false;

  int get _stepSeq {
    if (widget.sequence != null) return widget.sequence!;
    final lower = widget.stepTitle.toLowerCase();
    if (lower.contains('1') || lower.contains('sts') || lower.contains('kapal')) return 1;
    if (lower.contains('2') || lower.contains('sandar') || lower.contains('pelabuhan')) return 2;
    if (lower.contains('3') || lower.contains('truck') || lower.contains('truk') || lower.contains('darat')) return 3;
    if (lower.contains('4') || lower.contains('site') || lower.contains('pod') || lower.contains('terima')) return 4;
    return 1;
  }

  @override
  void initState() {
    super.initState();
    _currentTask = widget.task;
    _photos = List<String>.from(widget.task.photos);

    _populateControllersFromTask(_currentTask);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadReportDraftFromDbOrServer();
    });
  }

  Map<String, dynamic>? _parseToggle(dynamic val) {
    if (val == null) return null;
    if (val is Map<String, dynamic>) return val;
    if (val is Map) return Map<String, dynamic>.from(val);
    if (val is String && val.isNotEmpty) {
      try {
        final decoded = jsonDecode(val);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return null;
  }

  void _populateControllersFromTask(MockReportTask task) {
    if (task.code == 'ciqp') {
      if (task.formValues.containsKey('nomor_ciqp')) {
        _textController1.text = task.formValues['nomor_ciqp']?.toString() ?? '';
      } else if (_textController1.text.isEmpty) {
        _textController1.text = 'CIQP-JKT-${DateTime.now().millisecond}';
      }
      if (task.formValues.containsKey('tanggal_berlaku')) {
        _textController2.text = task.formValues['tanggal_berlaku']?.toString() ?? '';
      } else if (_textController2.text.isEmpty) {
        _textController2.text = '12 Sep 2026';
      }
      if (task.formValues.containsKey('status_ciqp')) {
        _selectedDropdown = task.formValues['status_ciqp']?.toString() ?? 'CLEARED';
      }
    } else if (task.code == 'quantity') {
      if (task.formValues.containsKey('quantity')) {
        _textController1.text = task.formValues['quantity']?.toString() ?? '';
      } else if (_textController1.text.isEmpty) {
        _textController1.text = '1,250.00';
      }
      if (task.formValues.containsKey('waktu_ukur') || task.formValues.containsKey('waktu_timbang')) {
        _textController2.text =
            task.formValues['waktu_ukur']?.toString() ??
            task.formValues['waktu_timbang']?.toString() ??
            '';
      } else if (_textController2.text.isEmpty) {
        _textController2.text = '12 Sep 2026 14:30 WIB';
      }
    } else if (task.code == 'dokumen') {
      if (task.formValues.containsKey('nomor_dokumen') || task.formValues.containsKey('nomor_surat_jalan')) {
        _textController1.text =
            task.formValues['nomor_dokumen']?.toString() ??
            task.formValues['nomor_surat_jalan']?.toString() ??
            '';
      }
      if (task.formValues.containsKey('nama_penerima') || task.formValues.containsKey('nama_penerima_site')) {
        _recipientController.text =
            task.formValues['nama_penerima']?.toString() ??
            task.formValues['nama_penerima_site']?.toString() ??
            '';
      }
      if (task.formValues.containsKey('packing_list_item')) {
        _selectedPackingListItem = task.formValues['packing_list_item']?.toString();
      }
    } else if (task.code == 'lashing') {
      if (task.formValues.containsKey('status_lashing')) {
        _selectedDropdown = task.formValues['status_lashing']?.toString() ?? 'Sudah dilakukan & aman';
      }
      if (task.formValues.containsKey('jenis_pengaman')) {
        _textController1.text = task.formValues['jenis_pengaman']?.toString() ?? '';
      }
      if (task.formValues.containsKey('foto_lashing_tongkang')) {
        _slotPhotos['foto_lashing_tongkang'] =
            task.formValues['foto_lashing_tongkang'].toString();
      }
    } else if (task.code == 'preparation') {
      if (task.formValues.containsKey('jenis_equipment')) {
        final val = task.formValues['jenis_equipment'];
        if (val is List) {
          _selectedEquipments = val.map((e) => e.toString()).toList();
        } else if (val is String && val.isNotEmpty) {
          try {
            final parsed = jsonDecode(val);
            if (parsed is List) {
              _selectedEquipments = parsed.map((e) => e.toString()).toList();
            }
          } catch (_) {}
        }
      }
      for (final eq in ['forklift', 'sling', 'hook', 'fender']) {
        final key = 'foto_equipment_$eq';
        if (task.formValues.containsKey(key)) {
          _slotPhotos[key] = task.formValues[key].toString();
        }
      }
    } else if (task.code == 'pbm_movement') {
      if (task.formValues.containsKey('anchorage_arrival')) {
        final parsed = _parseToggle(task.formValues['anchorage_arrival']);
        if (parsed != null) _eventToggles['anchorage_arrival'] = parsed;
      }
      if (task.formValues.containsKey('pbm_arrival_mv')) {
        final parsed = _parseToggle(task.formValues['pbm_arrival_mv']);
        if (parsed != null) _eventToggles['pbm_arrival_mv'] = parsed;
      }
      if (task.formValues.containsKey('pbm_onboard_mv')) {
        final parsed = _parseToggle(task.formValues['pbm_onboard_mv']);
        if (parsed != null) _eventToggles['pbm_onboard_mv'] = parsed;
      }
      if (task.formValues.containsKey('foto_discharge_equipment')) {
        _slotPhotos['foto_discharge_equipment'] =
            task.formValues['foto_discharge_equipment'].toString();
      }
    } else if (task.code == 'berthing') {
      if (task.formValues.containsKey('barge_berthing_mv')) {
        final parsed = _parseToggle(task.formValues['barge_berthing_mv']);
        if (parsed != null) _eventToggles['barge_berthing_mv'] = parsed;
      }
      if (task.formValues.containsKey('foto_proses_sandar_mv')) {
        _slotPhotos['foto_proses_sandar_mv'] =
            task.formValues['foto_proses_sandar_mv'].toString();
      }
    } else if (task.code == 'cast_off') {
      if (task.formValues.containsKey('foto_barge_cast_off')) {
        _slotPhotos['foto_barge_cast_off'] =
            task.formValues['foto_barge_cast_off'].toString();
      }
      if (task.formValues.containsKey('catatan_tambahan') &&
          task.formValues['catatan_tambahan'] != null) {
        _notesController.text = task.formValues['catatan_tambahan'].toString();
      }
    } else if (task.code == 'discharge') {
      if (task.formValues.containsKey('jumlah_kargo_naik_mv')) {
        _textController1.text = task.formValues['jumlah_kargo_naik_mv']?.toString() ?? '';
      } else if (task.formValues.containsKey('quantity')) {
        _textController1.text = task.formValues['quantity']?.toString() ?? '';
      }
      if (task.formValues.containsKey('status_proses_bongkar')) {
        _selectedDropdown = task.formValues['status_proses_bongkar']?.toString() ?? 'In Progress';
      }
    } else if (task.code == 'operational' || task.code == 'event_toggle') {
      if (task.formValues.containsKey('event_toggle')) {
        final val = task.formValues['event_toggle'];
        if (val is Map<String, dynamic>) {
          _eventToggleValue = val;
        } else if (val is String && val.isNotEmpty) {
          try {
            _eventToggleValue = jsonDecode(val) as Map<String, dynamic>;
          } catch (_) {}
        }
      }
    }

    if (task.notes != null && task.notes!.isNotEmpty) {
      _notesController.text = task.notes!;
    }
  }

  Future<void> _loadReportDraftFromDbOrServer() async {
    final sessionId = widget.sessionId;
    final checkpointId = widget.checkpointId;
    final isGeneral = widget.movementId.isEmpty ||
        widget.movementId == 'general' ||
        widget.movementId == widget.checkpointId ||
        _currentTask.scope == 'CHECKPOINT';
    final movementId = isGeneral ? 'general' : widget.movementId;

    if (sessionId == null || checkpointId == null) return;

    if (mounted) {
      setState(() {
        _isLoadingReport = true;
      });
    }

    final repo = ref.read(reportRepositoryProvider);

    // 1. Check for OCC conflict
    try {
      final conflictErr = await repo.checkVersionConflict(
        checkpointId: checkpointId,
        movementId: movementId,
      );
      if (mounted) {
        setState(() {
          _conflictMessage = conflictErr;
        });
      }
    } catch (_) {}

    // 2. Refresh report from server (graceful offline fallback)
    try {
      await repo.refreshReport(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: movementId,
      );
    } catch (_) {
      // Offline / network failure: keep local draft safe
    }

    // 3. Load latest state from local SQLite
    try {
      final localReport = await repo.getReportByCheckpointAndMovement(
        checkpointId,
        movementId,
      );

      if (localReport != null && mounted) {
        setState(() {
          if (localReport.fieldValues.isNotEmpty) {
            final mergedValues = Map<String, dynamic>.from(_currentTask.formValues)
              ..addAll(localReport.fieldValues);
            _currentTask = _currentTask.copyWith(
              formValues: mergedValues,
              notes: (localReport.notes.isNotEmpty ? localReport.notes : _currentTask.notes),
              status: localReport.status.isNotEmpty ? localReport.status : _currentTask.status,
            );
            _populateControllersFromTask(_currentTask);
          } else if (localReport.notes.isNotEmpty && _notesController.text.isEmpty) {
            _notesController.text = localReport.notes;
          }

          if (localReport.photoPaths.isNotEmpty && _photos.isEmpty) {
            _photos = List<String>.from(localReport.photoPaths);
          }
        });
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _isLoadingReport = false;
      });
    }
  }

  @override
  void dispose() {
    _textController1.dispose();
    _textController2.dispose();
    _recipientController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addMockPhoto() {
    setState(() {
      _photos.add('assets/mock/photo_${_photos.length + 1}.jpg');
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Foto #${_photos.length} berhasil ditambahkan (Mock)'),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _removePhoto(int index) {
    setState(() {
      _photos.removeAt(index);
    });
  }

  Map<String, dynamic> _collectFormValues() {
    final values = Map<String, dynamic>.from(_currentTask.formValues);
    if (_currentTask.code == 'ciqp') {
      values['nomor_ciqp'] = _textController1.text.trim();
      values['tanggal_berlaku'] = _textController2.text.trim();
      values['status_ciqp'] = _selectedDropdown;
      values['ciqp_status'] = _selectedDropdown;
      values['catatan_ciqp'] = _notesController.text.trim();
    } else if (_currentTask.code == 'preparation' ||
        _currentTask.code == 'persiapan_kapal' ||
        _currentTask.code == 'persiapan_port') {
      values['jenis_equipment'] = _selectedEquipments;
      values['equipment_selected'] = _selectedEquipments;
      values['equipment_sts'] = _selectedEquipments;
      values['equipment_port'] = _selectedEquipments;
      values['kesiapan_unit'] = _selectedEquipments;
    } else if (_currentTask.code == 'pbm_movement' ||
        _currentTask.code == 'perjalanan_pbm') {
      for (final entry in _eventToggles.entries) {
        values[entry.key] = entry.value;
      }
    } else if (_currentTask.code == 'discharge_equipment') {
      values['lokasi_discharge_equipment'] = _selectedDropdown;
    } else if (_currentTask.code == 'kargo_mv') {
      values['jumlah_kargo_mv'] = _textController1.text.trim();
    } else if (_currentTask.code == 'berthing' ||
        _currentTask.code == 'sandar_longside' ||
        _currentTask.code == 'jadwal_sandar') {
      for (final entry in _eventToggles.entries) {
        values[entry.key] = entry.value;
      }
      values['nama_tongkang'] = _textController1.text.trim();
      values['kapasitas_tongkang'] = _textController2.text.trim();
      values['dermaga_pelindo'] = _selectedDropdown;
      values['berth_id'] = _selectedDropdown;
      values['jadwal_sandar_pelindo'] = _textController2.text.trim();
    } else if (_currentTask.code == 'discharge' ||
        _currentTask.code == 'bongkar_mv' ||
        _currentTask.code == 'discharge_port') {
      values['jumlah_kargo_naik_mv'] = _textController1.text.trim();
      values['quantity'] = _textController1.text.trim();
      values['jumlah_dipindah_sesi'] = _textController1.text.trim();
      values['jumlah_didischarge_sesi'] = _textController1.text.trim();
      values['status_proses_bongkar'] = _selectedDropdown;
      values['status_bongkar'] = _selectedDropdown;
      values['status_discharge'] = _selectedDropdown;
      values['satuan'] = 'Ton';
    } else if (_currentTask.code == 'storage') {
      values['lokasi_storage'] = _selectedDropdown;
      values['storage_location_id'] = _selectedDropdown;
    } else if (_currentTask.code == 'custom_inspection') {
      values['status_custom_inspection'] = _selectedDropdown;
    } else if (_currentTask.code == 'detail_kendaraan' ||
        _currentTask.code == 'vehicle') {
      values['license_plate'] = _textController1.text.trim();
      values['driver_name'] = _textController2.text.trim();
    } else if (_currentTask.code == 'muat_barang' ||
        _currentTask.code == 'cargo') {
      values['quantity_moved'] = _textController1.text.trim();
      values['satuan'] = 'Ton';
      if (_selectedPackingListItem != null) {
        values['packing_list_item'] = _selectedPackingListItem;
      }
    } else if (_currentTask.code == 'truk_berangkat') {
      if (_eventToggleValue != null) {
        values['truk_berangkat'] = _eventToggleValue;
      }
    } else if (_currentTask.code == 'quantity') {
      values['quantity'] = _textController1.text.trim();
      values['waktu_ukur'] = _textController2.text.trim();
    } else if (_currentTask.code == 'dokumen' ||
        _currentTask.code == 'documentation' ||
        _currentTask.code == 'surat_jalan') {
      values['nomor_dokumen'] = _textController1.text.trim();
      values['nomor_surat_jalan'] = _textController1.text.trim();
      if (_stepSeq == 3 && _selectedPackingListItem != null) {
        values['packing_list_item'] = _selectedPackingListItem;
      } else if (_stepSeq == 4) {
        values['nama_penerima'] = _recipientController.text.trim();
        values['nama_penerima_site'] = _recipientController.text.trim();
      }
    } else if (_currentTask.code == 'penerimaan_site' ||
        _currentTask.code == 'site_delivery') {
      values['nama_penerima_site'] = _recipientController.text.trim();
      values['nama_penerima'] = _recipientController.text.trim();
      values['kondisi_barang'] = _selectedDropdown;
    } else if (_currentTask.code == 'lashing') {
      values['status_lashing'] = _selectedDropdown;
      values['jenis_pengaman'] = _textController1.text.trim();
    } else if (_currentTask.code == 'cast_off') {
      values['catatan_tambahan'] = _notesController.text.trim();
      if (_eventToggleValue != null) {
        values['barge_cast_off'] = _eventToggleValue;
      }
    }
    if (_eventToggleValue != null) {
      values['event_toggle'] = _eventToggleValue;
    }
    for (final entry in _slotPhotos.entries) {
      if (entry.value.isNotEmpty) {
        values[entry.key] = entry.value;
      }
    }
    return values;
  }

  (double?, double?) _extractGpsCoordinates(Map<String, dynamic> values) {
    if (_eventToggleValue != null && _eventToggleValue!['checked'] == true) {
      final lat = _eventToggleValue!['latitude'];
      final lng = _eventToggleValue!['longitude'];
      if (lat is num && lng is num) {
        return (lat.toDouble(), lng.toDouble());
      }
    }
    for (final v in values.values) {
      if (v is Map && v['checked'] == true) {
        final lat = v['latitude'];
        final lng = v['longitude'];
        if (lat is num && lng is num) {
          return (lat.toDouble(), lng.toDouble());
        }
      }
    }
    return (null, null);
  }

  Future<void> _saveDraft() async {
    if (widget.isReadOnly) return;

    final values = _collectFormValues();
    final (reportLat, reportLng) = _extractGpsCoordinates(values);

    if (widget.sessionId != null && widget.checkpointId != null) {
      final isGeneral = widget.movementId.isEmpty ||
          widget.movementId == 'general' ||
          widget.movementId == widget.checkpointId ||
          _currentTask.scope == 'CHECKPOINT';
      final effectiveMovementId = isGeneral ? 'general' : widget.movementId;
      final reportId = isGeneral
          ? 'REP-${widget.checkpointId}-GENERAL'
          : 'REP-${widget.checkpointId}-${widget.movementId}';

      try {
        await ref.read(reportRepositoryProvider).saveReportDraft(
          sessionId: widget.sessionId!,
          checkpointId: widget.checkpointId!,
          movementId: effectiveMovementId,
          reportId: reportId,
          fieldValues: values,
          notes: _notesController.text.trim(),
          latitude: reportLat,
          longitude: reportLng,
          actionKey: _currentTask.code,
        );

        // Persist slot photos to SQLite and outbox
        for (final entry in _slotPhotos.entries) {
          if (entry.value.isNotEmpty) {
            await ref.read(reportRepositoryProvider).savePhotoMetadata(
              sessionId: widget.sessionId!,
              checkpointId: widget.checkpointId!,
              movementId: effectiveMovementId,
              reportId: reportId,
              fieldKey: entry.key,
              localFilePath: entry.value,
              actionKey: _currentTask.code,
            );
          }
        }

        // Persist general photos
        for (int i = 0; i < _photos.length; i++) {
          await ref.read(reportRepositoryProvider).savePhotoMetadata(
            sessionId: widget.sessionId!,
            checkpointId: widget.checkpointId!,
            movementId: effectiveMovementId,
            reportId: reportId,
            fieldKey: '${_currentTask.code}_photo_$i',
            localFilePath: _photos[i],
            actionKey: _currentTask.code,
            allowMultiple: true,
          );
        }
      } catch (_) {
        // Fallback for offline/mock mode
      }
    }

    final updated = _currentTask.copyWith(
      status: 'draft',
      photos: _photos,
      notes: _notesController.text.trim(),
      formValues: values,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.bookmark_outline, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Draft laporan berhasil disimpan di HP'),
            ],
          ),
          backgroundColor: AppColors.secondaryVariant,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.of(context).pop(updated);
    }
  }

  Future<void> _submitReport() async {
    if (widget.isReadOnly) return;

    // 1. Step 4 POD Validation
    if (_stepSeq == 4 && _currentTask.code == 'dokumen') {
      if (_recipientController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nama penerima di lokasi site wajib diisi.'),
            backgroundColor: AppColors.statusError,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      if (_photos.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Foto surat jalan bertanda tangan penerima / POD wajib diunggah.',
            ),
            backgroundColor: AppColors.statusError,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    // 2. Step 3 Packing List Selection Validation
    if (_stepSeq == 3 && _currentTask.code == 'dokumen') {
      if (_selectedPackingListItem == null || _selectedPackingListItem!.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Item packing list dari server wajib dipilih.'),
            backgroundColor: AppColors.statusError,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    // 3. Operational Event Toggle Validation
    if (_currentTask.code == 'operational' ||
        _currentTask.code == 'event_toggle' ||
        _currentTask.code == 'berthing' ||
        _currentTask.code == 'cast_off') {
      if (_eventToggleValue != null && _eventToggleValue!['status'] == 'pending_gps') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Konfirmasi event gagal: Lokasi GPS belum tersedia pada perangkat.'),
            backgroundColor: AppColors.statusError,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    final values = _collectFormValues();
    final (reportLat, reportLng) = _extractGpsCoordinates(values);

    if (widget.sessionId != null && widget.checkpointId != null) {
      final isGeneral = widget.movementId.isEmpty ||
          widget.movementId == 'general' ||
          widget.movementId == widget.checkpointId ||
          _currentTask.scope == 'CHECKPOINT';
      final effectiveMovementId = isGeneral ? 'general' : widget.movementId;
      final reportId = isGeneral
          ? 'REP-${widget.checkpointId}-GENERAL'
          : 'REP-${widget.checkpointId}-${widget.movementId}';

      try {
        await ref.read(reportRepositoryProvider).saveReportDraft(
          sessionId: widget.sessionId!,
          checkpointId: widget.checkpointId!,
          movementId: effectiveMovementId,
          reportId: reportId,
          fieldValues: values,
          notes: _notesController.text.trim(),
          latitude: reportLat,
          longitude: reportLng,
          actionKey: _currentTask.code,
        );

        // Persist slot photos to SQLite and outbox
        for (final entry in _slotPhotos.entries) {
          if (entry.value.isNotEmpty) {
            await ref.read(reportRepositoryProvider).savePhotoMetadata(
              sessionId: widget.sessionId!,
              checkpointId: widget.checkpointId!,
              movementId: effectiveMovementId,
              reportId: reportId,
              fieldKey: entry.key,
              localFilePath: entry.value,
              actionKey: _currentTask.code,
            );
          }
        }

        // Persist general photos
        for (int i = 0; i < _photos.length; i++) {
          await ref.read(reportRepositoryProvider).savePhotoMetadata(
            sessionId: widget.sessionId!,
            checkpointId: widget.checkpointId!,
            movementId: effectiveMovementId,
            reportId: reportId,
            fieldKey: '${_currentTask.code}_photo_$i',
            localFilePath: _photos[i],
            actionKey: _currentTask.code,
            allowMultiple: true,
          );
        }
      } catch (_) {
        // Fallback for offline/mock mode
      }
    }

    final updated = _currentTask.copyWith(
      status: 'completed',
      photos: _photos,
      notes: _notesController.text.trim(),
      formValues: values,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text('Laporan "${_currentTask.title}" berhasil dilaporkan'),
            ],
          ),
          backgroundColor: AppColors.statusSuccess,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.of(context).pop(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Dual-Pill Header (matching DashboardScreen top header)
              Row(
                children: [
                  // Left Pill: Back button + Task Title & Armada Context
                  Expanded(
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(30),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: AppColors.border,
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.textPrimary.withValues(
                                alpha: 0.04,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.primaryVariant,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.border,
                                  width: 1.5,
                                ),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.arrow_back_rounded,
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.isReadOnly
                                        ? 'Detail ${_currentTask.title}'
                                        : 'Lapor ${_currentTask.title}',
                                    style: AppTypography.headlineMedium
                                        .copyWith(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    '${widget.movementName} • ${widget.stepTitle}',
                                    style: AppTypography.labelSmall.copyWith(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Right Pill: Task Status Badge Pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: AppColors.border,
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.textPrimary.withValues(
                            alpha: 0.04,
                          ),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _currentTask.status == 'completed'
                                ? AppColors.statusSuccess
                                : (_currentTask.status == 'draft'
                                    ? AppColors.secondaryVariant
                                    : AppColors.primary),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _currentTask.status == 'completed'
                              ? 'Selesai'
                              : (_currentTask.status == 'draft'
                                  ? 'Draft'
                                  : 'Baru'),
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _currentTask.status == 'completed'
                                ? AppColors.statusSuccess
                                : (_currentTask.status == 'draft'
                                    ? AppColors.secondaryVariant
                                    : AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (_isLoadingReport) ...[
                const SizedBox(height: AppSpacing.sm),
                const LinearProgressIndicator(
                  minHeight: 2,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ],

              // OCC Version Conflict Warning Banner
              if (_conflictMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryVariant.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.secondaryVariant,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.secondaryVariant,
                        size: 24,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Konflik Sinkronisasi (OCC)',
                              style: AppTypography.labelSmall.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: AppColors.secondaryVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _conflictMessage!,
                              style: AppTypography.bodyMedium.copyWith(
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: _loadReportDraftFromDbOrServer,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.secondaryVariant,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Muat Ulang dari Server',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Read-only Lock Indicator Banner
              if (widget.isReadOnly) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border, width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.textSecondary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.textSecondary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Hanya PIC yang bertanggung jawab yang dapat mengedit laporan ini',
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.md),

              // Instruction banner (airy and clean)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.textPrimary.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _currentTask.description,
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Form Content Card (Unified Dashboard-style Surface Container)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.textPrimary.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTaskSpecificFields(),

                    const SizedBox(height: AppSpacing.lg),

                    // Multiple Photos Section
                    if (_currentTask.multiplePhotos ||
                        _currentTask.code == 'preparation' ||
                        _currentTask.code == 'ciqp' ||
                        _currentTask.code == 'discharge' ||
                        _currentTask.code == 'dokumen' ||
                        _currentTask.code == 'dokumentasi' ||
                        _currentTask.code == 'lashing' ||
                        _currentTask.code == 'berthing' ||
                        _currentTask.code == 'cast_off' ||
                        _stepSeq == 4) ...[
                      _buildMultiplePhotosSection(),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    // Notes Input
                    Text(
                      'CATATAN TAMBAHAN (OPSIONAL)',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _notesController,
                      readOnly: widget.isReadOnly,
                      enabled: !widget.isReadOnly,
                      maxLines: 3,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Tuliskan catatan kondisi lapangan jika ada...',
                        hintStyle: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                        filled: true,
                        fillColor: AppColors.background,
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
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Action Buttons Row: Simpan Draft & Simpan Laporan / Kembali (Hanya Lihat)
              if (widget.isReadOnly) ...[
                GtdButton(
                  label: 'Kembali (Hanya Lihat)',
                  variant: GtdButtonVariant.outline,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(
                            color: AppColors.secondaryVariant,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _saveDraft,
                        child: Text(
                          'Simpan Draft',
                          style: AppTypography.buttonText.copyWith(
                            color: AppColors.secondaryVariant,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: GtdButton(
                        label: 'Simpan Laporan',
                        onPressed: _submitReport,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }  Widget _buildSlotPhotoCard({
    required String slotKey,
    required String title,
    required String subtitle,
    bool isMandatory = true,
  }) {
    final photoPath = _slotPhotos[slotKey];
    final hasPhoto = photoPath != null && photoPath.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasPhoto ? AppColors.statusSuccess.withValues(alpha: 0.5) : AppColors.border,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: hasPhoto
                  ? AppColors.statusSuccess.withValues(alpha: 0.12)
                  : AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: hasPhoto
                    ? AppColors.statusSuccess.withValues(alpha: 0.3)
                    : AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Icon(
              hasPhoto ? Icons.check_circle_outline : Icons.camera_alt_outlined,
              color: hasPhoto ? AppColors.statusSuccess : AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: AppTypography.headlineMedium.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (isMandatory) ...[
                      const SizedBox(width: 4),
                      const Text(
                        '*',
                        style: TextStyle(
                          color: AppColors.statusError,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  hasPhoto ? 'Foto tersimpan: ${photoPath.split('/').last}' : subtitle,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    color: hasPhoto ? AppColors.statusSuccess : AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (!widget.isReadOnly) ...[
            const SizedBox(width: AppSpacing.sm),
            if (hasPhoto)
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.statusError, size: 20),
                onPressed: () {
                  setState(() {
                    _slotPhotos.remove(slotKey);
                  });
                },
                tooltip: 'Hapus foto',
              )
            else
              InkWell(
                onTap: () {
                  setState(() {
                    _slotPhotos[slotKey] = 'assets/mock/${slotKey}_photo.jpg';
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Foto $title berhasil diambil (Mock)'),
                      duration: const Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_a_photo, size: 14, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'Ambil',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildTaskSpecificFields() {
    // 1. Generic Operational Event Toggle for fallback or custom event_toggle
    if (_currentTask.code == 'operational' || _currentTask.code == 'event_toggle') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('STATUS EVENT OPERASIONAL'),
          EventToggleFieldWidget(
            key: ValueKey('event_toggle_${_currentTask.code}'),
            fieldKey: _currentTask.code,
            label: _currentTask.title,
            enabled: !widget.isReadOnly,
            initialValue: _eventToggleValue != null
                ? jsonEncode(_eventToggleValue)
                : null,
            onChanged: (mapVal) {
              setState(() {
                _eventToggleValue = mapVal;
              });
            },
          ),
        ],
      );
    }

    switch (_currentTask.code) {
      case 'preparation':
      case 'persiapan_kapal':
      case 'persiapan_port':
        const allEquipments = ['Forklift', 'Sling', 'Hook', 'Fender'];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('JENIS EQUIPMENT YANG DIPAKAI'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: allEquipments.map((eq) {
                final isChecked = _selectedEquipments.contains(eq);
                return FilterChip(
                  label: Text(eq),
                  selected: isChecked,
                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                  checkmarkColor: AppColors.primary,
                  backgroundColor: AppColors.background,
                  side: BorderSide(
                    color: isChecked ? AppColors.primary : AppColors.border,
                    width: 1.2,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isChecked ? FontWeight.w700 : FontWeight.w500,
                    color: isChecked ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                  onSelected: widget.isReadOnly
                      ? null
                      : (selected) {
                          setState(() {
                            if (selected) {
                              _selectedEquipments.add(eq);
                            } else {
                              _selectedEquipments.remove(eq);
                            }
                          });
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO UNTUK SETIAP EQUIPMENT YANG DIPILIH'),
            if (_selectedEquipments.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Pilih minimal satu jenis equipment di atas untuk mengunggah foto.',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              ..._selectedEquipments.map((eq) {
                return _buildSlotPhotoCard(
                  slotKey: 'foto_equipment_${eq.toLowerCase()}',
                  title: 'Foto Equipment $eq',
                  subtitle: 'Dokumentasi visual kelayakan alat $eq',
                );
              }),
          ],
        );

      case 'discharge_equipment':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('LOKASI DISCHARGE EQUIPMENT'),
            _buildDropdown(
              value: _selectedDropdown.isEmpty ? 'LCT' : _selectedDropdown,
              items: const ['LCT', 'Longside Mother Vessel'],
              onChanged: (val) {
                if (val != null) setState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO DISCHARGE EQUIPMENT'),
            _buildSlotPhotoCard(
              slotKey: 'foto_discharge_equipment',
              title: 'Foto Discharge Equipment',
              subtitle: 'Foto alat bongkar muat dari LCT / Longside MV',
            ),
          ],
        );

      case 'kargo_mv':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('JUMLAH KARGO ON MOTHER VESSEL'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 5,000.00',
              suffixText: 'Ton',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO KARGO ON MV'),
            _buildSlotPhotoCard(
              slotKey: 'foto_kargo_mv',
              title: 'Foto Kargo on Mother Vessel',
              subtitle: 'Dokumentasi visual kargo di palka / dek MV',
            ),
          ],
        );

      case 'custom_inspection':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('STATUS PEMERIKSAAN BEA CUKAI / CUSTOMS'),
            _buildDropdown(
              value: _selectedDropdown.isEmpty ? 'TIDAK_DIPERLUKAN' : _selectedDropdown,
              items: const ['TIDAK_DIPERLUKAN', 'PROSES', 'SELESAI'],
              onChanged: (val) {
                if (val != null) setState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO CUSTOM INSPECTION (OPSIONAL)'),
            _buildSlotPhotoCard(
              slotKey: 'foto_custom_inspection',
              title: 'Foto Custom Inspection',
              subtitle: 'Dokumentasi pemeriksaan bea cukai di pelabuhan',
              isMandatory: false,
            ),
          ],
        );

      case 'detail_kendaraan':
      case 'vehicle':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('NOMOR POLISI TRUK'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: B 9123 UXT',
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('NAMA PENGEMUDI / SUPIR'),
            _buildTextField(
              controller: _textController2,
              hint: 'Nama supir truk...',
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('DOKUMENTASI KENDARAAN & SURAT'),
            _buildSlotPhotoCard(
              slotKey: 'foto_truk_depan',
              title: 'Foto Truk Depan',
              subtitle: 'Tampak depan beserta plat nomor jelas',
            ),
            _buildSlotPhotoCard(
              slotKey: 'foto_truk_samping',
              title: 'Foto Truk Samping',
              subtitle: 'Tampak samping beserta muatan di bak',
            ),
            _buildSlotPhotoCard(
              slotKey: 'foto_sim_supir',
              title: 'Foto SIM Supir',
              subtitle: 'Foto kartu identitas SIM supir aktif',
            ),
            _buildSlotPhotoCard(
              slotKey: 'foto_stnk_truk',
              title: 'Foto STNK Truk',
              subtitle: 'Foto lembar STNK kendaraan aktif',
            ),
          ],
        );

      case 'muat_barang':
      case 'cargo':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('ITEM CARGO DARI PACKING LIST'),
            _buildPackingListDropdown(),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('QUANTITY MOVED (MUATAN TRUK)'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 25.00',
              suffixText: 'Ton',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        );

      case 'truk_berangkat':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('KONFIRMASI KEBERANGKATAN TRUK (GPS & WAKTU OTOMATIS)'),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_truk_berangkat'),
              fieldKey: 'truk_berangkat',
              label: 'Konfirmasi Truk Berangkat Menuju Site',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggleValue != null
                  ? jsonEncode(_eventToggleValue)
                  : null,
              onChanged: (mapVal) {
                setState(() => _eventToggleValue = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO TRUK BERANGKAT'),
            _buildSlotPhotoCard(
              slotKey: 'foto_truk_berangkat',
              title: 'Foto Truk Berangkat',
              subtitle: 'Dokumentasi visual saat armada truk keluar pintu pelabuhan',
            ),
          ],
        );

      case 'pbm_movement':
      case 'perjalanan_pbm':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('KONFIRMASI PERGERAKAN PBM (GPS & WAKTU OTOMATIS)'),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_anchorage_arrival'),
              fieldKey: 'anchorage_arrival',
              label: 'PBM Tiba di Anchorage Point',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggles['anchorage_arrival'] != null
                  ? jsonEncode(_eventToggles['anchorage_arrival'])
                  : null,
              onChanged: (mapVal) {
                setState(() => _eventToggles['anchorage_arrival'] = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_pbm_arrival_mv'),
              fieldKey: 'pbm_arrival_mv',
              label: 'PBM Tiba di Mother Vessel',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggles['pbm_arrival_mv'] != null
                  ? jsonEncode(_eventToggles['pbm_arrival_mv'])
                  : null,
              onChanged: (mapVal) {
                setState(() => _eventToggles['pbm_arrival_mv'] = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_pbm_onboard_mv'),
              fieldKey: 'pbm_onboard_mv',
              label: 'PBM Onboard Mother Vessel',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggles['pbm_onboard_mv'] != null
                  ? jsonEncode(_eventToggles['pbm_onboard_mv'])
                  : null,
              onChanged: (mapVal) {
                setState(() => _eventToggles['pbm_onboard_mv'] = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO DISCHARGE EQUIPMENT'),
            _buildSlotPhotoCard(
              slotKey: 'foto_discharge_equipment',
              title: 'Foto Discharge Equipment',
              subtitle: 'Foto alat bongkar muat dari LCT / MV',
            ),
          ],
        );

      case 'berthing':
      case 'sandar_longside':
      case 'jadwal_sandar':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('KONFIRMASI PROSES SANDAR TONGKANG'),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_barge_berthing_mv'),
              fieldKey: 'barge_berthing_mv',
              label: 'Konfirmasi Proses Sandar ke Mother Vessel',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggles['barge_berthing_mv'] != null
                  ? jsonEncode(_eventToggles['barge_berthing_mv'])
                  : null,
              onChanged: (mapVal) {
                setState(() => _eventToggles['barge_berthing_mv'] = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO PROSES SANDAR TONGKANG'),
            _buildSlotPhotoCard(
              slotKey: 'foto_proses_sandar_mv',
              title: 'Foto Proses Sandar',
              subtitle: 'Dokumentasi visual tongkang saat proses sandar ke MV',
            ),
          ],
        );

      case 'cast_off':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('FOTO BARGE CAST OFF'),
            _buildSlotPhotoCard(
              slotKey: 'foto_barge_cast_off',
              title: 'Foto Barge Cast Off',
              subtitle: 'Dokumentasi tongkang lepas tali sandar dari MV',
            ),
          ],
        );

      case 'discharge':
      case 'bongkar_mv':
      case 'discharge_port':
        final allocatedQty =
            double.tryParse(_textController1.text.replaceAll(',', '')) ?? 1250.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('JUMLAH KARGO NAIK KE MOTHER VESSEL'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 1,250.00',
              suffixText: 'Ton',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('STATUS PROSES BONGKAR'),
            _buildDropdown(
              value: _selectedDropdown.contains('Proses') || _selectedDropdown.contains('Progress') ? 'In Progress' : (_selectedDropdown == 'Finished' ? 'Finished' : 'Start'),
              items: const ['Start', 'In Progress', 'Finished'],
              onChanged: (val) {
                if (val != null) setState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('PROGRESS BONGKAR BERULANG (DISCHARGE LOGS)'),
            const SizedBox(height: 4),
            DischargeProgressLoggerWidget(
              sessionId: widget.sessionId ?? 'session-demo',
              checkpointId: widget.checkpointId ?? 'checkpoint-demo',
              movementId: widget.movementId,
              allocatedQuantity: allocatedQty,
              unit: 'Ton',
              enabled: !widget.isReadOnly,
            ),
          ],
        );

      case 'ciqp':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('NOMOR CIQP / CLEARANCE'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: CIQP-JKT-8821',
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('STATUS PEMERIKSAAN CIQP'),
            _buildDropdown(
              value: _selectedDropdown,
              items: const ['CLEARED', 'IN_PROGRESS', 'PENDING', 'REJECTED'],
              onChanged: (val) {
                if (val != null) setState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('TANGGAL BERLAKU'),
            _buildTextField(
              controller: _textController2,
              hint: 'DD/MM/YYYY',
              suffixIcon: Icons.calendar_today_outlined,
            ),
          ],
        );

      case 'lashing':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('STATUS PENGERJAAN LASHING'),
            _buildDropdown(
              value: _selectedDropdown,
              items: const [
                'Sudah dilakukan & aman',
                'Perlu perkuatan sling',
                'Dalam proses pengerjaan',
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('JENIS PENGAMAN / SLING'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: Rantai baja 16mm & wire rope 24mm',
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO LASHING TONGKANG'),
            _buildSlotPhotoCard(
              slotKey: 'foto_lashing_tongkang',
              title: 'Foto Lashing Tongkang',
              subtitle: 'Foto penguncian muatan & wire lashing tongkang',
            ),
          ],
        );

      case 'quantity':
        final isWaterborne = _stepSeq <= 2;
        final allocatedQty =
            double.tryParse(_textController1.text.replaceAll(',', '')) ?? 1250.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('QUANTITY / TONNAGE AKTUAL'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 1,250.00',
              suffixText: 'Ton',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('WAKTU PENGUKURAN / SOUNDING'),
            _buildTextField(
              controller: _textController2,
              hint: '12 Sep 2026 14:30 WIB',
              suffixIcon: Icons.access_time_rounded,
            ),
            if (isWaterborne) ...[
              const SizedBox(height: AppSpacing.lg),
              _buildFieldLabel('PROGRESS BONGKAR MUATAN (LOG CUMULATIVE)'),
              const SizedBox(height: 4),
              DischargeProgressLoggerWidget(
                sessionId: widget.sessionId ?? 'session-demo',
                checkpointId: widget.checkpointId ?? 'checkpoint-demo',
                movementId: widget.movementId,
                allocatedQuantity: allocatedQty,
                unit: 'Ton',
                enabled: !widget.isReadOnly,
              ),
            ],
          ],
        );

      case 'dokumen':
        final isStep3 = _stepSeq == 3;
        final isStep4 = _stepSeq == 4;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('NOMOR SURAT JALAN / MANIFEST'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: DO-PLB-2026-092',
            ),
            if (isStep3) ...[
              const SizedBox(height: AppSpacing.md),
              _buildFieldLabel('ITEM CARGO (PACKING LIST)'),
              _buildPackingListDropdown(),
            ],
            if (isStep4) ...[
              const SizedBox(height: AppSpacing.md),
              _buildFieldLabel('NAMA PENERIMA DI SITE (POD)'),
              _buildTextField(
                controller: _recipientController,
                hint: 'Nama PIC penerima site...',
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.statusPending.withValues(alpha: 0.1),
                  borderRadius: AppRadius.borderSm,
                  border: Border.all(
                    color: AppColors.statusPending.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.assignment_turned_in_outlined,
                      size: 18,
                      color: AppColors.statusPending,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Lampirkan foto surat jalan fisik bertanda tangan dan berstempel cap penerima site.',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 11,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );

      case 'dokumentasi':
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildPackingListDropdown() {
    final packingAsync = ref.watch(
      packingListItemsProvider(widget.sessionId ?? 'session-demo'),
    );

    return packingAsync.when(
      data: (items) {
        if (items.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.statusError.withValues(alpha: 0.08),
              borderRadius: AppRadius.borderSm,
              border: Border.all(
                color: AppColors.statusError.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 20,
                  color: AppColors.statusError,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Data item packing list tidak tersedia dari server. Pelaporan kargo truk tidak dapat diselesaikan.',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.statusError,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final options = items.map((i) => i.label).toList();
        final currentVal = options.contains(_selectedPackingListItem)
            ? _selectedPackingListItem!
            : options.first;

        if (_selectedPackingListItem != currentVal) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() => _selectedPackingListItem = currentVal);
            }
          });
        }

        return _buildDropdown(
          value: currentVal,
          items: options,
          onChanged: (val) {
            if (val != null) {
              setState(() => _selectedPackingListItem = val);
            }
          },
        );
      },
      loading: () => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: AppRadius.borderSm,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Text(
              'Memuat daftar cargo packing list...',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      error: (err, _) => Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.statusError.withValues(alpha: 0.08),
          borderRadius: AppRadius.borderSm,
          border: Border.all(
            color: AppColors.statusError.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 20,
              color: AppColors.statusError,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Gagal memuat item packing list dari server: $err',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.statusError,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMultiplePhotosSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'DOKUMENTASI FOTO (MULTIPLE)',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              '${_photos.length} foto terlampir',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 11,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Photo Grid (Mock Thumbnails + Add Photo Button)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ..._photos.asMap().entries.map((entry) {
              final index = entry.key;
              return Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  borderRadius: AppRadius.borderSm,
                  border: Border.all(color: AppColors.border),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.image_outlined,
                            size: 26,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Foto ${index + 1}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!widget.isReadOnly)
                      Positioned(
                        top: 2,
                        right: 2,
                        child: InkWell(
                          onTap: () => _removePhoto(index),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.statusError,
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 11,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),

            // [+ Tambah Foto] Tile Button (only when editable)
            if (!widget.isReadOnly)
              InkWell(
                onTap: _addMockPhoto,
                borderRadius: AppRadius.borderSm,
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppRadius.borderSm,
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        size: 22,
                        color: AppColors.primary,
                      ),
                      SizedBox(height: 4),
                      Text(
                        '+ Foto',
                        style: TextStyle(
                          fontSize: 10.5,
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
      ],
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    IconData? suffixIcon,
    String? suffixText,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      readOnly: widget.isReadOnly,
      enabled: !widget.isReadOnly,
      keyboardType: keyboardType,
      style: AppTypography.bodyMedium.copyWith(
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        suffixIcon: suffixIcon != null
            ? Icon(suffixIcon, size: 18, color: AppColors.textSecondary)
            : null,
        suffixText: suffixText,
        suffixStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: AppRadius.borderSm,
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderSm,
          borderSide: const BorderSide(color: AppColors.border),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.borderSm,
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : items.first,
          isExpanded: true,
          items: items.map((e) {
            return DropdownMenuItem<String>(
              value: e,
              child: Text(
                e,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            );
          }).toList(),
          onChanged: widget.isReadOnly ? null : onChanged,
        ),
      ),
    );
  }
}
