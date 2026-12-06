import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/error_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../../shared/widgets/gtd_card.dart';
import '../../data/repositories/online_report_repository.dart';
import '../../domain/entities/packing_list_item.dart';
import '../models/mock_report_task.dart';
import '../providers/report_providers.dart';
import '../widgets/discharge_progress_logger_widget.dart';
import '../widgets/event_toggle_field_widget.dart';
import '../../../assignments/presentation/providers/packing_list_progress_providers.dart';
import '../../../master_data/presentation/providers/master_data_providers.dart';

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
  ConsumerState<ReportTaskFormScreen> createState() =>
      _ReportTaskFormScreenState();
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
  bool _isSubmitting = false;
  String? _loadErrorMessage;

  int get _stepSeq {
    if (widget.sequence != null) return widget.sequence!;
    final lower = widget.stepTitle.toLowerCase();
    if (lower.contains('1') || lower.contains('sts') || lower.contains('kapal'))
      return 1;
    if (lower.contains('2') ||
        lower.contains('sandar') ||
        lower.contains('pelabuhan'))
      return 2;
    if (lower.contains('3') ||
        lower.contains('truck') ||
        lower.contains('truk') ||
        lower.contains('darat'))
      return 3;
    if (lower.contains('4') ||
        lower.contains('site') ||
        lower.contains('pod') ||
        lower.contains('terima'))
      return 4;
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
        _textController2.text =
            task.formValues['tanggal_berlaku']?.toString() ?? '';
      } else if (_textController2.text.isEmpty) {
        _textController2.text = '12 Sep 2026';
      }
      if (task.formValues.containsKey('status_ciqp')) {
        _selectedDropdown =
            task.formValues['status_ciqp']?.toString() ?? 'CLEARED';
      }
      if (task.formValues.containsKey('foto_ciqp_approval')) {
        _slotPhotos['foto_ciqp_approval'] = task
            .formValues['foto_ciqp_approval']
            .toString();
      }
    } else if (task.code == 'quantity') {
      if (task.formValues.containsKey('quantity')) {
        _textController1.text = task.formValues['quantity']?.toString() ?? '';
      } else if (_textController1.text.isEmpty) {
        _textController1.text = '1,250.00';
      }
      if (task.formValues.containsKey('waktu_ukur') ||
          task.formValues.containsKey('waktu_timbang')) {
        _textController2.text =
            task.formValues['waktu_ukur']?.toString() ??
            task.formValues['waktu_timbang']?.toString() ??
            '';
      } else if (_textController2.text.isEmpty) {
        _textController2.text = '12 Sep 2026 14:30 WIB';
      }
    } else if (task.code == 'dokumen') {
      if (task.formValues.containsKey('nomor_dokumen') ||
          task.formValues.containsKey('nomor_surat_jalan')) {
        _textController1.text =
            task.formValues['nomor_dokumen']?.toString() ??
            task.formValues['nomor_surat_jalan']?.toString() ??
            '';
      }
      if (task.formValues.containsKey('nama_penerima') ||
          task.formValues.containsKey('nama_penerima_site')) {
        _recipientController.text =
            task.formValues['nama_penerima']?.toString() ??
            task.formValues['nama_penerima_site']?.toString() ??
            '';
      }
      if (task.formValues.containsKey('packing_list_item')) {
        _selectedPackingListItem = task.formValues['packing_list_item']
            ?.toString();
      }
    } else if (task.code == 'lashing') {
      if (task.formValues.containsKey('status_lashing')) {
        _selectedDropdown =
            task.formValues['status_lashing']?.toString() ??
            'Sudah dilakukan & aman';
      }
      if (task.formValues.containsKey('jenis_pengaman')) {
        _textController1.text =
            task.formValues['jenis_pengaman']?.toString() ?? '';
      } else if (_textController1.text.isEmpty) {
        _textController1.text = _stepSeq == 1
            ? 'Rantai baja 16mm & wire rope 24mm'
            : 'Rantai pengikat baja & belt sling 5 ton';
      }
      if (task.formValues.containsKey('foto_lashing_tongkang')) {
        _slotPhotos['foto_lashing_tongkang'] = task
            .formValues['foto_lashing_tongkang']
            .toString();
      }
      if (task.formValues.containsKey('foto_lashing_truk')) {
        _slotPhotos['foto_lashing_truk'] = task.formValues['foto_lashing_truk']
            .toString();
      }
    } else if (task.code == 'preparation' || task.code == 'persiapan_kapal') {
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
      } else {
        _selectedEquipments = ['Forklift', 'Sling', 'Hook', 'Fender'];
      }
      if (task.formValues.containsKey('foto_equipment_lct')) {
        _slotPhotos['foto_equipment_lct'] = task
            .formValues['foto_equipment_lct']
            .toString();
      }
      for (final eq in ['forklift', 'sling', 'hook', 'fender']) {
        final key = 'foto_equipment_$eq';
        if (task.formValues.containsKey(key)) {
          _slotPhotos[key] = task.formValues[key].toString();
        }
      }
    } else if (task.code == 'persiapan_port') {
      _selectedEquipments = ['Crane', 'Sling', 'Hook'];
      if (task.formValues.containsKey('foto_crane_sling_prep')) {
        _slotPhotos['foto_crane_sling_prep'] = task
            .formValues['foto_crane_sling_prep']
            .toString();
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
        _slotPhotos['foto_discharge_equipment'] = task
            .formValues['foto_discharge_equipment']
            .toString();
      }
    } else if (task.code == 'berthing') {
      if (task.formValues.containsKey('waktu_sandar')) {
        _textController2.text =
            task.formValues['waktu_sandar']?.toString() ?? '';
      } else if (_textController2.text.isEmpty) {
        _textController2.text = '2026-10-26 14:30:00';
      }
      if (task.formValues.containsKey('berthing_pelindo')) {
        final parsed = _parseToggle(task.formValues['berthing_pelindo']);
        if (parsed != null) _eventToggles['berthing_pelindo'] = parsed;
      }
      if (task.formValues.containsKey('barge_berthing_mv')) {
        final parsed = _parseToggle(task.formValues['barge_berthing_mv']);
        if (parsed != null) _eventToggles['barge_berthing_mv'] = parsed;
      }
      if (task.formValues.containsKey('foto_berthing_pelindo')) {
        _slotPhotos['foto_berthing_pelindo'] = task
            .formValues['foto_berthing_pelindo']
            .toString();
      }
      if (task.formValues.containsKey('foto_proses_sandar_mv')) {
        _slotPhotos['foto_proses_sandar_mv'] = task
            .formValues['foto_proses_sandar_mv']
            .toString();
      }
    } else if (task.code == 'cast_off') {
      if (task.formValues.containsKey('barge_cast_off')) {
        final parsed = _parseToggle(task.formValues['barge_cast_off']);
        if (parsed != null) _eventToggleValue = parsed;
      }
      if (task.formValues.containsKey('foto_barge_cast_off')) {
        _slotPhotos['foto_barge_cast_off'] = task
            .formValues['foto_barge_cast_off']
            .toString();
      }
      if (task.formValues.containsKey('catatan_tambahan') &&
          task.formValues['catatan_tambahan'] != null) {
        _notesController.text = task.formValues['catatan_tambahan'].toString();
      }
    } else if (task.code == 'discharge' || task.code == 'bongkar_mv') {
      if (task.formValues.containsKey('jumlah_dipindah_sesi')) {
        _textController1.text =
            task.formValues['jumlah_dipindah_sesi']?.toString() ?? '';
      } else if (task.formValues.containsKey('jumlah_kargo_naik_mv')) {
        _textController1.text =
            task.formValues['jumlah_kargo_naik_mv']?.toString() ?? '';
      } else if (task.formValues.containsKey('quantity')) {
        _textController1.text = task.formValues['quantity']?.toString() ?? '';
      } else if (_textController1.text.isEmpty) {
        _textController1.text = '1,250.00';
      }
      if (task.formValues.containsKey('status_bongkar')) {
        _selectedDropdown =
            task.formValues['status_bongkar']?.toString() ?? 'IN_PROGRESS';
      } else if (task.formValues.containsKey('status_proses_bongkar')) {
        _selectedDropdown =
            task.formValues['status_proses_bongkar']?.toString() ??
            'IN_PROGRESS';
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
    } else if (task.code == 'sandar_longside') {
      if (task.formValues.containsKey('nama_tongkang')) {
        _selectedDropdown =
            task.formValues['nama_tongkang']?.toString() ?? widget.movementName;
      }
      if (task.formValues.containsKey('kapasitas_tongkang')) {
        _textController2.text =
            task.formValues['kapasitas_tongkang']?.toString() ?? '5000';
      } else if (_textController2.text.isEmpty) {
        _textController2.text = '5000';
      }
      if (task.formValues.containsKey('sandar_longside')) {
        final parsed = _parseToggle(task.formValues['sandar_longside']);
        if (parsed != null) _eventToggles['sandar_longside'] = parsed;
      }
      if (task.formValues.containsKey('foto_sandar_longside')) {
        _slotPhotos['foto_sandar_longside'] = task
            .formValues['foto_sandar_longside']
            .toString();
      }
    } else if (task.code == 'jadwal_sandar') {
      if (task.formValues.containsKey('dermaga_pelindo')) {
        _selectedDropdown =
            task.formValues['dermaga_pelindo']?.toString() ??
            'Dermaga 01 Semayang';
      }
      if (task.formValues.containsKey('jadwal_sandar_pelindo')) {
        _textController2.text =
            task.formValues['jadwal_sandar_pelindo']?.toString() ?? '';
      } else if (_textController2.text.isEmpty) {
        _textController2.text = '2026-10-26 14:00:00';
      }
    } else if (task.code == 'discharge_port') {
      if (task.formValues.containsKey('jumlah_didischarge_sesi')) {
        _textController1.text =
            task.formValues['jumlah_didischarge_sesi']?.toString() ?? '';
      } else if (_textController1.text.isEmpty) {
        _textController1.text = '1,250.00';
      }
      if (task.formValues.containsKey('status_discharge')) {
        _selectedDropdown =
            task.formValues['status_discharge']?.toString() ?? 'IN_PROGRESS';
      }
      if (task.formValues.containsKey('foto_discharge_port')) {
        _slotPhotos['foto_discharge_port'] = task
            .formValues['foto_discharge_port']
            .toString();
      }
    } else if (task.code == 'storage') {
      if (task.formValues.containsKey('lokasi_storage')) {
        _selectedDropdown =
            task.formValues['lokasi_storage']?.toString() ??
            'Lapangan Penumpukan A1';
      }
      if (task.formValues.containsKey('foto_cargo_temporary_storage')) {
        _slotPhotos['foto_cargo_temporary_storage'] = task
            .formValues['foto_cargo_temporary_storage']
            .toString();
      }
    } else if (task.code == 'detail_kendaraan' || task.code == 'vehicle') {
      if (task.formValues.containsKey('license_plate')) {
        _textController1.text =
            task.formValues['license_plate']?.toString() ?? '';
      } else if (_textController1.text.isEmpty) {
        _textController1.text = widget.movementName.isNotEmpty
            ? widget.movementName
            : 'B 9123 UXT';
      }
      if (task.formValues.containsKey('driver_name')) {
        _textController2.text =
            task.formValues['driver_name']?.toString() ?? '';
      } else if (_textController2.text.isEmpty) {
        _textController2.text = 'Pak Ahmad';
      }
      for (final slot in [
        'foto_truk_depan',
        'foto_truk_samping',
        'foto_sim_supir',
        'foto_stnk_truk',
      ]) {
        if (task.formValues.containsKey(slot)) {
          _slotPhotos[slot] = task.formValues[slot].toString();
        }
      }
    } else if (task.code == 'muat_barang' || task.code == 'cargo') {
      if (task.formValues.containsKey('quantity_moved')) {
        _textController1.text =
            task.formValues['quantity_moved']?.toString() ?? '';
      } else if (_textController1.text.isEmpty) {
        _textController1.text = '25.00';
      }
      if (task.formValues.containsKey('packing_list_item')) {
        _selectedPackingListItem = task.formValues['packing_list_item']
            ?.toString();
      }
    } else if (task.code == 'truk_berangkat') {
      if (task.formValues.containsKey('truk_berangkat')) {
        final parsed = _parseToggle(task.formValues['truk_berangkat']);
        if (parsed != null) _eventToggleValue = parsed;
      }
      if (task.formValues.containsKey('foto_truk_berangkat')) {
        _slotPhotos['foto_truk_berangkat'] = task
            .formValues['foto_truk_berangkat']
            .toString();
      }
    } else if (task.code == 'surat_jalan') {
      if (task.formValues.containsKey('nomor_surat_jalan')) {
        _textController1.text =
            task.formValues['nomor_surat_jalan']?.toString() ?? '';
      } else if (_textController1.text.isEmpty) {
        _textController1.text = 'DO-PLB-2026-092';
      }
      if (task.formValues.containsKey('foto_surat_jalan')) {
        _slotPhotos['foto_surat_jalan'] = task.formValues['foto_surat_jalan']
            .toString();
      }
    } else if (task.code == 'penerimaan_site' || task.code == 'site_delivery') {
      if (task.formValues.containsKey('nama_penerima_site')) {
        _recipientController.text =
            task.formValues['nama_penerima_site']?.toString() ?? '';
      }
      if (task.formValues.containsKey('kondisi_barang')) {
        _selectedDropdown =
            task.formValues['kondisi_barang']?.toString() ?? 'LENGKAP_DAN_BAIK';
      }
      if (task.formValues.containsKey('foto_surat_jalan_ttd_cap')) {
        _slotPhotos['foto_surat_jalan_ttd_cap'] = task
            .formValues['foto_surat_jalan_ttd_cap']
            .toString();
      }
    }

    if (task.notes != null && task.notes!.isNotEmpty) {
      _notesController.text = task.notes!;
    }
  }

  Future<void> _loadReportDraftFromDbOrServer() async {
    final sessionId = widget.sessionId;
    final checkpointId = widget.checkpointId;
    final isGeneral =
        widget.movementId.isEmpty ||
        widget.movementId == 'general' ||
        widget.movementId == widget.checkpointId ||
        _currentTask.scope == 'CHECKPOINT';
    final movementId = isGeneral ? 'general' : widget.movementId;

    if (sessionId == null || checkpointId == null) return;

    if (mounted) {
      setState(() {
        _isLoadingReport = true;
        _loadErrorMessage = null;
      });
    }

    final repo = ref.read(reportRepositoryProvider);

    // 1. Check for OCC version conflict (Offline-First Drift outbox or clears stale Online-Only banner on reload)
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

    // 2. Load latest report from server (or local Drift repository)
    try {
      final serverReport = repo is OnlineReportRepository
          ? await repo.getReportByCheckpointAndMovement(
              checkpointId,
              movementId,
              sessionId: sessionId,
            )
          : await repo.getReportByCheckpointAndMovement(
              checkpointId,
              movementId,
            );

      if (serverReport != null && mounted) {
        setState(() {
          if (serverReport.fieldValues.isNotEmpty) {
            final mergedValues = Map<String, dynamic>.from(
              _currentTask.formValues,
            )..addAll(serverReport.fieldValues);
            _currentTask = _currentTask.copyWith(
              formValues: mergedValues,
              notes: (serverReport.notes.isNotEmpty
                  ? serverReport.notes
                  : _currentTask.notes),
              status: serverReport.status.isNotEmpty
                  ? serverReport.status
                  : _currentTask.status,
            );
            _populateControllersFromTask(_currentTask);
          } else if (serverReport.notes.isNotEmpty &&
              _notesController.text.isEmpty) {
            _notesController.text = serverReport.notes;
          }

          if (serverReport.photoPaths.isNotEmpty && _photos.isEmpty) {
            _photos = List<String>.from(serverReport.photoPaths);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadErrorMessage = ErrorConstants.resolveError(e).message;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingReport = false;
        });
      }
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
        _currentTask.code == 'persiapan_kapal') {
      values['jenis_equipment'] = _selectedEquipments;
      values['equipment_selected'] = _selectedEquipments;
      values['equipment_sts'] = _selectedEquipments;
      values['kesiapan_unit'] = _selectedEquipments;
    } else if (_currentTask.code == 'persiapan_port') {
      values['jenis_equipment'] = _selectedEquipments;
      values['equipment_port'] = _selectedEquipments;
    } else if (_currentTask.code == 'sandar_longside') {
      values['nama_tongkang'] = _selectedDropdown.isNotEmpty
          ? _selectedDropdown
          : _textController1.text.trim();
      values['kapasitas_tongkang'] = _textController2.text.trim();
      for (final entry in _eventToggles.entries) {
        values[entry.key] = entry.value;
      }
    } else if (_currentTask.code == 'jadwal_sandar') {
      values['dermaga_pelindo'] = _selectedDropdown;
      values['berth_id'] = _selectedDropdown;
      values['jadwal_sandar_pelindo'] = _textController2.text.trim();
    } else if (_currentTask.code == 'berthing') {
      values['waktu_sandar'] = _textController2.text.trim();
      for (final entry in _eventToggles.entries) {
        values[entry.key] = entry.value;
      }
    } else if (_currentTask.code == 'discharge_port') {
      values['jumlah_didischarge_sesi'] = _textController1.text.trim();
      values['quantity'] = _textController1.text.trim();
      values['status_discharge'] = _selectedDropdown;
      values['satuan'] = 'Ton';
    } else if (_currentTask.code == 'storage') {
      values['lokasi_storage'] = _selectedDropdown;
      values['storage_location_id'] = _selectedDropdown;
    } else if (_currentTask.code == 'detail_kendaraan' ||
        _currentTask.code == 'vehicle') {
      values['license_plate'] = _textController1.text.trim();
      values['driver_name'] = _textController2.text.trim();
    } else if (_currentTask.code == 'muat_barang' ||
        _currentTask.code == 'cargo') {
      final activeItem = _resolveSelectedPackingItem();
      values['quantity_moved'] = _textController1.text.trim();
      values['satuan'] = activeItem?.unit ?? 'Ton';
      if (_selectedPackingListItem != null) {
        values['packing_list_item'] = _selectedPackingListItem;
      }
      if (activeItem != null && activeItem.id.isNotEmpty) {
        values['packing_list_item_id'] = activeItem.id;
      }
    } else if (_currentTask.code == 'truk_berangkat') {
      if (_eventToggleValue != null) {
        values['truk_berangkat'] = _eventToggleValue;
      }
    } else if (_currentTask.code == 'surat_jalan') {
      values['nomor_surat_jalan'] = _textController1.text.trim();
      values['nomor_dokumen'] = _textController1.text.trim();
    } else if (_currentTask.code == 'penerimaan_site' ||
        _currentTask.code == 'site_delivery') {
      final activeItem = _resolveSelectedPackingItem();
      values['nama_penerima_site'] = _recipientController.text.trim();
      values['nama_penerima'] = _recipientController.text.trim();
      values['kondisi_barang'] = _selectedDropdown;
      if (_textController1.text.trim().isNotEmpty) {
        values['jumlah_diterima'] = _textController1.text.trim();
      }
      if (_selectedPackingListItem != null) {
        values['packing_list_item'] = _selectedPackingListItem;
      }
      if (activeItem != null && activeItem.id.isNotEmpty) {
        values['packing_list_item_id'] = activeItem.id;
      }
      values['trigger_finance'] = 'AUTOMATED_ON_COMPLETION';
    } else if (_currentTask.code == 'lashing') {
      values['status_lashing'] = _selectedDropdown;
      values['jenis_pengaman'] = _textController1.text.trim();
    } else if (_currentTask.code == 'cast_off') {
      values['catatan_tambahan'] = _notesController.text.trim();
      if (_eventToggleValue != null) {
        values['barge_cast_off'] = _eventToggleValue;
      }
    } else if (_currentTask.code == 'discharge' ||
        _currentTask.code == 'bongkar_mv') {
      values['jumlah_dipindah_sesi'] = _textController1.text.trim();
      values['quantity'] = _textController1.text.trim();
      values['status_bongkar'] = _selectedDropdown;
      values['satuan'] = 'Ton';
    } else if (_currentTask.code == 'pbm_movement' ||
        _currentTask.code == 'perjalanan_pbm') {
      for (final entry in _eventToggles.entries) {
        values[entry.key] = entry.value;
      }
    } else if (_currentTask.code == 'discharge_equipment') {
      values['lokasi_discharge_equipment'] = _selectedDropdown;
    } else if (_currentTask.code == 'kargo_mv') {
      values['jumlah_kargo_mv'] = _textController1.text.trim();
    } else if (_currentTask.code == 'custom_inspection') {
      values['status_custom_inspection'] = _selectedDropdown;
    } else if (_currentTask.code == 'quantity') {
      values['quantity'] = _textController1.text.trim();
      values['waktu_ukur'] = _textController2.text.trim();
    } else if (_currentTask.code == 'dokumen' ||
        _currentTask.code == 'documentation') {
      values['nomor_dokumen'] = _textController1.text.trim();
      values['nomor_surat_jalan'] = _textController1.text.trim();
      if (_stepSeq == 3 && _selectedPackingListItem != null) {
        values['packing_list_item'] = _selectedPackingListItem;
      } else if (_stepSeq == 4) {
        values['nama_penerima'] = _recipientController.text.trim();
        values['nama_penerima_site'] = _recipientController.text.trim();
        values['kondisi_barang'] = _selectedDropdown;
        values['trigger_finance'] = 'AUTOMATED_ON_COMPLETION';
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
    if (widget.isReadOnly || _isSubmitting) return;

    final values = _collectFormValues();
    final (reportLat, reportLng) = _extractGpsCoordinates(values);

    if (widget.sessionId != null && widget.checkpointId != null) {
      final isGeneral =
          widget.movementId.isEmpty ||
          widget.movementId == 'general' ||
          widget.movementId == widget.checkpointId ||
          _currentTask.scope == 'CHECKPOINT';
      final effectiveMovementId = isGeneral ? 'general' : widget.movementId;
      final reportId = isGeneral
          ? 'REP-${widget.checkpointId}-GENERAL'
          : 'REP-${widget.checkpointId}-${widget.movementId}';

      setState(() => _isSubmitting = true);
      try {
        await ref
            .read(reportRepositoryProvider)
            .saveReportDraft(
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

        for (final entry in _slotPhotos.entries) {
          if (entry.value.isNotEmpty) {
            await ref
                .read(reportRepositoryProvider)
                .savePhotoMetadata(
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

        for (int i = 0; i < _photos.length; i++) {
          await ref
              .read(reportRepositoryProvider)
              .savePhotoMetadata(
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
      } on ApiException catch (e) {
        if (mounted) {
          final isOccConflict =
              e.isConflict || e.errorCode == 'VERSION_CONFLICT';
          setState(() {
            _isSubmitting = false;
            if (isOccConflict) {
              _conflictMessage = e.message.isNotEmpty
                  ? e.message
                  : 'Laporan telah diperbarui di server (OCC). Muat ulang dari server sebelum menyimpan kembali.';
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isOccConflict
                    ? (_conflictMessage ??
                        'Konflik versi laporan (OCC). Silakan muat ulang dari server.')
                    : 'Gagal mengirim laporan ke server: ${ErrorConstants.resolveError(e).message}',
              ),
              backgroundColor: isOccConflict
                  ? AppColors.statusWarning
                  : AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      } catch (e) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gagal menyimpan draft ke server: ${ErrorConstants.resolveError(e).message}',
              ),
              backgroundColor: AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }
      if (mounted) {
        setState(() => _isSubmitting = false);
      }

      ref.invalidate(
        checkpointPackingListProgressProvider((
          sessionId: widget.sessionId!,
          checkpointId: widget.checkpointId!,
        )),
      );

      final repo = ref.read(reportRepositoryProvider);
      if (mounted &&
          repo is OnlineReportRepository &&
          repo.lastWarnings.isNotEmpty) {
        await _showServerWarningsDialog(repo.lastWarnings);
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
              Icon(
                AppIcons.draft,
                color: Colors.white,
                size: AppIconSize.status,
              ),
              SizedBox(width: 8),
              Text('Draft laporan berhasil disimpan ke server'),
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
    if (widget.isReadOnly || _isSubmitting) return;

    // 1. Step 4 POD Validation
    if (_stepSeq == 4 &&
        (_currentTask.code == 'dokumen' ||
            _currentTask.code == 'penerimaan_site' ||
            _currentTask.code == 'site_delivery')) {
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
      final hasPodPhoto =
          _slotPhotos['foto_surat_jalan_ttd_cap'] != null &&
          _slotPhotos['foto_surat_jalan_ttd_cap']!.isNotEmpty;
      if (_photos.isEmpty && !hasPodPhoto) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Foto surat jalan bertanda tangan penerima & cap basah / POD wajib diunggah.',
            ),
            backgroundColor: AppColors.statusError,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    // 2. Step 3 Packing List Selection & BULK Weighbridge Ticket Validation
    if (_stepSeq == 3 &&
        (_currentTask.code == 'dokumen' ||
            _currentTask.code == 'muat_barang' ||
            _currentTask.code == 'cargo')) {
      final packingItems =
          ref
              .read(packingListItemsProvider(widget.sessionId ?? 'session-demo'))
              .valueOrNull ??
          const <PackingListItem>[];
      if (packingItems.isNotEmpty) {
        if (_selectedPackingListItem == null ||
            _selectedPackingListItem!.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Item packing list dari server wajib dipilih.'),
              backgroundColor: AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        final activeItem = _resolveSelectedPackingItem();
        final isBulkSelected = activeItem?.isBulk ?? false;
        if (isBulkSelected) {
          final hasTicketPhoto =
              (_slotPhotos['foto_tiket_timbang'] != null &&
                  _slotPhotos['foto_tiket_timbang']!.isNotEmpty) ||
              _photos.isNotEmpty;
          if (!hasTicketPhoto) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Foto tiket timbang wajib diunggah untuk barang curah (BULK).',
                ),
                backgroundColor: AppColors.statusError,
                behavior: SnackBarBehavior.floating,
              ),
            );
            return;
          }
        }
      }
    }

    // 3. Operational Event Toggle Validation
    if (_currentTask.code == 'operational' ||
        _currentTask.code == 'event_toggle' ||
        _currentTask.code == 'berthing' ||
        _currentTask.code == 'cast_off') {
      if (_eventToggleValue != null &&
          _eventToggleValue!['status'] == 'pending_gps') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Konfirmasi event gagal: Lokasi GPS belum tersedia pada perangkat.',
            ),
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
      final isGeneral =
          widget.movementId.isEmpty ||
          widget.movementId == 'general' ||
          widget.movementId == widget.checkpointId ||
          _currentTask.scope == 'CHECKPOINT';
      final effectiveMovementId = isGeneral ? 'general' : widget.movementId;
      final reportId = isGeneral
          ? 'REP-${widget.checkpointId}-GENERAL'
          : 'REP-${widget.checkpointId}-${widget.movementId}';

      setState(() => _isSubmitting = true);
      try {
        await ref
            .read(reportRepositoryProvider)
            .saveReportDraft(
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

        for (final entry in _slotPhotos.entries) {
          if (entry.value.isNotEmpty) {
            await ref
                .read(reportRepositoryProvider)
                .savePhotoMetadata(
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

        for (int i = 0; i < _photos.length; i++) {
          await ref
              .read(reportRepositoryProvider)
              .savePhotoMetadata(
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
      } on ApiException catch (e) {
        if (mounted) {
          final isOccConflict =
              e.isConflict || e.errorCode == 'VERSION_CONFLICT';
          setState(() {
            _isSubmitting = false;
            if (isOccConflict) {
              _conflictMessage = e.message.isNotEmpty
                  ? e.message
                  : 'Laporan telah diperbarui di server (OCC). Muat ulang dari server sebelum menyimpan kembali.';
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isOccConflict
                    ? (_conflictMessage ??
                        'Konflik versi laporan (OCC). Silakan muat ulang dari server.')
                    : 'Gagal mengirim laporan ke server: ${ErrorConstants.resolveError(e).message}',
              ),
              backgroundColor: isOccConflict
                  ? AppColors.statusWarning
                  : AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      } catch (e) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gagal mengirim laporan ke server: ${ErrorConstants.resolveError(e).message}',
              ),
              backgroundColor: AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }
      if (mounted) {
        setState(() => _isSubmitting = false);
      }

      ref.invalidate(
        checkpointPackingListProgressProvider((
          sessionId: widget.sessionId!,
          checkpointId: widget.checkpointId!,
        )),
      );

      final repo = ref.read(reportRepositoryProvider);
      if (mounted &&
          repo is OnlineReportRepository &&
          repo.lastWarnings.isNotEmpty) {
        await _showServerWarningsDialog(repo.lastWarnings);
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
              const Icon(
                AppIcons.success,
                color: Colors.white,
                size: AppIconSize.status,
              ),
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

  Future<void> _showServerWarningsDialog(
    List<Map<String, dynamic>> warnings,
  ) async {
    final messages = warnings
        .map((w) {
          final msg = w['message']?.toString();
          if (msg != null && msg.isNotEmpty) return msg;
          final code = w['code']?.toString() ?? 'warning';
          if (code == 'exceeds_previous_step') {
            return 'Jumlah kumulatif pada tahap ini melebihi jumlah tahap sebelumnya. Mohon periksa kembali catatan Anda.';
          }
          return 'Peringatan data laporan ($code).';
        })
        .toList();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(AppIcons.warning, color: AppColors.statusWarning),
            SizedBox(width: 8),
            Expanded(child: Text('Peringatan Quantity')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Laporan tetap tersimpan, namun ditemukan selisih berikut:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            for (final msg in messages)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('• $msg', style: const TextStyle(fontSize: 13)),
              ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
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
              // 1. Clean Top Header Card + Status Pill
              Row(
                children: [
                  Expanded(
                    child: GtdCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      onTap: () => Navigator.of(context).pop(),
                      child: Row(
                        children: [
                          const GtdIconBadge(
                            icon: AppIcons.arrowBack,
                            color: Colors.white,
                            backgroundColor: AppColors.primary,
                            size: 36,
                            iconSize: AppIconSize.status,
                            borderRadius: 10,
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
                                  style: AppTypography.titleMedium.copyWith(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  '${widget.movementName} • ${widget.stepTitle}',
                                  style: AppTypography.bodySmall.copyWith(
                                    fontSize: 11,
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

                  const SizedBox(width: 10),

                  // Right Pill: Task Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.borderCard,
                      border: Border.all(color: AppColors.border, width: 1.0),
                      boxShadow: AppShadows.card,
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
                                      ? AppColors.statusWarning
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
                                ? AppColors.statusSuccessDark
                                : (_currentTask.status == 'draft'
                                      ? AppColors.statusWarning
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

              if (_loadErrorMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                GtdCard(
                  variant: GtdCardVariant.tonal,
                  color: AppColors.statusError.withValues(alpha: 0.08),
                  borderColor: AppColors.statusError.withValues(alpha: 0.3),
                  padding: const EdgeInsets.all(AppSpacing.sm2),
                  child: Row(
                    children: [
                      const Icon(
                        AppIcons.error,
                        color: AppColors.statusError,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _loadErrorMessage!,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.statusError,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _loadReportDraftFromDbOrServer,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ],

              // OCC Version Conflict Warning Banner
              if (_conflictMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                GtdCard(
                  variant: GtdCardVariant.tonal,
                  color: AppColors.statusWarningSoft,
                  borderColor: AppColors.statusWarning.withValues(alpha: 0.4),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        AppIcons.warning,
                        color: AppColors.statusWarning,
                        size: 22,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Konflik Sinkronisasi (OCC)',
                              style: AppTypography.titleSmall.copyWith(
                                fontSize: 13,
                                color: AppColors.statusWarning,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _conflictMessage!,
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: _loadReportDraftFromDbOrServer,
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.statusWarning,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Muat Ulang dari Server',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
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
                GtdCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const GtdIconBadge(
                        icon: AppIcons.lock,
                        color: AppColors.textSecondary,
                        backgroundColor: AppColors.surfaceSubtle,
                        size: 32,
                        iconSize: 16,
                        borderRadius: 9,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Hanya PIC yang bertanggung jawab yang dapat mengedit laporan ini',
                          style: AppTypography.bodySmall.copyWith(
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

              // Instruction banner
              GtdCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    const GtdIconBadge(
                      icon: AppIcons.info,
                      color: AppColors.primary,
                      backgroundColor: AppColors.primarySoft,
                      size: 32,
                      iconSize: 16,
                      borderRadius: 9,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _currentTask.description,
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 12,
                          color: AppColors.textBody,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Form Content Card
              GtdCard(
                padding: const EdgeInsets.all(AppSpacing.md2),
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
                    _buildFieldLabel('CATATAN TAMBAHAN (OPSIONAL)'),
                    const SizedBox(height: 4),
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
                        hintText:
                            'Tuliskan catatan kondisi lapangan jika ada...',
                        hintStyle: AppTypography.bodySmall.copyWith(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                        filled: true,
                        fillColor: AppColors.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.borderXs,
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppRadius.borderXs,
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadius.borderXs,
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
                        onPressed: _isSubmitting ? null : _saveDraft,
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
                        isLoading: _isSubmitting,
                        onPressed: _isSubmitting ? null : _submitReport,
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
  }

  Widget _buildSlotPhotoCard({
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
          color: hasPhoto
              ? AppColors.statusSuccess.withValues(alpha: 0.5)
              : AppColors.border,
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
              hasPhoto ? AppIcons.success : AppIcons.camera,
              color: hasPhoto ? AppColors.statusSuccess : AppColors.primary,
              size: AppIconSize.card,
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
                  hasPhoto
                      ? 'Foto tersimpan: ${photoPath.split('/').last}'
                      : subtitle,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    color: hasPhoto
                        ? AppColors.statusSuccess
                        : AppColors.textSecondary,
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
                icon: const Icon(
                  AppIcons.delete,
                  color: AppColors.statusError,
                  size: AppIconSize.action,
                ),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.addPhoto, size: 14, color: Colors.white),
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
    if (_currentTask.code == 'operational' ||
        _currentTask.code == 'event_toggle') {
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
      case 'persiapan_kapal':
        const units = [
          'Equipment (LCT/STS)',
          'PBM (angkut pekerja)',
          'Mother Vessel',
          'Tongkang',
        ];
        const eqSts = ['Forklift', 'Sling (tali baja)', 'Hook', 'Fender'];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('KESIAPAN UNIT STS'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: units.map((u) {
                final isChecked = _selectedEquipments.contains(u);
                return FilterChip(
                  label: Text(u),
                  selected: isChecked,
                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                  checkmarkColor: AppColors.primary,
                  backgroundColor: AppColors.background,
                  side: BorderSide(
                    color: isChecked ? AppColors.primary : AppColors.border,
                    width: 1.2,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: isChecked ? FontWeight.w700 : FontWeight.w500,
                    color: isChecked
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                  onSelected: widget.isReadOnly
                      ? null
                      : (selected) {
                          setState(() {
                            if (selected) {
                              _selectedEquipments.add(u);
                            } else {
                              _selectedEquipments.remove(u);
                            }
                          });
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('EQUIPMENT STS'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: eqSts.map((eq) {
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
                    fontSize: 12,
                    fontWeight: isChecked ? FontWeight.w700 : FontWeight.w500,
                    color: isChecked
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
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
            _buildFieldLabel('DOKUMENTASI FOTO EQUIPMENT LCT / STS'),
            _buildSlotPhotoCard(
              slotKey: 'foto_equipment_lct',
              title: 'Foto Equipment LCT',
              subtitle: 'Foto crane, winch, dan peralatan kerja LCT',
            ),
          ],
        );

      case 'persiapan_port':
        const eqPort = ['Crane', 'Sling', 'Hook'];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('PERSIAPAN CRANE & SLING PELABUHAN'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: eqPort.map((eq) {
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
                    fontSize: 12,
                    fontWeight: isChecked ? FontWeight.w700 : FontWeight.w500,
                    color: isChecked
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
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
            _buildFieldLabel('DOKUMENTASI FOTO PERSIAPAN ALAT PELABUHAN'),
            _buildSlotPhotoCard(
              slotKey: 'foto_crane_sling_prep',
              title: 'Foto Crane & Sling Prep',
              subtitle:
                  'Dokumentasi crane, sling & hook pelabuhan sebelum bongkar',
            ),
          ],
        );

      case 'preparation':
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
                    color: isChecked
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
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

      case 'ciqp':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('STATUS PEMERIKSAAN CIQP'),
            _buildDropdown(
              value: _selectedDropdown,
              items: const ['PENDING', 'IN_PROGRESS', 'CLEARED', 'REJECTED'],
              onChanged: (val) {
                if (val != null) setState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('NOMOR CIQP / CLEARANCE'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: CIQP-JKT-8821',
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('TANGGAL BERLAKU'),
            _buildTextField(
              controller: _textController2,
              hint: 'DD/MM/YYYY',
              suffixIcon: AppIcons.calendar,
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO DOKUMEN APPROVAL CIQP'),
            _buildSlotPhotoCard(
              slotKey: 'foto_ciqp_approval',
              title: 'Foto CIQP Approval',
              subtitle:
                  'Dokumentasi surat persetujuan Bea Cukai / Port Clearance',
            ),
          ],
        );

      case 'sandar_longside':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('NAMA TONGKANG'),
            _buildBargeDropdown(),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('KAPASITAS TONGKANG (TON)'),
            _buildTextField(
              controller: _textController2,
              hint: '5000',
              suffixText: 'Ton',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('KONFIRMASI SANDAR LONGSIDE TONGKANG KE MV'),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_sandar_longside'),
              fieldKey: 'sandar_longside',
              label: 'Konfirmasi Sandar Longside Tongkang ke MV',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggles['sandar_longside'] != null
                  ? jsonEncode(_eventToggles['sandar_longside'])
                  : null,
              onChanged: (mapVal) {
                setState(() => _eventToggles['sandar_longside'] = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO SANDAR LONGSIDE TONGKANG'),
            _buildSlotPhotoCard(
              slotKey: 'foto_sandar_longside',
              title: 'Foto Sandar Longside Tongkang',
              subtitle: 'Dokumentasi visual tongkang merapat ke Mother Vessel',
            ),
          ],
        );

      case 'bongkar_mv':
        final allocatedQty =
            double.tryParse(_textController1.text.replaceAll(',', '')) ??
            1250.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('JUMLAH KARGO DIPINDAH SESI INI'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 1,250.00',
              suffixText: 'Ton',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('STATUS PROSES BONGKAR'),
            _buildDropdown(
              value: _selectedDropdown == 'Finished'
                  ? 'Finished'
                  : (_selectedDropdown == 'Start' ? 'Start' : 'In Progress'),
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

      case 'jadwal_sandar':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('DERMAGA PELINDO'),
            _buildBerthDropdown(),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('RENCANA WAKTU SANDAR (PELINDO)'),
            _buildTextField(
              controller: _textController2,
              hint: 'YYYY-MM-DD HH:mm:ss',
              suffixIcon: AppIcons.calendar,
            ),
          ],
        );

      case 'berthing':
        if (_stepSeq == 1) {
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
              _buildFieldLabel('DOKUMENTASI FOTO PROSES SANDAR'),
              _buildSlotPhotoCard(
                slotKey: 'foto_proses_sandar_mv',
                title: 'Foto Proses Sandar',
                subtitle: 'Dokumentasi visual tongkang sandar ke Mother Vessel',
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('WAKTU SANDAR AKTUAL'),
            _buildTextField(
              controller: _textController2,
              hint: 'YYYY-MM-DD HH:mm:ss',
              suffixIcon: AppIcons.pending,
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('KONFIRMASI PROSES SANDAR DI PELABUHAN PELINDO'),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_berthing_pelindo'),
              fieldKey: 'berthing_pelindo',
              label: 'Konfirmasi Tongkang Tiba & Sandar di Pelindo',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggles['berthing_pelindo'] != null
                  ? jsonEncode(_eventToggles['berthing_pelindo'])
                  : null,
              onChanged: (mapVal) {
                setState(() => _eventToggles['berthing_pelindo'] = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO BERTHING PELINDO'),
            _buildSlotPhotoCard(
              slotKey: 'foto_berthing_pelindo',
              title: 'Foto Berthing Pelindo',
              subtitle: 'Dokumentasi visual tongkang sandar di dermaga Pelindo',
            ),
          ],
        );

      case 'discharge_port':
        final allocatedQty =
            double.tryParse(_textController1.text.replaceAll(',', '')) ??
            1250.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('STATUS BONGKAR PELABUHAN'),
            _buildDropdown(
              value: _selectedDropdown == 'Finished'
                  ? 'Finished'
                  : (_selectedDropdown == 'Start' ? 'Start' : 'In Progress'),
              items: const ['Start', 'In Progress', 'Finished'],
              onChanged: (val) {
                if (val != null) setState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('JUMLAH KARGO DIDISCHARGE SESI INI'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 1,250.00',
              suffixText: 'Ton',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('PROGRESS BONGKAR PELABUHAN (DISCHARGE LOGS)'),
            const SizedBox(height: 4),
            DischargeProgressLoggerWidget(
              sessionId: widget.sessionId ?? 'session-demo',
              checkpointId: widget.checkpointId ?? 'checkpoint-demo',
              movementId: widget.movementId,
              allocatedQuantity: allocatedQty,
              unit: 'Ton',
              enabled: !widget.isReadOnly,
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO DISCHARGE DI PELABUHAN'),
            _buildSlotPhotoCard(
              slotKey: 'foto_discharge_port',
              title: 'Foto Discharge Port',
              subtitle:
                  'Dokumentasi visual proses bongkar dari tongkang di dermaga',
            ),
          ],
        );

      case 'storage':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('LOKASI STORAGE / PENUMPUKAN'),
            _buildStorageDropdown(),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO KARGO DI AREA STORAGE'),
            _buildSlotPhotoCard(
              slotKey: 'foto_cargo_temporary_storage',
              title: 'Foto Cargo Temporary Storage',
              subtitle: 'Dokumentasi visual kargo di area penumpukan sementara',
            ),
          ],
        );

      case 'detail_kendaraan':
      case 'vehicle':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('NOMOR POLISI TRUK'),
            _buildTruckSelectionField(),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('NAMA PENGEMUDI / SUPIR'),
            _buildDriverSelectionField(),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('DOKUMENTASI KENDARAAN & SURAT (4 FOTO)'),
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
        final hasMuatItems = _watchHasPackingListItems();
        final activeMuatItem = hasMuatItems
            ? _resolveSelectedPackingItem()
            : null;
        final isBulkMuat = activeMuatItem?.isBulk ?? false;
        final muatUnit = activeMuatItem?.unit ?? 'Unit';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasMuatItems) ...[
              _buildFieldLabel('ITEM CARGO DARI PACKING LIST'),
              _buildPackingListDropdown(),
              const SizedBox(height: AppSpacing.md),
            ],
            _buildFieldLabel(
              isBulkMuat
                  ? 'BERAT BERSIH ($muatUnit)'
                  : (hasMuatItems
                        ? 'QUANTITY MOVED ($muatUnit — BILANGAN BULAT)'
                        : 'QUANTITY MOVED (OPSIONAL)'),
            ),
            _buildTextField(
              controller: _textController1,
              hint: isBulkMuat ? 'Contoh: 25.50' : 'Contoh: 1',
              suffixText: muatUnit,
              keyboardType: isBulkMuat
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : TextInputType.number,
            ),
            if (isBulkMuat) ...[
              const SizedBox(height: AppSpacing.lg),
              _buildFieldLabel('FOTO TIKET TIMBANG', isRequired: true),
              _buildSlotPhotoCard(
                slotKey: 'foto_tiket_timbang',
                title: 'Foto Tiket Timbang',
                subtitle: 'Wajib untuk muatan curah (BULK) pada tahap muat truk',
              ),
            ],
          ],
        );

      case 'lashing':
        final isTongkang = _stepSeq == 1;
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
            _buildFieldLabel(
              isTongkang
                  ? 'JENIS PENGAMAN / WIRE SLING TONGKANG'
                  : 'JENIS PENGAMAN / BELT SLING TRUK',
            ),
            _buildTextField(
              controller: _textController1,
              hint: isTongkang
                  ? 'Contoh: Rantai baja 16mm & wire rope 24mm'
                  : 'Contoh: Rantai pengikat baja & belt sling 5 ton',
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel(
              isTongkang ? 'FOTO LASHING TONGKANG' : 'FOTO LASHING TRUK',
            ),
            _buildSlotPhotoCard(
              slotKey: isTongkang
                  ? 'foto_lashing_tongkang'
                  : 'foto_lashing_truk',
              title: isTongkang ? 'Foto Lashing Tongkang' : 'Foto Lashing Truk',
              subtitle: isTongkang
                  ? 'Foto penguncian muatan & wire lashing tongkang'
                  : 'Foto pengikatan muatan kargo di atas bak truk',
            ),
          ],
        );

      case 'truk_berangkat':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel(
              'KONFIRMASI KEBERANGKATAN TRUK (GPS & WAKTU OTOMATIS)',
            ),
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
              subtitle:
                  'Dokumentasi visual saat armada truk keluar pintu pelabuhan',
            ),
          ],
        );

      case 'surat_jalan':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('NOMOR SURAT JALAN / DELIVERY ORDER'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: DO-PLB-2026-092',
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO SURAT JALAN'),
            _buildSlotPhotoCard(
              slotKey: 'foto_surat_jalan',
              title: 'Foto Surat Jalan',
              subtitle: 'Foto fisik surat jalan resmi keberangkatan truk',
            ),
          ],
        );

      case 'cast_off':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('KONFIRMASI BARGE CAST OFF (LEPAS SANDAR)'),
            EventToggleFieldWidget(
              key: const ValueKey('toggle_barge_cast_off'),
              fieldKey: 'barge_cast_off',
              label: 'Konfirmasi Tongkang Lepas Sandar dari MV',
              enabled: !widget.isReadOnly,
              initialValue: _eventToggleValue != null
                  ? jsonEncode(_eventToggleValue)
                  : null,
              onChanged: (mapVal) {
                setState(() => _eventToggleValue = mapVal);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel('FOTO BARGE CAST OFF'),
            _buildSlotPhotoCard(
              slotKey: 'foto_barge_cast_off',
              title: 'Foto Barge Cast Off',
              subtitle:
                  'Dokumentasi tongkang lepas tali sandar dari Mother Vessel',
            ),
          ],
        );

      case 'penerimaan_site':
      case 'site_delivery':
        final hasSiteItems = _watchHasPackingListItems();
        final activeSiteItem = hasSiteItems
            ? _resolveSelectedPackingItem()
            : null;
        final isBulkSite = activeSiteItem?.isBulk ?? false;
        final siteUnit = activeSiteItem?.unit ?? 'Unit';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('NAMA PENERIMA DI SITE (POD)', isRequired: true),
            _buildTextField(
              controller: _recipientController,
              hint: 'Nama lengkap PIC penerima site...',
              suffixIcon: AppIcons.badge,
            ),
            if (hasSiteItems) ...[
              const SizedBox(height: AppSpacing.md),
              _buildFieldLabel('ITEM CARGO DARI PACKING LIST'),
              _buildPackingListDropdown(),
            ],
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel(
              hasSiteItems
                  ? 'JUMLAH DITERIMA ($siteUnit)'
                  : 'JUMLAH DITERIMA (OPSIONAL)',
              isRequired: hasSiteItems,
            ),
            _buildTextField(
              controller: _textController1,
              hint: isBulkSite ? 'Contoh: 24.80' : 'Contoh: 1',
              suffixText: siteUnit,
              keyboardType: isBulkSite
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('KONDISI BARANG SAAT DITERIMA'),
            _buildDropdown(
              value: _selectedDropdown,
              items: const [
                'LENGKAP_DAN_BAIK',
                'RUSAK',
                'KURANG',
                'KEMASAN_SOBEK',
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedDropdown = val);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildFieldLabel(
              'FOTO SURAT JALAN TTD & CAP BASAH (POD)',
              isRequired: true,
            ),
            _buildSlotPhotoCard(
              slotKey: 'foto_surat_jalan_ttd_cap',
              title: 'Foto Surat Jalan TTD & Cap',
              subtitle:
                  'Foto bukti serah terima kargo bertanda tangan & berstempel cap penerima site',
            ),
            _buildTriggerFinanceBanner(),
          ],
        );

      case 'discharge':
        final allocatedQty =
            double.tryParse(_textController1.text.replaceAll(',', '')) ??
            1250.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('JUMLAH KARGO DIPINDAH'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 1,250.00',
              suffixText: 'Ton',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('STATUS PROSES BONGKAR'),
            _buildDropdown(
              value: _selectedDropdown == 'Finished'
                  ? 'Finished'
                  : (_selectedDropdown == 'Start' ? 'Start' : 'In Progress'),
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
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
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
              value: _selectedDropdown.isEmpty
                  ? 'TIDAK_DIPERLUKAN'
                  : _selectedDropdown,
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

      case 'pbm_movement':
      case 'perjalanan_pbm':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel(
              'KONFIRMASI PERGERAKAN PBM (GPS & WAKTU OTOMATIS)',
            ),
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

      case 'quantity':
        final isWaterborne = _stepSeq <= 2;
        final allocatedQty =
            double.tryParse(_textController1.text.replaceAll(',', '')) ??
            1250.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel('QUANTITY / TONNAGE AKTUAL'),
            _buildTextField(
              controller: _textController1,
              hint: 'Contoh: 1,250.00',
              suffixText: 'Ton',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildFieldLabel('WAKTU PENGUKURAN / SOUNDING'),
            _buildTextField(
              controller: _textController2,
              hint: '12 Sep 2026 14:30 WIB',
              suffixIcon: AppIcons.pending,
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
              _buildFieldLabel('NAMA PENERIMA DI SITE (POD)', isRequired: true),
              _buildTextField(
                controller: _recipientController,
                hint: 'Nama PIC penerima site...',
              ),
              const SizedBox(height: AppSpacing.md),
              _buildFieldLabel('KONDISI BARANG SAAT DITERIMA'),
              _buildDropdown(
                value: _selectedDropdown,
                items: const [
                  'LENGKAP_DAN_BAIK',
                  'RUSAK',
                  'KURANG',
                  'KEMASAN_SOBEK',
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedDropdown = val);
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildFieldLabel(
                'FOTO SURAT JALAN TTD & CAP (POD)',
                isRequired: true,
              ),
              _buildSlotPhotoCard(
                slotKey: 'foto_surat_jalan_ttd_cap',
                title: 'Foto Surat Jalan TTD & Cap',
                subtitle:
                    'Foto fisik bukti serah terima / POD bertanda tangan dan cap',
              ),
              _buildTriggerFinanceBanner(),
            ],
          ],
        );

      case 'dokumentasi':
      default:
        return const SizedBox.shrink();
    }
  }

  bool _watchHasPackingListItems() {
    final items = ref
        .watch(packingListItemsProvider(widget.sessionId ?? 'session-demo'))
        .valueOrNull;
    return items != null && items.isNotEmpty;
  }

  PackingListItem? _resolveSelectedPackingItem() {
    final items = ref
        .read(packingListItemsProvider(widget.sessionId ?? 'session-demo'))
        .valueOrNull;
    if (items == null || items.isEmpty) return null;
    if (_selectedPackingListItem != null) {
      for (final item in items) {
        if (item.label == _selectedPackingListItem ||
            item.rawName == _selectedPackingListItem ||
            item.id == _selectedPackingListItem) {
          return item;
        }
      }
    }
    return items.first;
  }

  Widget _buildPackingListDropdown() {
    final packingAsync = ref.watch(
      packingListItemsProvider(widget.sessionId ?? 'session-demo'),
    );

    return packingAsync.when(
      data: (items) {
        if (items.isEmpty) {
          return const SizedBox.shrink();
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
              AppIcons.error,
              size: AppIconSize.form,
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
                            AppIcons.gallery,
                            size: 24,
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
                              AppIcons.close,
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
                        AppIcons.addPhoto,
                        size: AppIconSize.card,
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

  Widget _buildFieldLabel(String label, {bool isRequired = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label, style: AppTypography.overline)),
          if (isRequired)
            const Text(
              ' *',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.statusError,
              ),
            ),
        ],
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
      style: AppTypography.bodyMedium.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontSize: 13,
          color: AppColors.textSecondary,
        ),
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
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

  Widget _buildBargeDropdown() {
    final bargesAsync = ref.watch(masterBargesProvider);
    return bargesAsync.when(
      data: (barges) {
        final bargeNames = barges.map((b) => b.name).toList();
        if (bargeNames.isEmpty) {
          bargeNames.addAll([
            'TB. Nusantara 01',
            'TB. Samudera Raya 05',
            'TB. Citra Bahari 08',
          ]);
        }
        final currentVal = bargeNames.contains(_selectedDropdown)
            ? _selectedDropdown
            : bargeNames.first;
        if (_selectedDropdown != currentVal) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _selectedDropdown = currentVal;
                final match = barges
                    .where((b) => b.name == currentVal)
                    .firstOrNull;
                if (match?.capacityTon != null &&
                    _textController2.text.isEmpty) {
                  _textController2.text = match!.capacityTon!.toStringAsFixed(
                    0,
                  );
                }
              });
            }
          });
        }
        return _buildDropdown(
          value: currentVal,
          items: bargeNames,
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _selectedDropdown = val;
                final match = barges.where((b) => b.name == val).firstOrNull;
                if (match?.capacityTon != null) {
                  _textController2.text = match!.capacityTon!.toStringAsFixed(
                    0,
                  );
                }
              });
            }
          },
        );
      },
      loading: () => _buildLoadingField('Memuat daftar tongkang...'),
      error: (_, __) => _buildDropdown(
        value: _selectedDropdown.isNotEmpty
            ? _selectedDropdown
            : 'TB. Nusantara 01',
        items: const [
          'TB. Nusantara 01',
          'TB. Samudera Raya 05',
          'TB. Citra Bahari 08',
        ],
        onChanged: (val) {
          if (val != null) setState(() => _selectedDropdown = val);
        },
      ),
    );
  }

  Widget _buildBerthDropdown() {
    final berthsAsync = ref.watch(masterBerthsProvider);
    return berthsAsync.when(
      data: (berths) {
        final berthNames = berths.map((b) => b.name).toList();
        if (berthNames.isEmpty) {
          berthNames.addAll([
            'Dermaga 01 Semayang',
            'Dermaga 02 Kariangau',
            'Dermaga Multi Purpose',
          ]);
        }
        final currentVal = berthNames.contains(_selectedDropdown)
            ? _selectedDropdown
            : berthNames.first;
        if (_selectedDropdown != currentVal) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selectedDropdown = currentVal);
          });
        }
        return _buildDropdown(
          value: currentVal,
          items: berthNames,
          onChanged: (val) {
            if (val != null) setState(() => _selectedDropdown = val);
          },
        );
      },
      loading: () => _buildLoadingField('Memuat daftar dermaga Pelindo...'),
      error: (_, __) => _buildDropdown(
        value: _selectedDropdown.isNotEmpty
            ? _selectedDropdown
            : 'Dermaga 01 Semayang',
        items: const [
          'Dermaga 01 Semayang',
          'Dermaga 02 Kariangau',
          'Dermaga Multi Purpose',
        ],
        onChanged: (val) {
          if (val != null) setState(() => _selectedDropdown = val);
        },
      ),
    );
  }

  Widget _buildStorageDropdown() {
    final storageAsync = ref.watch(masterStorageLocationsProvider);
    return storageAsync.when(
      data: (locations) {
        final locNames = locations.map((l) => l.name).toList();
        if (locNames.isEmpty) {
          locNames.addAll([
            'Lapangan Penumpukan A1',
            'Lapangan Penumpukan B2',
            'Gudang CFS Pelabuhan',
          ]);
        }
        final currentVal = locNames.contains(_selectedDropdown)
            ? _selectedDropdown
            : locNames.first;
        if (_selectedDropdown != currentVal) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selectedDropdown = currentVal);
          });
        }
        return _buildDropdown(
          value: currentVal,
          items: locNames,
          onChanged: (val) {
            if (val != null) setState(() => _selectedDropdown = val);
          },
        );
      },
      loading: () => _buildLoadingField('Memuat lokasi storage...'),
      error: (_, __) => _buildDropdown(
        value: _selectedDropdown.isNotEmpty
            ? _selectedDropdown
            : 'Lapangan Penumpukan A1',
        items: const [
          'Lapangan Penumpukan A1',
          'Lapangan Penumpukan B2',
          'Gudang CFS Pelabuhan',
        ],
        onChanged: (val) {
          if (val != null) setState(() => _selectedDropdown = val);
        },
      ),
    );
  }

  Widget _buildTruckSelectionField() {
    final trucksAsync = ref.watch(masterTrucksProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        trucksAsync.when(
          data: (trucks) {
            final options = trucks
                .map(
                  (t) =>
                      '${t.licensePlate}${t.brandModel != null ? ' - ${t.brandModel}' : ''}',
                )
                .toList();
            if (options.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: AppRadius.borderSm,
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  labelText: 'Pilih dari Master Truk',
                  labelStyle: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                items: options.map((opt) {
                  return DropdownMenuItem<String>(
                    value: opt,
                    child: Text(opt, style: const TextStyle(fontSize: 12.5)),
                  );
                }).toList(),
                onChanged: widget.isReadOnly
                    ? null
                    : (val) {
                        if (val != null) {
                          final plate = val.split(' - ').first.trim();
                          setState(() {
                            _textController1.text = plate;
                          });
                        }
                      },
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),
        _buildTextField(
          controller: _textController1,
          hint: 'Nomor Polisi (contoh: B 9123 UXT)',
        ),
      ],
    );
  }

  Widget _buildDriverSelectionField() {
    final driversAsync = ref.watch(masterDriversProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        driversAsync.when(
          data: (drivers) {
            final options = drivers.map((d) => d.name).toList();
            if (options.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: AppRadius.borderSm,
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  labelText: 'Pilih dari Master Supir',
                  labelStyle: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                items: options.map((opt) {
                  return DropdownMenuItem<String>(
                    value: opt,
                    child: Text(opt, style: const TextStyle(fontSize: 12.5)),
                  );
                }).toList(),
                onChanged: widget.isReadOnly
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() {
                            _textController2.text = val;
                          });
                        }
                      },
              ),
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),
        _buildTextField(
          controller: _textController2,
          hint: 'Nama supir truk...',
        ),
      ],
    );
  }

  Widget _buildTriggerFinanceBanner() {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: AppRadius.borderSm,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  AppIcons.bolt,
                  size: AppIconSize.status,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'OTOMASI: TRIGGER FINANCE',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.statusSuccess.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Otomatis Sistem',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.statusSuccess,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Trigger Finance otomatis diaktifkan di backend saat pelaporan Step 4 (Penerimaan Site & POD) selesai disubmit. Form ini tidak memerlukan input finance manual.',
            style: AppTypography.labelSmall.copyWith(
              fontSize: 11,
              color: AppColors.textPrimary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingField(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.borderSm,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Text(
            text,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
