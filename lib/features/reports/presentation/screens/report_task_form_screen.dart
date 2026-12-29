import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/error_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/photo_picker_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/id_generator.dart';
import '../../../../shared/widgets/gtd_top_toast.dart';
import '../../data/repositories/online_report_repository.dart';
import '../../domain/entities/packing_list_item.dart';
import '../../domain/entities/template_snapshot.dart';
import '../models/mock_report_task.dart';
import '../providers/report_providers.dart';
import '../widgets/discharge_progress_logger_widget.dart';
import '../widgets/discharge_session_manager_widget.dart';
import '../widgets/event_toggle_field_widget.dart';
import '../widgets/pbm_trip_manager_widget.dart';
import '../widgets/report_form_models.dart';
import '../widgets/report_form_primitives.dart';
import '../widgets/packing_list_multi_select_sheet.dart';
import '../widgets/report_photo_widgets.dart';
import '../widgets/searchable_packing_list_picker.dart';
import '../../../assignments/presentation/providers/assignment_providers.dart';
import '../../../assignments/presentation/providers/packing_list_progress_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../master_data/presentation/providers/master_data_providers.dart';

part 'report_task_form_task_fields_part.dart';
part 'report_task_form_ciqp_part.dart';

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
    this.templateSnapshot,
  });

  final MockReportTask task;
  final String movementName;
  final String movementId;
  final String? sessionId;
  final String? checkpointId;
  final String stepTitle;
  final int? sequence;
  final bool isReadOnly;
  final TemplateSnapshot? templateSnapshot;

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
  String? _selectedDriverId;
  bool _showDischargeLogs = false;
  final List<MultiCargoRow> _multiCargoRows = [];
  List<String> _selectedEquipments = [];
  Map<String, dynamic>? _eventToggleValue;
  final Map<String, Map<String, dynamic>> _eventToggles = {};
  final Map<String, List<String>> _slotPhotos = {};

  void _addSlotPhoto(String slotKey, String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return;
    final list = _slotPhotos.putIfAbsent(slotKey, () => <String>[]);
    if (!list.contains(trimmed)) {
      list.add(trimmed);
    }
  }

  void _setSlotPhotosFromDynamic(String slotKey, dynamic rawVal) {
    if (rawVal == null) return;
    if (rawVal is List) {
      for (final item in rawVal) {
        _addSlotPhoto(slotKey, item.toString());
      }
      return;
    }
    final str = rawVal.toString().trim();
    if (str.isEmpty) return;
    if (str.startsWith('[')) {
      try {
        final decoded = jsonDecode(str);
        if (decoded is List) {
          for (final item in decoded) {
            _addSlotPhoto(slotKey, item.toString());
          }
          return;
        }
      } catch (_) {}
    }
    _addSlotPhoto(slotKey, str);
  }

  late List<String> _photos;
  final PhotoPickerService _photoPicker = PhotoPickerService();

  static const Map<String, String> _ciqpAgencyLabels = {
    'BEA_CUKAI': 'Bea Cukai',
    'IMIGRASI': 'Imigrasi',
    'KARANTINA': 'Karantina',
    'SYAHBANDAR': 'Syahbandar',
  };

  final Map<String, CiqpAgencyState> _ciqpAgencies = {};
  final List<Map<String, dynamic>> _ciqpAvailablePhotos = [];

  void _ensureDefaultCiqpAgencies() {
    if (_ciqpAgencies.isNotEmpty) return;
    for (final entry in _ciqpAgencyLabels.entries) {
      _ciqpAgencies[entry.key] = CiqpAgencyState(
        agencyCode: entry.key,
        label: entry.value,
      );
    }
  }

  String _deriveCiqpOverallStatus() {
    final required = _ciqpAgencies.values.where((a) => a.isRequired).toList();
    if (required.isEmpty) return 'PENDING';
    if (required.any((a) => a.status == 'REJECTED')) return 'REJECTED';
    if (required.every((a) => a.status == 'CLEARED')) return 'CLEARED';
    if (required.any(
      (a) => a.status == 'IN_PROGRESS' || a.status == 'CLEARED',
    )) {
      return 'IN_PROGRESS';
    }
    return 'PENDING';
  }

  String? _conflictMessage;
  bool _isLoadingReport = false;
  bool _isSubmitting = false;
  String? _loadErrorMessage;
  DateTime? _deliveryNoteDate;

  String _formatDateDdMmYyyy(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString().padLeft(4, '0');
    return '$d/$m/$y';
  }

  String _formatDateIso(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString().padLeft(4, '0');
    return '$y-$m-$d';
  }

  Future<void> _pickDeliveryNoteDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deliveryNoteDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Pilih Tanggal Surat Jalan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null && mounted) {
      setState(() => _deliveryNoteDate = picked);
    }
  }

  bool get _isGeneralContext =>
      widget.movementId.isEmpty ||
      widget.movementId == 'general' ||
      widget.movementId == widget.checkpointId;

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
      _recoverLostPhoto();
    });
  }

  Future<void> _recoverLostPhoto() async {
    final lost = await _photoPicker.recoverLostPhoto();
    if (lost != null && mounted) {
      setState(() {
        if (!_photos.contains(lost.path)) {
          _photos.add(lost.path);
        }
      });
    }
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

  String? _initialFormSignature;

  String _computeFormSignature() {
    return jsonEncode({
      't1': _textController1.text,
      't2': _textController2.text,
      'rec': _recipientController.text,
      'notes': _notesController.text,
      'drop': _selectedDropdown,
      'pack': _selectedPackingListItem,
      'drv': _selectedDriverId,
      'eq': _selectedEquipments,
      'toggles': _eventToggles,
      'toggleVal': _eventToggleValue,
      'photos': _photos,
      'slotPhotos': _slotPhotos,
      if (_currentTask.code == 'ciqp')
        'ciqp': _ciqpAgencies.values
            .map(
              (a) => {
                'c': a.agencyCode,
                'r': a.isRequired,
                's': a.status,
                'd': a.docController.text,
                'v': a.validController.text,
                'n': a.notesController.text,
                'p': a.linkedPhotoIds,
                'lp': a.linkedLocalPhotos.map((x) => x.clientEventId).toList(),
              },
            )
            .toList(),
    });
  }

  bool get _hasUnsavedChanges {
    if (_initialFormSignature == null) return false;
    return _computeFormSignature() != _initialFormSignature;
  }

  bool get _isCastOffComplete {
    final isChecked = _eventToggleValue?['checked'] == true;
    final hasPhoto =
        (_slotPhotos['foto_barge_cast_off']?.isNotEmpty ?? false) ||
        _photos.isNotEmpty;
    return isChecked && hasPhoto;
  }

  bool get _isLashingComplete {
    final slotKey = _stepSeq == 1
        ? 'foto_lashing_tongkang'
        : 'foto_lashing_truk';
    final hasPhoto =
        (_slotPhotos[slotKey]?.isNotEmpty ?? false) || _photos.isNotEmpty;
    return _selectedDropdown == 'Sudah dilakukan & aman' && hasPhoto;
  }

  bool get _isPersiapanKapalComplete {
    const units = ['Mother Vessel Siap', 'Tongkang Siap', 'Tim PBM Siap'];
    final hasUnit = units.any((u) => _selectedEquipments.contains(u));
    final hasEquipment = _selectedEquipments.any((e) => !units.contains(e));
    final hasPhoto =
        (_slotPhotos['foto_equipment_lct']?.isNotEmpty ?? false) ||
        _photos.isNotEmpty;
    return hasUnit && hasEquipment && hasPhoto;
  }

  bool get _isPersiapanPortComplete {
    if (_selectedEquipments.isEmpty) return false;
    for (final eq in _selectedEquipments) {
      final slug = eq
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      final slotKey = 'foto_equipment_$slug';
      final hasLocal = (_slotPhotos[slotKey]?.isNotEmpty ?? false);
      if (!hasLocal) return false;
    }
    return true;
  }

  String? _validateSingleCargoRow(MultiCargoRow row) {
    final raw = row.qtyController.text.trim();
    if (raw.isEmpty) return 'Jumlah wajib diisi.';
    final parsed = double.tryParse(raw.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      return 'Jumlah harus lebih dari 0.';
    }
    final items =
        ref
            .read(packingListItemsProvider(widget.sessionId ?? 'session-demo'))
            .valueOrNull ??
        const <PackingListItem>[];
    PackingListItem? matchedItem;
    if (items.isNotEmpty) {
      for (final it in items) {
        if (it.id == row.itemKey ||
            it.label == row.itemKey ||
            it.rawName == row.itemKey) {
          matchedItem = it;
          break;
        }
      }
      matchedItem ??= items.first;
    }
    if (matchedItem != null && !matchedItem.isBulk) {
      if (parsed % 1 != 0) {
        return 'Item tipe COUNT harus berupa bilangan bulat.';
      }
      final progress = ref
          .read(
            checkpointPackingListProgressProvider((
              sessionId: widget.sessionId ?? '',
              checkpointId: widget.checkpointId ?? '',
            )),
          )
          .valueOrNull;
      final progItem = progress?.items
          .where(
            (i) => i.id == matchedItem!.id || i.itemName == matchedItem.rawName,
          )
          .firstOrNull;
      final prevSavedTotalForItem = _multiCargoRows
          .where(
            (r) =>
                r.itemKey == matchedItem!.id ||
                r.itemKey == matchedItem.label ||
                r.itemKey == matchedItem.rawName,
          )
          .fold<double>(0.0, (acc, r) => acc + r.prevSavedQty);
      final otherRowsEnteredQty = _multiCargoRows
          .where(
            (r) =>
                !identical(r, row) &&
                (r.itemKey == matchedItem!.id ||
                    r.itemKey == matchedItem.label ||
                    r.itemKey == matchedItem.rawName),
          )
          .fold<double>(
            0.0,
            (acc, r) =>
                acc +
                (double.tryParse(
                      r.qtyController.text.trim().replaceAll(',', '.'),
                    ) ??
                    0.0),
          );
      final effectiveRemaining = progItem != null
          ? (progItem.remainingQuantity +
                    prevSavedTotalForItem -
                    otherRowsEnteredQty)
                .clamp(0.0, double.infinity)
          : null;
      if (effectiveRemaining != null && parsed > effectiveRemaining + 0.0001) {
        final remStr = effectiveRemaining % 1 == 0
            ? effectiveRemaining.toInt().toString()
            : effectiveRemaining.toStringAsFixed(2);
        return 'Melebihi sisa packing list (sisa: $remStr ${matchedItem.unit}).';
      }
    }
    return null;
  }

  String? _muatBarangValidationError() {
    if (_multiCargoRows.isNotEmpty && _watchHasPackingListItems()) {
      for (final row in _multiCargoRows) {
        final err = _validateSingleCargoRow(row);
        if (err != null) return err;
      }
      return null;
    }
    final raw = _textController1.text.trim();
    if (raw.isEmpty) return 'Jumlah muatan wajib diisi.';
    final parsed = double.tryParse(raw.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      return 'Jumlah muatan harus lebih dari 0.';
    }
    return null;
  }

  bool get _hasAnyBulkSelected {
    final items =
        ref
            .read(packingListItemsProvider(widget.sessionId ?? 'session-demo'))
            .valueOrNull ??
        const <PackingListItem>[];
    if (_multiCargoRows.isNotEmpty && items.isNotEmpty) {
      for (final row in _multiCargoRows) {
        final m = items
            .where(
              (it) =>
                  it.id == row.itemKey ||
                  it.label == row.itemKey ||
                  it.rawName == row.itemKey,
            )
            .firstOrNull;
        if (m != null && m.isBulk) return true;
      }
      return false;
    }
    return _resolveSelectedPackingItem()?.isBulk ?? false;
  }

  bool get _isMuatBarangComplete {
    if (_muatBarangValidationError() != null) return false;
    final hasMuatPhoto = (_slotPhotos['foto_muat_barang']?.isNotEmpty ?? false);
    if (!hasMuatPhoto) return false;
    if (_hasAnyBulkSelected) {
      final hasTicketPhoto =
          (_slotPhotos['foto_tiket_timbang']?.isNotEmpty ?? false);
      if (!hasTicketPhoto) return false;
    }
    return true;
  }

  String? _penerimaanValidationError() {
    if (_multiCargoRows.isNotEmpty && _watchHasPackingListItems()) {
      for (final row in _multiCargoRows) {
        final err = _validateSingleCargoRow(row);
        if (err != null) return err;
      }
      return null;
    }
    final raw = _textController1.text.trim();
    final activeItem = _resolveSelectedPackingItem();
    if (raw.isEmpty) {
      return activeItem != null ? 'Jumlah diterima wajib diisi.' : null;
    }
    final parsed = double.tryParse(raw.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      return 'Jumlah diterima harus lebih dari 0.';
    }
    return null;
  }

  bool get _isPenerimaanSiteComplete {
    if (_recipientController.text.trim().isEmpty) return false;
    if (_penerimaanValidationError() != null) return false;
    final hasPodPhoto =
        (_slotPhotos['foto_surat_jalan_ttd_cap']?.isNotEmpty ?? false) ||
        (_slotPhotos['foto_surat_jalan_pod']?.isNotEmpty ?? false);
    if (!hasPodPhoto) return false;
    return true;
  }

  void _initMultiCargoRows(MockReportTask task, String qtyFieldKey) {
    for (final r in _multiCargoRows) {
      r.dispose();
    }
    _multiCargoRows.clear();

    dynamic rawMulti = task.formValues['packing_list_items'];
    if (rawMulti is String && rawMulti.trim().startsWith('[')) {
      try {
        rawMulti = jsonDecode(rawMulti);
      } catch (_) {}
    }

    if (rawMulti is List && rawMulti.isNotEmpty) {
      for (final entry in rawMulti.whereType<Map>()) {
        final key =
            (entry['packing_list_item_id'] ??
                    entry['item_name'] ??
                    entry['packing_list_item'])
                ?.toString();
        final qtyStr = entry['quantity']?.toString() ?? '';
        final prevQty = double.tryParse(qtyStr.replaceAll(',', '.')) ?? 0.0;
        _multiCargoRows.add(
          MultiCargoRow(
            itemKey: key,
            initialQty: qtyStr,
            prevSavedQty: prevQty,
          ),
        );
      }
    }

    if (_multiCargoRows.isEmpty) {
      final key =
          (task.formValues['packing_list_item_id'] ??
                  task.formValues['packing_list_item'])
              ?.toString();
      final qtyStr = task.formValues[qtyFieldKey]?.toString() ?? '';
      final prevQty = double.tryParse(qtyStr.replaceAll(',', '.')) ?? 0.0;
      _multiCargoRows.add(
        MultiCargoRow(itemKey: key, initialQty: qtyStr, prevSavedQty: prevQty),
      );
    }
  }

  void _populateControllersFromTask(MockReportTask task) {
    if (task.code == 'ciqp') {
      _textController1.text = task.formValues['nomor_ciqp']?.toString() ?? '';
      _textController2.text =
          task.formValues['tanggal_berlaku']?.toString() ?? '';
      final rawStatus = task.formValues['status_ciqp']?.toString().trim() ?? '';
      _selectedDropdown = rawStatus.isNotEmpty ? rawStatus : 'PENDING';
      final rawInstansi = task.formValues['instansi_ciqp'];
      if (rawInstansi is List) {
        _selectedEquipments = rawInstansi.map((e) => e.toString()).toList();
      } else if (rawInstansi is String && rawInstansi.trim().isNotEmpty) {
        _selectedEquipments = rawInstansi
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      } else {
        _selectedEquipments = [];
      }
      if (task.formValues.containsKey('foto_ciqp_approval')) {
        _setSlotPhotosFromDynamic(
          'foto_ciqp_approval',
          task.formValues['foto_ciqp_approval'],
        );
      }

      _ciqpAvailablePhotos.clear();
      final rawAvail = task.formValues['ciqp_available_photos'];
      if (rawAvail is List) {
        for (final item in rawAvail.whereType<Map>()) {
          final map = Map<String, dynamic>.from(item);
          final id = map['id']?.toString() ?? '';
          if (id.isNotEmpty &&
              !_ciqpAvailablePhotos.any((p) => p['id']?.toString() == id)) {
            _ciqpAvailablePhotos.add(map);
          }
        }
      }

      _ciqpAgencies.clear();
      _ensureDefaultCiqpAgencies();
      final ciqpRecord = task.formValues['ciqp_record'];
      if (ciqpRecord is Map && ciqpRecord['agencies'] is List) {
        for (final rawAgency
            in (ciqpRecord['agencies'] as List).whereType<Map>()) {
          final code = rawAgency['agency_code']?.toString() ?? '';
          final state = _ciqpAgencies[code];
          if (state == null) continue;
          state.isRequired = rawAgency['is_required'] as bool? ?? true;
          final st =
              rawAgency['status']?.toString().toUpperCase().trim() ?? 'PENDING';
          state.status =
              const [
                'PENDING',
                'IN_PROGRESS',
                'CLEARED',
                'REJECTED',
              ].contains(st)
              ? st
              : 'PENDING';
          state.docController.text =
              rawAgency['document_number']?.toString() ?? '';
          state.validController.text =
              rawAgency['valid_until']?.toString() ?? '';
          state.notesController.text = rawAgency['notes']?.toString() ?? '';
          state.updatedByName = rawAgency['updated_by_name']?.toString();
          state.updatedAt = rawAgency['updated_at']?.toString();
          state.linkedPhotoIds.clear();
          if (rawAgency['photos'] is List) {
            for (final p in (rawAgency['photos'] as List).whereType<Map>()) {
              final pid = p['id']?.toString() ?? '';
              if (pid.isNotEmpty) {
                state.linkedPhotoIds.add(pid);
                if (!_ciqpAvailablePhotos.any(
                  (e) => e['id']?.toString() == pid,
                )) {
                  _ciqpAvailablePhotos.add(Map<String, dynamic>.from(p));
                }
              }
            }
          }
        }
      } else {
        for (final state in _ciqpAgencies.values) {
          state.status = _selectedDropdown;
          if (_selectedEquipments.isNotEmpty) {
            state.isRequired = _selectedEquipments.any(
              (e) => e.toLowerCase() == state.label.toLowerCase(),
            );
          }
        }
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
        _setSlotPhotosFromDynamic(
          'foto_lashing_tongkang',
          task.formValues['foto_lashing_tongkang'],
        );
      }
      if (task.formValues.containsKey('foto_lashing_truk')) {
        _setSlotPhotosFromDynamic(
          'foto_lashing_truk',
          task.formValues['foto_lashing_truk'],
        );
      }
    } else if (task.code == 'preparation' ||
        task.code == 'persiapan_kapal' ||
        task.code == 'persiapan_port') {
      final combined = <String>[];
      void parseInto(dynamic raw) {
        if (raw is List) {
          for (final e in raw) {
            final s = e.toString().trim();
            if (s.isNotEmpty &&
                s != 'READY' &&
                s != 'NOT_READY' &&
                !combined.contains(s)) {
              combined.add(s);
            }
          }
        } else if (raw is String && raw.trim().isNotEmpty) {
          final trimmed = raw.trim();
          if (trimmed == 'READY' || trimmed == 'NOT_READY') return;
          try {
            final parsed = jsonDecode(trimmed);
            if (parsed is List) {
              parseInto(parsed);
              return;
            }
          } catch (_) {}
          for (final part in trimmed.split(',')) {
            final s = part.trim();
            if (s.isNotEmpty && !combined.contains(s)) {
              combined.add(s);
            }
          }
        }
      }

      parseInto(task.formValues['kesiapan_unit']);
      parseInto(
        task.formValues['equipment_sts'] ??
            task.formValues['equipment_port'] ??
            task.formValues['jenis_equipment'],
      );
      _selectedEquipments = combined;
      if (task.formValues.containsKey('foto_equipment_lct')) {
        _setSlotPhotosFromDynamic(
          'foto_equipment_lct',
          task.formValues['foto_equipment_lct'],
        );
      }
      for (final eq in ['forklift', 'sling', 'hook', 'fender']) {
        final key = 'foto_equipment_$eq';
        if (task.formValues.containsKey(key)) {
          _setSlotPhotosFromDynamic(key, task.formValues[key]);
        }
      }
    } else if (task.code == 'persiapan_port') {
      _selectedEquipments = [];
      if (task.formValues.containsKey('foto_crane_sling_prep')) {
        _setSlotPhotosFromDynamic(
          'foto_crane_sling_prep',
          task.formValues['foto_crane_sling_prep'],
        );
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
        _setSlotPhotosFromDynamic(
          'foto_discharge_equipment',
          task.formValues['foto_discharge_equipment'],
        );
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
        _setSlotPhotosFromDynamic(
          'foto_berthing_pelindo',
          task.formValues['foto_berthing_pelindo'],
        );
      }
      if (task.formValues.containsKey('foto_proses_sandar_mv')) {
        _setSlotPhotosFromDynamic(
          'foto_proses_sandar_mv',
          task.formValues['foto_proses_sandar_mv'],
        );
      }
    } else if (task.code == 'cast_off') {
      if (task.formValues.containsKey('barge_cast_off')) {
        final parsed = _parseToggle(task.formValues['barge_cast_off']);
        if (parsed != null) _eventToggleValue = parsed;
      }
      if (task.formValues.containsKey('foto_barge_cast_off')) {
        _setSlotPhotosFromDynamic(
          'foto_barge_cast_off',
          task.formValues['foto_barge_cast_off'],
        );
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
      if (task.formValues.containsKey('foto_progress_bongkar')) {
        _setSlotPhotosFromDynamic(
          'foto_progress_bongkar',
          task.formValues['foto_progress_bongkar'],
        );
      }
      _selectedPackingListItem = task.formValues['packing_list_item']
          ?.toString();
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
      if (task.formValues.containsKey('sandar_longside')) {
        final parsed = _parseToggle(task.formValues['sandar_longside']);
        if (parsed != null) _eventToggles['sandar_longside'] = parsed;
      }
      if (task.formValues.containsKey('foto_sandar_longside')) {
        _setSlotPhotosFromDynamic(
          'foto_sandar_longside',
          task.formValues['foto_sandar_longside'],
        );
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
      _selectedPackingListItem = task.formValues['packing_list_item']
          ?.toString();
      if (task.formValues.containsKey('foto_discharge_port')) {
        _setSlotPhotosFromDynamic(
          'foto_discharge_port',
          task.formValues['foto_discharge_port'],
        );
      }
    } else if (task.code == 'storage') {
      if (task.formValues.containsKey('lokasi_storage')) {
        _selectedDropdown =
            task.formValues['lokasi_storage']?.toString() ??
            'Lapangan Penumpukan A1';
      }
      if (task.formValues.containsKey('foto_cargo_temporary_storage')) {
        _setSlotPhotosFromDynamic(
          'foto_cargo_temporary_storage',
          task.formValues['foto_cargo_temporary_storage'],
        );
      }
    } else if (task.code == 'detail_kendaraan' || task.code == 'vehicle') {
      final savedPlate =
          task.formValues['license_plate']?.toString().trim() ?? '';
      if (savedPlate.isNotEmpty) {
        _textController1.text = savedPlate;
      } else if (_textController1.text.trim().isEmpty &&
          widget.movementName.trim().isNotEmpty) {
        _textController1.text = widget.movementName.trim();
      }
      if (task.formValues.containsKey('driver_id')) {
        final rawDid = task.formValues['driver_id']?.toString();
        if (rawDid != null && rawDid.isNotEmpty) {
          _selectedDriverId = rawDid;
        }
      }
      if (task.formValues.containsKey('driver_name')) {
        _textController2.text =
            task.formValues['driver_name']?.toString() ?? '';
      } else if (_textController2.text.isEmpty) {
        _textController2.text = '';
      }
      for (final slot in [
        'foto_truk_depan',
        'foto_truk_samping',
        'foto_sim_supir',
        'foto_stnk_truk',
        'tire_photos',
      ]) {
        if (task.formValues.containsKey(slot)) {
          _setSlotPhotosFromDynamic(slot, task.formValues[slot]);
        }
      }
    } else if (task.code == 'muat_barang' || task.code == 'cargo') {
      if (task.formValues.containsKey('quantity_moved')) {
        _textController1.text =
            task.formValues['quantity_moved']?.toString() ?? '';
      } else if (_textController1.text.isEmpty) {
        _textController1.text = '';
      }
      if (task.formValues.containsKey('packing_list_item')) {
        _selectedPackingListItem = task.formValues['packing_list_item']
            ?.toString();
      }
      _initMultiCargoRows(task, 'quantity_moved');
    } else if (task.code == 'truk_berangkat') {
      if (task.formValues.containsKey('truk_berangkat')) {
        final parsed = _parseToggle(task.formValues['truk_berangkat']);
        if (parsed != null) _eventToggleValue = parsed;
      }
      if (task.formValues.containsKey('foto_truk_berangkat')) {
        _setSlotPhotosFromDynamic(
          'foto_truk_berangkat',
          task.formValues['foto_truk_berangkat'],
        );
      }
    } else if (task.code == 'surat_jalan') {
      if (task.formValues.containsKey('nomor_surat_jalan')) {
        _textController1.text =
            task.formValues['nomor_surat_jalan']?.toString() ?? '';
      } else if (_textController1.text.isEmpty) {
        _textController1.text = 'DO-PLB-2026-092';
      }
      final rawDnDate = task.formValues['delivery_note_date']
          ?.toString()
          .trim();
      _deliveryNoteDate = (rawDnDate != null && rawDnDate.isNotEmpty)
          ? DateTime.tryParse(rawDnDate.split('T').first)
          : null;
      if (task.formValues.containsKey('foto_surat_jalan')) {
        _setSlotPhotosFromDynamic(
          'foto_surat_jalan',
          task.formValues['foto_surat_jalan'],
        );
      }
    } else if (task.code == 'penerimaan_site' || task.code == 'site_delivery') {
      _initMultiCargoRows(task, 'jumlah_diterima');
      if (task.formValues.containsKey('nama_penerima_site')) {
        _recipientController.text =
            task.formValues['nama_penerima_site']?.toString() ?? '';
      }
      const allowedKondisi = [
        'LENGKAP_DAN_BAIK',
        'RUSAK',
        'KURANG',
        'KEMASAN_SOBEK',
      ];
      final savedKondisi =
          task.formValues['kondisi_barang']?.toString().trim() ?? '';
      _selectedDropdown = allowedKondisi.contains(savedKondisi)
          ? savedKondisi
          : 'LENGKAP_DAN_BAIK';
      if (task.formValues.containsKey('foto_surat_jalan_ttd_cap')) {
        _setSlotPhotosFromDynamic(
          'foto_surat_jalan_ttd_cap',
          task.formValues['foto_surat_jalan_ttd_cap'],
        );
      }
    }

    if (task.notes != null && task.notes!.isNotEmpty) {
      _notesController.text = task.notes!;
    }
    _initialFormSignature = _computeFormSignature();
  }

  Future<void> _loadReportDraftFromDbOrServer() async {
    final sessionId = widget.sessionId;
    final checkpointId = widget.checkpointId;
    final isGeneral = _isGeneralContext;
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
              status: _currentTask.status == 'completed'
                  ? 'completed'
                  : (serverReport.status.isNotEmpty
                        ? serverReport.status
                        : _currentTask.status),
            );
            _populateControllersFromTask(_currentTask);
          } else if (serverReport.notes.isNotEmpty &&
              _notesController.text.isEmpty) {
            _notesController.text = serverReport.notes;
          }

          if (serverReport.photos.isNotEmpty) {
            final multiSlotKey = _resolveMultiplePhotoSlotKey();
            final actionSlotKeys = _resolveActionSlotKeys();
            // Clear stale local paths for slots that are now authoritative on server
            for (final sk in actionSlotKeys) {
              _slotPhotos[sk]?.removeWhere(
                (p) => !p.startsWith('http://') && !p.startsWith('https://'),
              );
            }
            _photos.removeWhere(
              (p) => !p.startsWith('http://') && !p.startsWith('https://'),
            );
            for (final photo in serverReport.photos) {
              final url = photo.remoteUrl ?? photo.localFilePath ?? '';
              if (url.isEmpty) continue;
              if (photo.fieldKey.isNotEmpty &&
                  (actionSlotKeys.isEmpty ||
                      actionSlotKeys.contains(photo.fieldKey))) {
                _addSlotPhoto(photo.fieldKey, url);
              }
              if (photo.fieldKey == multiSlotKey ||
                  (actionSlotKeys.isEmpty && photo.fieldKey.isEmpty)) {
                if (!_photos.contains(url)) {
                  _photos.add(url);
                }
              }
            }
          } else if (serverReport.photoPaths.isNotEmpty && _photos.isEmpty) {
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
      if (repo is OnlineReportRepository) {
        final unsent = await repo.getUnsentDraft(
          checkpointId: checkpointId,
          movementId: movementId,
        );
        if (unsent != null && mounted) {
          final rawFields = unsent['fieldValues'];
          final unsentNotes = unsent['notes'] as String?;
          setState(() {
            if (rawFields is Map) {
              final merged = Map<String, dynamic>.from(_currentTask.formValues)
                ..addAll(Map<String, dynamic>.from(rawFields));
              _currentTask = _currentTask.copyWith(
                formValues: merged,
                notes: (unsentNotes != null && unsentNotes.isNotEmpty)
                    ? unsentNotes
                    : _currentTask.notes,
              );
              _populateControllersFromTask(_currentTask);
            } else if (unsentNotes != null && unsentNotes.isNotEmpty) {
              _notesController.text = unsentNotes;
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Draft lokal yang belum terkirim dipulihkan. Tekan Simpan/Kirim untuk mencoba lagi.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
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
    for (final agency in _ciqpAgencies.values) {
      agency.dispose();
    }
    super.dispose();
  }

  Future<void> _pickSlotPhoto(String slotKey, String title) async {
    if (_photoPicker.isPicking) return;
    final source = await showPhotoSourcePicker(context);
    if (source == null || !mounted) return;

    try {
      if (slotKey == 'tire_photos' && source == ImageSource.gallery) {
        final pickedList = await _photoPicker.pickMultiImages();
        if (pickedList.isEmpty || !mounted) return;
        setState(() {
          for (final item in pickedList) {
            _addSlotPhoto(slotKey, item.path);
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${pickedList.length} foto $title berhasil dipilih'),
            duration: const Duration(seconds: 1),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      final picked = await _photoPicker.pickPhoto(source: source);
      if (picked == null || !mounted) return;
      setState(() {
        _addSlotPhoto(slotKey, picked.path);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Foto $title berhasil dipilih'),
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on PhotoPickerException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppColors.statusError,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Set<String> _resolveActionSlotKeys() {
    final actions = widget.templateSnapshot?.actions ?? const [];
    for (final act in actions) {
      if (act.key == _currentTask.code) {
        return act.photoSlots.map((s) => s.fieldKey).toSet();
      }
    }
    return const {};
  }

  String _resolveMultiplePhotoSlotKey() {
    final actions = widget.templateSnapshot?.actions ?? const [];
    for (final act in actions) {
      if (act.key == _currentTask.code && act.photoSlots.isNotEmpty) {
        final multi = act.photoSlots.where(
          (s) => s.allowMultiple || s.maxPhotos > 1,
        );
        if (multi.isNotEmpty) return multi.first.fieldKey;
        return act.photoSlots.first.fieldKey;
      }
    }
    switch (_currentTask.code) {
      case 'persiapan_kapal':
      case 'preparation':
        return 'foto_equipment_lct';
      case 'ciqp':
        return 'foto_ciqp_approval';
      case 'sandar_longside':
        return 'foto_sandar_longside';
      case 'bongkar_mv':
      case 'discharge':
        return 'foto_progress_bongkar';
      case 'discharge_port':
        return 'foto_discharge_port';
      case 'lashing':
        return _stepSeq == 1 ? 'foto_lashing_tongkang' : 'foto_lashing_truk';
      case 'cast_off':
        return 'foto_barge_cast_off';
      case 'detail_kendaraan':
      case 'vehicle':
        return 'foto_truck_depan';
      case 'muat_barang':
      case 'cargo':
        return 'foto_tiket_timbang';
      case 'truk_berangkat':
        return 'foto_truk_berangkat';
      case 'surat_jalan':
      case 'documentation':
        return 'foto_surat_jalan';
      case 'penerimaan_site':
      case 'site_delivery':
        return 'foto_surat_jalan_pod';
      default:
        return 'foto_custom_inspection';
    }
  }

  String _watchCargoUnit() {
    final items =
        ref
            .watch(packingListItemsProvider(widget.sessionId ?? 'session-demo'))
            .valueOrNull ??
        const <PackingListItem>[];
    final selected = _resolveSelectedPackingItem();
    if (selected != null && selected.unit.trim().isNotEmpty) {
      return selected.unit.trim();
    }
    if (items.isNotEmpty && items.first.unit.trim().isNotEmpty) {
      return items.first.unit.trim();
    }
    return 'MT';
  }

  double? _resolveMovementAllocatedQuantity() {
    if (widget.sessionId == null || widget.checkpointId == null) return null;
    final progress = ref
        .watch(
          checkpointPackingListProgressProvider((
            sessionId: widget.sessionId!,
            checkpointId: widget.checkpointId!,
          )),
        )
        .valueOrNull;
    if (progress == null) return null;
    for (final m in progress.movements) {
      if (m.id == widget.movementId &&
          m.allocatedQuantity != null &&
          m.allocatedQuantity! > 0) {
        return m.allocatedQuantity;
      }
    }
    return null;
  }

  String _resolveCargoUnit() {
    final selected = _resolveSelectedPackingItem();
    if (selected != null && selected.unit.trim().isNotEmpty) {
      return selected.unit.trim();
    }
    final items =
        ref
            .read(packingListItemsProvider(widget.sessionId ?? 'session-demo'))
            .valueOrNull ??
        const <PackingListItem>[];
    if (items.isNotEmpty && items.first.unit.trim().isNotEmpty) {
      return items.first.unit.trim();
    }
    return 'MT';
  }

  static const Set<String> _knownMovementOnlyKeys = {
    'license_plate',
    'driver_id',
    'driver_name',
    'quantity_moved',
    'jumlah_dipindah_sesi',
    'jumlah_didischarge_sesi',
    'kapasitas_tongkang',
    'status_bongkar',
    'status_discharge',
    'status_lashing',
    'jenis_pengaman',
    'barge_cast_off',
    'truk_berangkat',
    'nomor_surat_jalan',
    'nomor_dokumen',
    'nama_penerima_site',
    'nama_penerima',
    'kondisi_barang',
    'jumlah_diterima',
    'trigger_finance',
  };

  Map<String, dynamic> _collectFormValues() {
    final values = Map<String, dynamic>.from(_currentTask.formValues);
    values.remove('ciqp_record');
    values.remove('ciqp_available_photos');
    values.remove('__action_statuses');
    if (_currentTask.code == 'ciqp') {
      _ensureDefaultCiqpAgencies();
      final docNo = _textController1.text.trim();
      final validUntil = _textController2.text.trim();
      if (docNo.isNotEmpty) values['nomor_ciqp'] = docNo;
      if (validUntil.isNotEmpty) values['tanggal_berlaku'] = validUntil;
      if (values['waktu_mulai_ciqp']?.toString().trim().isEmpty ?? true) {
        values['waktu_mulai_ciqp'] = DateTime.now().toUtc().toIso8601String();
      }
      values['instansi_ciqp'] = _ciqpAgencies.values
          .where((a) => a.isRequired)
          .map((a) => a.label)
          .toList();
      values['status_ciqp'] = _deriveCiqpOverallStatus();
      values['catatan_ciqp'] = _notesController.text.trim();
      values['ciqp_agencies'] = _ciqpAgencies.values.map((a) {
        return {
          'agency_code': a.agencyCode,
          'is_required': a.isRequired,
          'status': a.status,
          'document_number': a.docController.text.trim().isEmpty
              ? null
              : a.docController.text.trim(),
          'valid_until': a.validController.text.trim().isEmpty
              ? null
              : a.validController.text.trim(),
          'notes': a.notesController.text.trim().isEmpty
              ? null
              : a.notesController.text.trim(),
          'photo_ids': a.linkedPhotoIds,
          'photo_client_event_ids': a.linkedLocalPhotos
              .map((p) => p.clientEventId)
              .toList(),
        };
      }).toList();
    } else if (_currentTask.code == 'preparation' ||
        _currentTask.code == 'persiapan_kapal') {
      const unitLabels = {
        'Mother Vessel Siap',
        'Tongkang Siap',
        'Tim PBM Siap',
        'Equipment (LCT/STS)',
        'PBM (angkut pekerja)',
        'Mother Vessel',
        'Tongkang',
      };
      values['kesiapan_unit'] = _selectedEquipments
          .where((e) => unitLabels.contains(e))
          .toList();
      values['equipment_sts'] = _selectedEquipments
          .where((e) => !unitLabels.contains(e))
          .toList();
    } else if (_currentTask.code == 'persiapan_port') {
      values['equipment_port'] = _selectedEquipments;
    } else if (_currentTask.code == 'sandar_longside') {
      for (final entry in _eventToggles.entries) {
        values[entry.key] = entry.value;
      }
    } else if (_currentTask.code == 'jadwal_sandar') {
      final berthVal = _selectedDropdown == 'Lainnya (Input Manual)'
          ? _textController1.text.trim()
          : _selectedDropdown;
      values['dermaga_pelindo'] = berthVal;
      values['berth_id'] = berthVal;
      values['jadwal_sandar_pelindo'] = _textController2.text.trim();
    } else if (_currentTask.code == 'berthing') {
      values['waktu_sandar'] = _textController2.text.trim();
      for (final entry in _eventToggles.entries) {
        values[entry.key] = entry.value;
      }
    } else if (_currentTask.code == 'discharge_port') {
      final activeItem = _resolveSelectedPackingItem();
      values['jumlah_didischarge_sesi'] = _textController1.text.trim();
      values['status_discharge'] = _selectedDropdown;
      values['satuan'] = _resolveCargoUnit();
      if (_selectedPackingListItem != null) {
        values['packing_list_item'] = _selectedPackingListItem;
      }
      if (activeItem != null && activeItem.id.isNotEmpty) {
        values['packing_list_item_id'] = activeItem.id;
      }
    } else if (_currentTask.code == 'storage') {
      final storageVal = _selectedDropdown == 'Lainnya (Input Manual)'
          ? _textController1.text.trim()
          : _selectedDropdown;
      values['lokasi_storage'] = storageVal;
      values['storage_location_id'] = storageVal;
    } else if (_currentTask.code == 'detail_kendaraan' ||
        _currentTask.code == 'vehicle') {
      final plateVal = _textController1.text.trim().isNotEmpty
          ? _textController1.text.trim()
          : widget.movementName.trim();
      values['license_plate'] = plateVal;
      if (_textController2.text.trim().isNotEmpty) {
        values['driver_name'] = _textController2.text.trim();
      }
    } else if (_currentTask.code == 'muat_barang' ||
        _currentTask.code == 'cargo') {
      final items =
          ref
              .read(
                packingListItemsProvider(widget.sessionId ?? 'session-demo'),
              )
              .valueOrNull ??
          const <PackingListItem>[];
      if (_multiCargoRows.isNotEmpty && items.isNotEmpty) {
        final multiPayload = <Map<String, dynamic>>[];
        double totalQty = 0.0;
        PackingListItem? firstItem;
        for (final row in _multiCargoRows) {
          final matched =
              items
                  .where(
                    (it) =>
                        it.id == row.itemKey ||
                        it.label == row.itemKey ||
                        it.rawName == row.itemKey,
                  )
                  .firstOrNull ??
              items.first;
          firstItem ??= matched;
          final parsed =
              double.tryParse(
                row.qtyController.text.trim().replaceAll(',', '.'),
              ) ??
              0.0;
          if (parsed > 0) {
            totalQty += parsed;
            multiPayload.add({
              'packing_list_item_id': matched.id,
              'item_name': matched.rawName,
              'quantity': parsed % 1 == 0 ? parsed.toInt() : parsed,
              'unit': matched.unit,
            });
          }
        }
        values['packing_list_items'] = multiPayload;
        values['quantity_moved'] = totalQty % 1 == 0
            ? totalQty.toInt().toString()
            : totalQty.toString();
        values['satuan'] = firstItem?.unit ?? _resolveCargoUnit();
        if (firstItem != null) {
          values['packing_list_item'] = firstItem.label;
          if (firstItem.id.isNotEmpty) {
            values['packing_list_item_id'] = firstItem.id;
          }
        }
      } else {
        final activeItem = _resolveSelectedPackingItem();
        values['quantity_moved'] = _textController1.text.trim();
        values['satuan'] = _resolveCargoUnit();
        if (_selectedPackingListItem != null) {
          values['packing_list_item'] = _selectedPackingListItem;
        }
        if (activeItem != null && activeItem.id.isNotEmpty) {
          values['packing_list_item_id'] = activeItem.id;
        }
      }
    } else if (_currentTask.code == 'truk_berangkat') {
      if (_eventToggleValue != null) {
        values['truk_berangkat'] = _eventToggleValue;
      }
    } else if (_currentTask.code == 'surat_jalan') {
      values['nomor_surat_jalan'] = _textController1.text.trim();
      values['delivery_note_date'] = _deliveryNoteDate != null
          ? _formatDateIso(_deliveryNoteDate!)
          : null;
    } else if (_currentTask.code == 'penerimaan_site' ||
        _currentTask.code == 'site_delivery') {
      values['nama_penerima_site'] = _recipientController.text.trim();
      const allowedKondisi = [
        'LENGKAP_DAN_BAIK',
        'RUSAK',
        'KURANG',
        'KEMASAN_SOBEK',
      ];
      values['kondisi_barang'] = allowedKondisi.contains(_selectedDropdown)
          ? _selectedDropdown
          : 'LENGKAP_DAN_BAIK';
      final items =
          ref
              .read(
                packingListItemsProvider(widget.sessionId ?? 'session-demo'),
              )
              .valueOrNull ??
          const <PackingListItem>[];
      if (_multiCargoRows.isNotEmpty && items.isNotEmpty) {
        final multiPayload = <Map<String, dynamic>>[];
        double totalQty = 0.0;
        PackingListItem? firstItem;
        for (final row in _multiCargoRows) {
          final matched =
              items
                  .where(
                    (it) =>
                        it.id == row.itemKey ||
                        it.label == row.itemKey ||
                        it.rawName == row.itemKey,
                  )
                  .firstOrNull ??
              items.first;
          firstItem ??= matched;
          final parsed =
              double.tryParse(
                row.qtyController.text.trim().replaceAll(',', '.'),
              ) ??
              0.0;
          if (parsed > 0) {
            totalQty += parsed;
            multiPayload.add({
              'packing_list_item_id': matched.id,
              'item_name': matched.rawName,
              'quantity': parsed % 1 == 0 ? parsed.toInt() : parsed,
              'unit': matched.unit,
            });
          }
        }
        values['packing_list_items'] = multiPayload;
        if (totalQty > 0) {
          values['jumlah_diterima'] = totalQty % 1 == 0
              ? totalQty.toInt().toString()
              : totalQty.toString();
        }
        if (firstItem != null) {
          values['packing_list_item'] = firstItem.label;
          if (firstItem.id.isNotEmpty) {
            values['packing_list_item_id'] = firstItem.id;
          }
        }
      } else {
        final activeItem = _resolveSelectedPackingItem();
        if (_textController1.text.trim().isNotEmpty) {
          values['jumlah_diterima'] = _textController1.text.trim();
        }
        if (_selectedPackingListItem != null) {
          values['packing_list_item'] = _selectedPackingListItem;
        }
        if (activeItem != null && activeItem.id.isNotEmpty) {
          values['packing_list_item_id'] = activeItem.id;
        }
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
      final activeItem = _resolveSelectedPackingItem();
      final qtyText = _textController1.text.trim();
      values['jumlah_dipindah_sesi'] = qtyText;
      if (qtyText.isNotEmpty) {
        values['total_dipindah'] = qtyText;
      }
      values['status_bongkar'] = _selectedDropdown;
      values['satuan'] = _resolveCargoUnit();
      if (_selectedPackingListItem != null) {
        values['packing_list_item'] = _selectedPackingListItem;
      }
      if (activeItem != null && activeItem.id.isNotEmpty) {
        values['packing_list_item_id'] = activeItem.id;
      }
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
      values['nomor_surat_jalan'] = _textController1.text.trim();
      if (_stepSeq == 3 && _selectedPackingListItem != null) {
        values['packing_list_item'] = _selectedPackingListItem;
      } else if (_stepSeq == 4) {
        values['nama_penerima_site'] = _recipientController.text.trim();
        const allowedKondisi = [
          'LENGKAP_DAN_BAIK',
          'RUSAK',
          'KURANG',
          'KEMASAN_SOBEK',
        ];
        values['kondisi_barang'] = allowedKondisi.contains(_selectedDropdown)
            ? _selectedDropdown
            : 'LENGKAP_DAN_BAIK';
        values['trigger_finance'] = 'AUTOMATED_ON_COMPLETION';
      }
    }
    if (_eventToggleValue != null) {
      values['event_toggle'] = _eventToggleValue;
    }
    for (final entry in _slotPhotos.entries) {
      if (entry.value.isNotEmpty) {
        values[entry.key] = entry.value.length == 1
            ? entry.value.first
            : entry.value;
      }
    }

    if (_isGeneralContext) {
      final movementScopedFromSnapshot = <String>{};
      final snapshotFields = widget.templateSnapshot?.fields ?? const [];
      for (final f in snapshotFields) {
        if (f.scope.toUpperCase() == 'MOVEMENT') {
          movementScopedFromSnapshot.add(f.fieldKey);
        }
      }
      values.removeWhere(
        (key, _) =>
            movementScopedFromSnapshot.contains(key) ||
            _knownMovementOnlyKeys.contains(key),
      );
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

  Future<(double?, double?)> _resolveGpsForSubmit(
    Map<String, dynamic> values,
  ) async {
    final extracted = _extractGpsCoordinates(values);
    if (extracted.$1 != null && extracted.$2 != null) {
      return extracted;
    }
    try {
      final res = await LocationService.getCurrentCoordinates();
      if (res.latitude != null && res.longitude != null) {
        return (res.latitude, res.longitude);
      }
    } catch (_) {}
    return (null, null);
  }

  Future<void> _saveDraft() async {
    if (widget.isReadOnly || _isSubmitting) return;

    if (_currentTask.code == 'ciqp') {
      _ensureDefaultCiqpAgencies();
      if (!_ciqpAgencies.values.any((a) => a.isRequired)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Minimal satu instansi CIQP harus dipilih sebagai diperlukan.',
            ),
            backgroundColor: AppColors.statusError,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      for (final agency in _ciqpAgencies.values) {
        if (!agency.isRequired) continue;
        final hasPhoto =
            agency.linkedPhotoIds.isNotEmpty ||
            agency.linkedLocalPhotos.isNotEmpty;
        if (agency.status == 'CLEARED' && !hasPhoto) {
          setState(() => agency.expanded = true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Instansi ${agency.label} wajib memiliki minimal 1 bukti foto sebelum berstatus Cleared.',
              ),
              backgroundColor: AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        if (agency.status == 'REJECTED' &&
            agency.notesController.text.trim().isEmpty) {
          setState(() => agency.expanded = true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Catatan alasan penolakan wajib diisi untuk instansi ${agency.label}.',
              ),
              backgroundColor: AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      }
    }

    final values = _collectFormValues();
    final (reportLat, reportLng) = await _resolveGpsForSubmit(values);

    if (widget.sessionId != null && widget.checkpointId != null) {
      final isGeneral = _isGeneralContext;
      final effectiveMovementId = isGeneral ? 'general' : widget.movementId;
      final reportId = isGeneral
          ? 'REP-${widget.checkpointId}-GENERAL'
          : 'REP-${widget.checkpointId}-${widget.movementId}';

      setState(() => _isSubmitting = true);
      try {
        if (_currentTask.code == 'ciqp') {
          for (final agency in _ciqpAgencies.values) {
            for (final localPhoto in agency.linkedLocalPhotos) {
              await ref
                  .read(reportRepositoryProvider)
                  .savePhotoMetadata(
                    sessionId: widget.sessionId!,
                    checkpointId: widget.checkpointId!,
                    movementId: effectiveMovementId,
                    reportId: reportId,
                    fieldKey: 'foto_ciqp_approval',
                    localFilePath: localPhoto.path,
                    caption: agency.label,
                    actionKey: 'ciqp',
                    clientEventId: localPhoto.clientEventId,
                    allowMultiple: true,
                  );
            }
          }
        }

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
              isDraft: true,
            );

        for (final entry in _slotPhotos.entries) {
          final isMultiSlot =
              entry.value.length > 1 || entry.key == 'tire_photos';
          for (final path in entry.value) {
            if (path.isNotEmpty) {
              await ref
                  .read(reportRepositoryProvider)
                  .savePhotoMetadata(
                    sessionId: widget.sessionId!,
                    checkpointId: widget.checkpointId!,
                    movementId: effectiveMovementId,
                    reportId: reportId,
                    fieldKey: entry.key,
                    localFilePath: path,
                    actionKey: _currentTask.code,
                    allowMultiple: isMultiSlot,
                  );
            }
          }
        }

        final multiSlotKey = _resolveMultiplePhotoSlotKey();
        for (int i = 0; i < _photos.length; i++) {
          await ref
              .read(reportRepositoryProvider)
              .savePhotoMetadata(
                sessionId: widget.sessionId!,
                checkpointId: widget.checkpointId!,
                movementId: effectiveMovementId,
                reportId: reportId,
                fieldKey: multiSlotKey,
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
      GtdTopToast.show(
        context,
        title: 'Draft Disimpan',
        description: 'Draft "${_currentTask.title}" berhasil disimpan.',
        icon: AppIcons.draft,
      );

      Navigator.of(context).pop(updated);
    }
  }

  Future<void> _submitReport() async {
    if (widget.isReadOnly || _isSubmitting) return;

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
                  Icons.check_circle_outline_rounded,
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Tandai Laporan Selesai?',
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pastikan data "${_currentTask.title}" sudah lengkap dan sesuai sebelum diselesaikan.',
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
                          minimumSize: const Size(0, 44),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Ya, Selesai'),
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
              .read(
                packingListItemsProvider(widget.sessionId ?? 'session-demo'),
              )
              .valueOrNull ??
          const <PackingListItem>[];
      if (packingItems.isNotEmpty) {
        if ((_currentTask.code == 'muat_barang' ||
                _currentTask.code == 'cargo') &&
            _multiCargoRows.isNotEmpty) {
          if (_hasAnyBulkSelected) {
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
        } else {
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
    }

    // 2b. Packing List Quantity Cap Validation (Step 1-4)
    final isMultiCargoTask =
        (_currentTask.code == 'muat_barang' ||
            _currentTask.code == 'cargo' ||
            _currentTask.code == 'penerimaan_site' ||
            _currentTask.code == 'site_delivery') &&
        _multiCargoRows.isNotEmpty;
    if (isMultiCargoTask) {
      for (var i = 0; i < _multiCargoRows.length; i++) {
        final rowErr = _validateSingleCargoRow(_multiCargoRows[i]);
        if (rowErr != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Item #${i + 1}: $rowErr'),
              backgroundColor: AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      }
    } else if (_currentTask.code == 'bongkar_mv' ||
        _currentTask.code == 'discharge' ||
        _currentTask.code == 'discharge_port' ||
        _currentTask.code == 'muat_barang' ||
        _currentTask.code == 'cargo' ||
        _currentTask.code == 'penerimaan_site' ||
        _currentTask.code == 'site_delivery') {
      final activeItem = _resolveSelectedPackingItem();
      if (activeItem != null && activeItem.quantity > 0) {
        final enteredQty = double.tryParse(
          _textController1.text.replaceAll(',', '').trim(),
        );
        if (enteredQty == null || enteredQty <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Jumlah kargo wajib diisi lebih dari 0.'),
              backgroundColor: AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }

        double effectiveMax = activeItem.quantity;
        if (widget.sessionId != null && widget.checkpointId != null) {
          final progress = ref
              .read(
                checkpointPackingListProgressProvider((
                  sessionId: widget.sessionId!,
                  checkpointId: widget.checkpointId!,
                )),
              )
              .valueOrNull;
          if (progress != null) {
            final prevQtyRaw =
                _currentTask.formValues['jumlah_dipindah_sesi'] ??
                _currentTask.formValues['jumlah_didischarge_sesi'] ??
                _currentTask.formValues['quantity_moved'] ??
                _currentTask.formValues['jumlah_diterima'] ??
                _currentTask.formValues['quantity'];
            final prevQty =
                double.tryParse(
                  prevQtyRaw?.toString().replaceAll(',', '') ?? '',
                ) ??
                0.0;
            for (final pi in progress.items) {
              if (pi.id == activeItem.id ||
                  pi.itemName.trim().toLowerCase() ==
                      activeItem.rawName.trim().toLowerCase()) {
                effectiveMax = (pi.remainingQuantity + prevQty).clamp(
                  0.0,
                  activeItem.quantity,
                );
                break;
              }
            }
          }
        }

        if (enteredQty > effectiveMax + 0.0005) {
          final maxLabel = effectiveMax % 1 == 0
              ? effectiveMax.toInt().toString()
              : effectiveMax.toStringAsFixed(2);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Jumlah melebihi sisa Packing List "${activeItem.rawName}" (maks. $maxLabel ${activeItem.unit}).',
              ),
              backgroundColor: AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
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

    if (_currentTask.code == 'ciqp') {
      _ensureDefaultCiqpAgencies();
      if (!_ciqpAgencies.values.any((a) => a.isRequired)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Minimal satu instansi CIQP harus dipilih sebagai diperlukan.',
            ),
            backgroundColor: AppColors.statusError,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      for (final agency in _ciqpAgencies.values) {
        if (!agency.isRequired) continue;
        final hasPhoto =
            agency.linkedPhotoIds.isNotEmpty ||
            agency.linkedLocalPhotos.isNotEmpty;
        if (agency.status == 'CLEARED' && !hasPhoto) {
          setState(() => agency.expanded = true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Instansi ${agency.label} wajib memiliki minimal 1 bukti foto sebelum berstatus Cleared.',
              ),
              backgroundColor: AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        if (agency.status == 'REJECTED' &&
            agency.notesController.text.trim().isEmpty) {
          setState(() => agency.expanded = true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Catatan alasan penolakan wajib diisi untuk instansi ${agency.label}.',
              ),
              backgroundColor: AppColors.statusError,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      }
    }

    final values = _collectFormValues();
    final (reportLat, reportLng) = await _resolveGpsForSubmit(values);

    if (widget.sessionId != null && widget.checkpointId != null) {
      final isGeneral = _isGeneralContext;
      final effectiveMovementId = isGeneral ? 'general' : widget.movementId;
      final reportId = isGeneral
          ? 'REP-${widget.checkpointId}-GENERAL'
          : 'REP-${widget.checkpointId}-${widget.movementId}';

      setState(() => _isSubmitting = true);
      try {
        if (_currentTask.code == 'ciqp') {
          for (final agency in _ciqpAgencies.values) {
            for (final localPhoto in agency.linkedLocalPhotos) {
              await ref
                  .read(reportRepositoryProvider)
                  .savePhotoMetadata(
                    sessionId: widget.sessionId!,
                    checkpointId: widget.checkpointId!,
                    movementId: effectiveMovementId,
                    reportId: reportId,
                    fieldKey: 'foto_ciqp_approval',
                    localFilePath: localPhoto.path,
                    caption: agency.label,
                    actionKey: 'ciqp',
                    clientEventId: localPhoto.clientEventId,
                    allowMultiple: true,
                  );
            }
          }
        }

        for (final entry in _slotPhotos.entries) {
          final isMultiSlot =
              entry.value.length > 1 || entry.key == 'tire_photos';
          for (final path in entry.value) {
            if (path.isNotEmpty) {
              await ref
                  .read(reportRepositoryProvider)
                  .savePhotoMetadata(
                    sessionId: widget.sessionId!,
                    checkpointId: widget.checkpointId!,
                    movementId: effectiveMovementId,
                    reportId: reportId,
                    fieldKey: entry.key,
                    localFilePath: path,
                    actionKey: _currentTask.code,
                    allowMultiple: isMultiSlot,
                  );
            }
          }
        }

        final multiSlotKey = _resolveMultiplePhotoSlotKey();
        for (int i = 0; i < _photos.length; i++) {
          await ref
              .read(reportRepositoryProvider)
              .savePhotoMetadata(
                sessionId: widget.sessionId!,
                checkpointId: widget.checkpointId!,
                movementId: effectiveMovementId,
                reportId: reportId,
                fieldKey: multiSlotKey,
                localFilePath: _photos[i],
                actionKey: _currentTask.code,
                allowMultiple: true,
              );
        }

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
              isDraft: false,
            );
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

    final isCiqpTask = _currentTask.code == 'ciqp';
    final ciqpStatusVal = (values['status_ciqp'] ?? values['ciqp_status'])
        ?.toString()
        .toUpperCase()
        .trim();
    final isCiqpFinal =
        ciqpStatusVal == 'CLEARED' || ciqpStatusVal == 'REJECTED';
    final resolvedTaskStatus = (isCiqpTask && !isCiqpFinal)
        ? 'draft'
        : 'completed';

    final updated = _currentTask.copyWith(
      status: resolvedTaskStatus,
      photos: _photos,
      notes: _notesController.text.trim(),
      formValues: values,
    );

    if (mounted) {
      GtdTopToast.show(
        context,
        title: 'Laporan Terkirim',
        description: 'Laporan "${_currentTask.title}" berhasil dilaporkan.',
        icon: Icons.check_rounded,
      );

      Navigator.of(context).pop(updated);
    }
  }

  Future<void> _showServerWarningsDialog(
    List<Map<String, dynamic>> warnings,
  ) async {
    final messages = warnings.map((w) {
      final msg = w['message']?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
      final code = w['code']?.toString() ?? 'warning';
      if (code == 'exceeds_previous_step') {
        return 'Jumlah kumulatif pada tahap ini melebihi jumlah tahap sebelumnya. Mohon periksa kembali catatan Anda.';
      }
      return 'Peringatan data laporan ($code).';
    }).toList();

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
    final isCompleted = _currentTask.status == 'completed';
    final isDraft = _currentTask.status == 'draft';
    final statusColor = isCompleted
        ? Colors.white
        : (isDraft ? AppColors.statusWarning : AppColors.primary);
    final statusBg = isCompleted
        ? AppColors.primary
        : (isDraft ? AppColors.secondarySoft : Colors.white);
    final statusText = isCompleted ? 'Selesai' : (isDraft ? 'Draft' : 'Baru');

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
          widget.isReadOnly
              ? 'Detail ${_currentTask.title}'
              : _currentTask.title,
          style: AppTypography.titleMedium.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: AppRadius.borderPill,
                ),
                child: Text(
                  statusText,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isLoadingReport)
            const LinearProgressIndicator(
              minHeight: 2,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_loadErrorMessage != null) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.statusError.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.statusError.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            AppIcons.error,
                            color: AppColors.statusError,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _loadErrorMessage!,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.statusError,
                                fontSize: 12,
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
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.statusWarningSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.statusWarning.withValues(
                            alpha: 0.35,
                          ),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            AppIcons.warning,
                            color: AppColors.statusWarning,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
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
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.statusWarning,
                                      borderRadius: BorderRadius.circular(8),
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

                  // Compact Read-Only Info Strip
                  if (widget.isReadOnly) ...[
                    () {
                      final isTaskCompleted =
                          _currentTask.status == 'completed';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            HugeIcon(
                              icon: isTaskCompleted
                                  ? HugeIcons.strokeRoundedCheckmarkCircle02
                                  : HugeIcons.strokeRoundedLockPassword,
                              color: isTaskCompleted
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isTaskCompleted
                                    ? 'Laporan sudah selesai — data hanya dapat dilihat'
                                    : 'Mode lihat saja — hanya PIC tahap ini yang dapat mengubah laporan',
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 11.5,
                                  color: isTaskCompleted
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }(),
                  ],

                  if (_currentTask.mode == 'discharge_sessions') ...[
                    DischargeSessionManagerWidget(
                      sessionId: widget.sessionId ?? 'session-demo',
                      checkpointId: widget.checkpointId ?? 'checkpoint-demo',
                      movementId: widget.movementId,
                      allocatedQuantity: 0,
                      photoFieldKey: _stepSeq == 2
                          ? 'foto_discharge_port'
                          : 'foto_progress_bongkar',
                      enabled: !widget.isReadOnly,
                    ),
                  ] else if (_currentTask.code == 'perjalanan_pbm') ...[
                    PbmTripManagerWidget(
                      sessionId: widget.sessionId ?? 'session-demo',
                      checkpointId: widget.checkpointId ?? 'checkpoint-demo',
                      enabled: !widget.isReadOnly,
                    ),
                  ] else ...[
                    // Single unified scroll view: Data, Notes & Action-Specific Photo Slots
                    _buildDataAndNotesSection(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _currentTask.mode == 'discharge_sessions'
          ? DischargeSessionBottomActionBar(
              sessionId: widget.sessionId ?? 'session-demo',
              checkpointId: widget.checkpointId ?? 'checkpoint-demo',
              movementId: widget.movementId,
              enabled: !widget.isReadOnly,
              onBack: () => Navigator.of(context).pop(),
            )
          : _currentTask.code == 'perjalanan_pbm'
          ? null
          : SafeArea(
              top: false,
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                child: widget.isReadOnly
                    ? _buildGradientPillButton(
                        label: 'Kembali',
                        onTap: () => Navigator.of(context).pop(),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedBuilder(
                            animation: Listenable.merge([
                              _textController1,
                              _recipientController,
                              ..._multiCargoRows.map((r) => r.qtyController),
                            ]),
                            builder: (context, _) {
                              final isBlocked =
                                  _isSubmitting ||
                                  (_currentTask.code == 'ciqp' &&
                                      _deriveCiqpOverallStatus() !=
                                          'CLEARED') ||
                                  ((_currentTask.code == 'persiapan_kapal' ||
                                          _currentTask.code == 'preparation') &&
                                      !_isPersiapanKapalComplete) ||
                                  (_currentTask.code == 'lashing' &&
                                      !_isLashingComplete) ||
                                  (_currentTask.code == 'persiapan_port' &&
                                      !_isPersiapanPortComplete) ||
                                  (_currentTask.code == 'cast_off' &&
                                      !_isCastOffComplete) ||
                                  ((_currentTask.code == 'muat_barang' ||
                                          _currentTask.code == 'cargo') &&
                                      !_isMuatBarangComplete) ||
                                  ((_currentTask.code == 'penerimaan_site' ||
                                          _currentTask.code ==
                                              'site_delivery') &&
                                      !_isPenerimaanSiteComplete);
                              return _buildGradientPillButton(
                                label: 'Tandai Selesai',
                                isLoading: _isSubmitting,
                                onTap: isBlocked ? null : _submitReport,
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          AnimatedBuilder(
                            animation: Listenable.merge([
                              _textController1,
                              _textController2,
                              _recipientController,
                              _notesController,
                              for (final a in _ciqpAgencies.values) ...[
                                a.docController,
                                a.validController,
                                a.notesController,
                              ],
                            ]),
                            builder: (context, _) {
                              final canSaveDraft =
                                  !_isSubmitting && _hasUnsavedChanges;
                              return SizedBox(
                                height: 46,
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: canSaveDraft ? _saveDraft : null,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: canSaveDraft
                                        ? const Color(0xFF334155)
                                        : const Color(0xFF94A3B8),
                                    side: BorderSide(
                                      color: canSaveDraft
                                          ? const Color(0xFFE2E8F0)
                                          : const Color(0xFFF1F5F9),
                                      width: 1,
                                    ),
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    'Simpan Draft',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: canSaveDraft
                                          ? const Color(0xFF334155)
                                          : const Color(0xFF94A3B8),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
              ),
            ),
    );
  }

  Widget _buildGradientPillButton({
    required String label,
    VoidCallback? onTap,
    bool isLoading = false,
  }) => ReportGradientPillButton(
    label: label,
    onTap: onTap,
    isLoading: isLoading,
  );

  // Tab switcher removed: Data & Photo Documentation are now shown in one unified scroll view.

  Widget _buildDataAndNotesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTaskSpecificFields(),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Catatan',
              style: AppTypography.titleSmall.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF334155),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _notesController,
              builder: (_, val, __) => Text(
                '${val.text.length}/300',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _notesController,
          readOnly: widget.isReadOnly,
          enabled: !widget.isReadOnly,
          maxLines: 4,
          maxLength: 300,
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textPrimary,
            fontSize: 13.5,
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: 'Tambahkan catatan...',
            hintStyle: AppTypography.bodySmall.copyWith(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFF1F5F9), width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSlotPhotoCard({
    required String slotKey,
    required String title,
    required String subtitle,
    bool isMandatory = true,
  }) {
    return ReportSlotPhotoCard(
      title: title,
      photoPaths: _slotPhotos[slotKey] ?? const <String>[],
      isMandatory: isMandatory,
      isReadOnly: widget.isReadOnly,
      onAddTap: () => _pickSlotPhoto(slotKey, title),
      onRemoveAt: (i) {
        setState(() {
          final list = _slotPhotos[slotKey];
          if (list != null && i < list.length) {
            list.removeAt(i);
            if (list.isEmpty) {
              _slotPhotos.remove(slotKey);
            }
          }
        });
      },
    );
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
            item.marksNumber == _selectedPackingListItem ||
            item.id == _selectedPackingListItem) {
          return item;
        }
      }
    }
    return items.first;
  }

  Widget _buildMultiCargoList({required bool isSite}) {
    final packingAsync = ref.watch(
      packingListItemsProvider(widget.sessionId ?? 'session-demo'),
    );
    final progress = ref
        .watch(
          checkpointPackingListProgressProvider((
            sessionId: widget.sessionId ?? '',
            checkpointId: widget.checkpointId ?? '',
          )),
        )
        .valueOrNull;

    return packingAsync.when(
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        final manifest = isSite
            ? progress?.manifestForMovement(widget.movementId)
            : null;
        if (_multiCargoRows.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _multiCargoRows.isEmpty) {
              PackingListItem defaultFirst = items.first;
              if (manifest != null && manifest.isNotEmpty) {
                final manifestFirst = items
                    .where(
                      (it) =>
                          (manifest[it.id]?.remainingQuantity ?? 0) > 0.0001,
                    )
                    .firstOrNull;
                if (manifestFirst != null) {
                  defaultFirst = manifestFirst;
                }
              }
              setState(() {
                _multiCargoRows.add(MultiCargoRow(itemKey: defaultFirst.id));
              });
            }
          });
          return const SizedBox.shrink();
        }

        String fmt(double v) =>
            v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFieldLabel(
              isSite
                  ? 'Barang Diterima dari Packing List'
                  : 'Item Cargo dari Packing List',
            ),
            const SizedBox(height: 8),
            ..._multiCargoRows.asMap().entries.map((entry) {
              final idx = entry.key;
              final row = entry.value;
              final matchedItem =
                  items
                      .where(
                        (it) =>
                            it.id == row.itemKey ||
                            it.label == row.itemKey ||
                            it.rawName == row.itemKey,
                      )
                      .firstOrNull ??
                  items.first;
              if (row.itemKey != matchedItem.id) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    setState(() => row.itemKey = matchedItem.id);
                  }
                });
              }

              final progItem = progress?.items
                  .where(
                    (i) =>
                        i.id == matchedItem.id ||
                        i.itemName == matchedItem.rawName,
                  )
                  .firstOrNull;
              final unit = matchedItem.unit;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.borderMd,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Item #${idx + 1}',
                            style: AppTypography.labelSmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (_multiCargoRows.length > 1 && !widget.isReadOnly)
                          InkWell(
                            onTap: () {
                              setState(() {
                                final removed = _multiCargoRows.removeAt(idx);
                                removed.dispose();
                              });
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SearchablePackingListPicker(
                      items: items
                          .where(
                            (it) =>
                                it.id == matchedItem.id ||
                                !_multiCargoRows.any(
                                  (other) =>
                                      !identical(other, row) &&
                                      (other.itemKey == it.id ||
                                          other.itemKey == it.label ||
                                          other.itemKey == it.rawName),
                                ),
                          )
                          .toList(),
                      selectedItem: matchedItem,
                      readOnly: widget.isReadOnly,
                      trailingTextBuilder: (it) {
                        final itemProg = progress?.items
                            .where(
                              (i) => i.id == it.id || i.itemName == it.rawName,
                            )
                            .firstOrNull;
                        if (itemProg != null) {
                          return 'Sisa ${fmt(itemProg.remainingQuantity)} ${it.unit}';
                        }
                        return '${fmt(it.quantity)} ${it.unit}';
                      },
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            row.itemKey = val.id;
                            row.prevSavedQty = 0.0;
                          });
                        }
                      },
                    ),
                    if (progItem != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Target: ${fmt(progItem.totalQuantity)} $unit',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '${isSite ? "Diterima" : "Dimuat"}: ${fmt(progItem.doneQuantity)} $unit',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            'Sisa: ${fmt(progItem.remainingQuantity)} $unit',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: progItem.remainingQuantity <= 0
                                  ? AppColors.statusSuccess
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    _buildTextField(
                      controller: row.qtyController,
                      hint: matchedItem.isBulk ? 'Contoh: 25.50' : 'Contoh: 1',
                      suffixText: unit,
                      keyboardType: matchedItem.isBulk
                          ? const TextInputType.numberWithOptions(decimal: true)
                          : TextInputType.number,
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: row.qtyController,
                      builder: (context, val, _) {
                        if (val.text.trim().isEmpty) {
                          return const SizedBox.shrink();
                        }
                        final err = _validateSingleCargoRow(row);
                        if (err != null) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              err,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.statusErrorDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              );
            }),
            if (!widget.isReadOnly && _multiCargoRows.length < items.length)
              SizedBox(
                width: double.infinity,
                height: 42,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final usedIds = _multiCargoRows
                        .map((r) => r.itemKey)
                        .whereType<String>()
                        .toSet();
                    final remainingItems = items
                        .where((it) => !usedIds.contains(it.id))
                        .toList();
                    if (remainingItems.isEmpty) return;

                    final preferredItemIds = manifest?.entries
                        .where(
                          (e) =>
                              e.value.remainingQuantity > 0.0001 &&
                              !usedIds.contains(e.key),
                        )
                        .map((e) => e.key)
                        .toSet();

                    final picked = await showPackingListMultiSelectSheet(
                      context,
                      items: remainingItems,
                      maxQuantityFor: (it) {
                        final itemProg = progress?.items
                            .where(
                              (i) => i.id == it.id || i.itemName == it.rawName,
                            )
                            .firstOrNull;
                        final rem = itemProg?.remainingQuantity ?? it.quantity;
                        return rem > 0 ? rem : it.quantity;
                      },
                      preferredItemIds:
                          (preferredItemIds != null &&
                              preferredItemIds.isNotEmpty)
                          ? preferredItemIds
                          : null,
                      preferredTabLabel: 'Muatan Truk Ini',
                      preferredMaxQuantityFor: manifest == null
                          ? null
                          : (it) {
                              final mEntry = manifest[it.id];
                              if (mEntry != null &&
                                  mEntry.remainingQuantity > 0.0001) {
                                return mEntry.remainingQuantity;
                              }
                              return it.quantity;
                            },
                      title: 'Pilih Barang Packing List',
                      submitPrefix: 'Tambahkan',
                    );
                    if (picked == null || picked.isEmpty || !mounted) return;

                    setState(() {
                      for (final entry in picked) {
                        _multiCargoRows.add(
                          MultiCargoRow(
                            itemKey: entry.item.id,
                            initialQty: fmt(entry.quantity),
                          ),
                        );
                      }
                    });
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Tambah Item Packing List'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.4),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.borderMd,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
      loading: () => _buildLoadingField('Memuat daftar packing list...'),
      error: (_, __) => const SizedBox.shrink(),
    );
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

        final currentItem =
            items
                .where(
                  (i) =>
                      i.label == _selectedPackingListItem ||
                      i.rawName == _selectedPackingListItem ||
                      i.marksNumber == _selectedPackingListItem ||
                      i.id == _selectedPackingListItem,
                )
                .firstOrNull ??
            items.first;

        if (_selectedPackingListItem != currentItem.label) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() => _selectedPackingListItem = currentItem.label);
            }
          });
        }

        return SearchablePackingListPicker(
          items: items,
          selectedItem: currentItem,
          readOnly: widget.isReadOnly,
          onChanged: (val) {
            if (val != null) {
              setState(() => _selectedPackingListItem = val.label);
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

  String _formatCleanLabel(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return trimmed;
    final hasLower = trimmed.contains(RegExp(r'[a-z]'));
    if (hasLower) return trimmed;
    const acronyms = {
      'CIQP',
      'STS',
      'LCT',
      'MV',
      'POD',
      'SIM',
      'STNK',
      'OCC',
      'GPS',
    };
    return trimmed
        .split(RegExp(r'\s+'))
        .map((word) {
          final clean = word.replaceAll(RegExp(r'[^A-Z0-9]'), '');
          if (acronyms.contains(clean)) return word;
          if (word.length <= 1) return word.toLowerCase();
          return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
        })
        .join(' ');
  }

  Widget _buildDischargeLogsSection({
    required double allocatedQty,
    required String unit,
    required String label,
  }) {
    final hasServerLogs =
        (widget.sessionId != null && widget.checkpointId != null)
        ? (ref
                  .watch(
                    onlineDischargeProgressLogsProvider((
                      sessionId: widget.sessionId!,
                      checkpointId: widget.checkpointId!,
                      movementId: widget.movementId,
                    )),
                  )
                  .valueOrNull
                  ?.isNotEmpty ??
              false)
        : false;
    final showLogs = _showDischargeLogs || hasServerLogs;
    final currentInputQty =
        double.tryParse(_textController1.text.replaceAll(',', '').trim()) ??
        0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _showDischargeLogs = !showLogs),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: showLogs
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: showLogs,
                    onChanged: (val) =>
                        setState(() => _showDischargeLogs = val ?? false),
                    activeColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catat Bongkar Bertahap (Opsional)',
                        style: AppTypography.titleSmall.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Centang jika pembongkaran dilakukan bertahap berkali-kali',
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
          ),
        ),
        if (showLogs) ...[
          const SizedBox(height: AppSpacing.md),
          _buildFieldLabel(label),
          const SizedBox(height: 4),
          if (_stepSeq == 1 || _stepSeq == 2)
            DischargeSessionManagerWidget(
              sessionId: widget.sessionId ?? 'session-demo',
              checkpointId: widget.checkpointId ?? 'checkpoint-demo',
              movementId: widget.movementId,
              allocatedQuantity: allocatedQty,
              photoFieldKey: _stepSeq == 2
                  ? 'foto_discharge_port'
                  : 'foto_progress_bongkar',
              unit: unit,
              enabled: !widget.isReadOnly,
            )
          else
            DischargeProgressLoggerWidget(
              sessionId: widget.sessionId ?? 'session-demo',
              checkpointId: widget.checkpointId ?? 'checkpoint-demo',
              movementId: widget.movementId,
              allocatedQuantity: allocatedQty,
              unit: unit,
              enabled: !widget.isReadOnly,
              initialReportedQuantity: currentInputQty,
            ),
        ],
      ],
    );
  }

  Widget _buildFieldLabel(String label, {bool isRequired = false}) =>
      ReportFieldLabel(label: _formatCleanLabel(label), isRequired: isRequired);

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    IconData? suffixIcon,
    String? suffixText,
    TextInputType? keyboardType,
  }) => ReportTextField(
    controller: controller,
    hint: hint,
    readOnly: widget.isReadOnly,
    suffixIcon: suffixIcon,
    suffixText: suffixText,
    keyboardType: keyboardType,
  );

  Widget _buildOptionPill({
    required String label,
    required bool isSelected,
    required ValueChanged<bool>? onSelected,
    bool fullWidth = false,
  }) => ReportOptionPill(
    label: label,
    isSelected: isSelected,
    onSelected: onSelected,
    fullWidth: fullWidth,
  );

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) => ReportDropdownField(
    value: value,
    items: items,
    onChanged: onChanged,
    isReadOnly: widget.isReadOnly,
  );

  Future<void> _pickDateTimeForController(
    TextEditingController controller,
  ) async {
    final now = DateTime.now();
    final parsed = DateTime.tryParse(
      controller.text.trim().replaceFirst(' ', 'T'),
    );
    final initial = parsed ?? now;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted) return;

    final time = pickedTime ?? TimeOfDay.fromDateTime(initial);
    final dt = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      time.hour,
      time.minute,
    );
    final yyyy = dt.year.toString().padLeft(4, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    setState(() {
      controller.text = '$yyyy-$mm-$dd $hh:$min:00';
    });
  }

  Widget _buildSiteRecipientField() {
    const manualKey = '__MANUAL_RECIPIENT__';
    final sessionId = widget.sessionId;
    final detailAsync = (sessionId != null && sessionId.isNotEmpty)
        ? ref.watch(assignmentDetailProvider(sessionId))
        : null;
    final currentUserName = ref.watch(currentUserProvider)?.name.trim() ?? '';

    final picNames = <String>[];
    final activities = detailAsync?.valueOrNull?.activities ?? const [];
    for (final act in activities) {
      final matchesChk =
          (widget.checkpointId != null &&
              (act.checkpointId == widget.checkpointId ||
                  act.id == widget.checkpointId)) ||
          (widget.sequence != null &&
              act.checkpointSequence == widget.sequence);
      if (matchesChk && act.assignedPicNames != null) {
        for (final name in act.assignedPicNames!.values) {
          final clean = name.trim();
          if (clean.isNotEmpty && !picNames.contains(clean)) {
            picNames.add(clean);
          }
        }
      }
    }
    if (picNames.isEmpty && currentUserName.isNotEmpty) {
      picNames.add(currentUserName);
    }

    if (picNames.isEmpty) {
      return _buildTextField(
        controller: _recipientController,
        hint: 'Nama lengkap PIC penerima site...',
        suffixIcon: AppIcons.badge,
      );
    }

    if (_recipientController.text.trim().isEmpty) {
      final defaultName =
          (currentUserName.isNotEmpty && picNames.contains(currentUserName))
          ? currentUserName
          : picNames.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _recipientController.text.trim().isEmpty) {
          setState(() => _recipientController.text = defaultName);
        }
      });
    }

    if (picNames.length == 1) {
      return _buildTextField(
        controller: _recipientController,
        hint: 'Nama lengkap PIC penerima site...',
        suffixIcon: AppIcons.badge,
      );
    }

    final currentText = _recipientController.text.trim();
    final isCustom = currentText.isNotEmpty && !picNames.contains(currentText);
    final selectedVal = isCustom
        ? manualKey
        : (picNames.contains(currentText) ? currentText : picNames.first);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          value: selectedVal,
          isExpanded: true,
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
          items: [
            ...picNames.map(
              (name) => DropdownMenuItem<String>(
                value: name,
                child: Text(name, style: const TextStyle(fontSize: 13)),
              ),
            ),
            const DropdownMenuItem<String>(
              value: manualKey,
              child: Text(
                'Lainnya (Input Manual)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          onChanged: widget.isReadOnly
              ? null
              : (val) {
                  if (val == null) return;
                  setState(() {
                    if (val == manualKey) {
                      if (picNames.contains(_recipientController.text.trim())) {
                        _recipientController.clear();
                      }
                    } else {
                      _recipientController.text = val;
                    }
                  });
                },
        ),
        if (selectedVal == manualKey) ...[
          const SizedBox(height: 10),
          _buildTextField(
            controller: _recipientController,
            hint: 'Masukkan nama penerima site...',
            suffixIcon: AppIcons.badge,
          ),
        ],
      ],
    );
  }

  Widget _buildBerthDropdown() {
    const manualOption = 'Lainnya (Input Manual)';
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
        if (!berthNames.contains(manualOption)) {
          berthNames.add(manualOption);
        }
        final isCustomSaved =
            _selectedDropdown.isNotEmpty &&
            !berthNames.contains(_selectedDropdown);
        final currentVal = isCustomSaved
            ? manualOption
            : (berthNames.contains(_selectedDropdown)
                  ? _selectedDropdown
                  : berthNames.first);
        if (isCustomSaved) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _textController1.text = _selectedDropdown;
                _selectedDropdown = manualOption;
              });
            }
          });
        } else if (_selectedDropdown != currentVal) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selectedDropdown = currentVal);
          });
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDropdown(
              value: currentVal,
              items: berthNames,
              onChanged: (val) {
                if (val != null) setState(() => _selectedDropdown = val);
              },
            ),
            if (currentVal == manualOption) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _textController1,
                readOnly: widget.isReadOnly,
                decoration: InputDecoration(
                  hintText: 'Masukkan nama dermaga Pelindo...',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: AppRadius.borderMd,
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadius.borderMd,
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ],
          ],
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
    const manualOption = 'Lainnya (Input Manual)';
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
        if (!locNames.contains(manualOption)) {
          locNames.add(manualOption);
        }
        final isCustomSaved =
            _selectedDropdown.isNotEmpty &&
            !locNames.contains(_selectedDropdown);
        final currentVal = isCustomSaved
            ? manualOption
            : (locNames.contains(_selectedDropdown)
                  ? _selectedDropdown
                  : locNames.first);
        if (isCustomSaved) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _textController1.text = _selectedDropdown;
                _selectedDropdown = manualOption;
              });
            }
          });
        } else if (_selectedDropdown != currentVal) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selectedDropdown = currentVal);
          });
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDropdown(
              value: currentVal,
              items: locNames,
              onChanged: (val) {
                if (val != null) setState(() => _selectedDropdown = val);
              },
            ),
            if (currentVal == manualOption) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _textController1,
                readOnly: widget.isReadOnly,
                decoration: InputDecoration(
                  hintText: 'Masukkan nama lokasi storage...',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: AppRadius.borderMd,
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadius.borderMd,
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ],
          ],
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
    const manualPlateKey = '__MANUAL_TRUCK__';
    final trucksAsync = ref.watch(masterTrucksProvider);
    return trucksAsync.when(
      data: (trucks) {
        final plates = trucks.map((t) => t.licensePlate.trim()).toList();
        final currentPlate = _textController1.text.trim();
        final isCustom =
            currentPlate.isNotEmpty && !plates.contains(currentPlate);
        final selectedVal = isCustom
            ? manualPlateKey
            : (plates.contains(currentPlate) ? currentPlate : null);

        final items = <DropdownMenuItem<String>>[
          ...trucks.map((t) {
            final label =
                '${t.licensePlate}${t.brandModel != null ? ' · ${t.brandModel}' : ''}';
            return DropdownMenuItem<String>(
              value: t.licensePlate.trim(),
              child: Text(label, style: const TextStyle(fontSize: 13)),
            );
          }),
          const DropdownMenuItem<String>(
            value: manualPlateKey,
            child: Text(
              'Lainnya (Input Manual)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              value: selectedVal,
              isExpanded: true,
              dropdownColor: Colors.white,
              borderRadius: BorderRadius.circular(12),
              hint: const Text(
                'Pilih plat nomor truk...',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
              items: items,
              onChanged: widget.isReadOnly
                  ? null
                  : (val) {
                      if (val == null) return;
                      setState(() {
                        if (val == manualPlateKey) {
                          if (plates.contains(_textController1.text.trim())) {
                            _textController1.clear();
                          }
                        } else {
                          _textController1.text = val;
                        }
                      });
                    },
            ),
            if (selectedVal == manualPlateKey ||
                (currentPlate.isEmpty && trucks.isEmpty)) ...[
              const SizedBox(height: 10),
              _buildTextField(
                controller: _textController1,
                hint: 'Masukkan nomor polisi (contoh: B 9123 UXT)',
              ),
            ],
          ],
        );
      },
      loading: () => _buildLoadingField('Memuat daftar truk...'),
      error: (_, __) => _buildTextField(
        controller: _textController1,
        hint: 'Nomor Polisi (contoh: B 9123 UXT)',
      ),
    );
  }

  Future<void> _showEquipmentPickerSheet() async {
    final isPort = _currentTask.code == 'persiapan_port';
    final baseOptions = isPort
        ? const ['Crane', 'Sling', 'Hook', 'Forklift', 'Shackle', 'Spreader']
        : const [
            'Forklift',
            'Sling (tali baja)',
            'Hook',
            'Fender',
            'Crane',
            'Shackle',
            'Spreader',
          ];
    const units = [
      'Equipment (LCT/STS)',
      'PBM (angkut pekerja)',
      'Mother Vessel',
      'Tongkang',
      'Mother Vessel Siap',
      'Tongkang Siap',
      'Tim PBM Siap',
    ];
    final customOptions = _selectedEquipments
        .where((e) => !units.contains(e) && !baseOptions.contains(e))
        .toList();
    final options = [...baseOptions, ...customOptions];
    final otherController = TextEditingController();
    bool showOtherInput = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  16 + MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPort ? 'Pilih Equipment Port' : 'Pilih Equipment STS',
                      style: AppTypography.titleSmall.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(ctx).size.height * 0.45,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ...options.map((eq) {
                              final checked = _selectedEquipments.contains(eq);
                              return CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(eq),
                                value: checked,
                                onChanged: (val) {
                                  setState(() {
                                    if (val == true) {
                                      if (!_selectedEquipments.contains(eq)) {
                                        _selectedEquipments.add(eq);
                                      }
                                    } else {
                                      _selectedEquipments.remove(eq);
                                    }
                                  });
                                  setModalState(() {});
                                },
                              );
                            }),
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.add_circle_outline_rounded,
                                color: AppColors.primary,
                              ),
                              title: Text(
                                'Lainnya (Other)',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onTap: () {
                                setModalState(() {
                                  showOtherInput = !showOtherInput;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (showOtherInput)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: otherController,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  hintText: 'Nama alat lainnya...',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                              ),
                              onPressed: () {
                                final val = otherController.text.trim();
                                if (val.isEmpty) return;
                                setState(() {
                                  if (!options.contains(val)) {
                                    options.add(val);
                                  }
                                  if (!_selectedEquipments.contains(val)) {
                                    _selectedEquipments.add(val);
                                  }
                                });
                                otherController.clear();
                                setModalState(() {
                                  showOtherInput = false;
                                });
                              },
                              child: const Text('Tambah'),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Selesai'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    otherController.dispose();
  }

  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  Widget _buildLoadingField(String text) => ReportLoadingField(text: text);
}
