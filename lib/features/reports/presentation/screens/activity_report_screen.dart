import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../../shared/widgets/gtd_card.dart';
import '../../../../shared/widgets/gtd_error_state.dart';
import '../../../../shared/widgets/gtd_loading.dart';
import '../../../../shared/widgets/gtd_text_field.dart';
import '../../domain/entities/activity_report.dart';
import '../../domain/entities/template_snapshot.dart';
import '../providers/report_providers.dart';
import '../widgets/discharge_progress_logger_widget.dart';
import '../widgets/event_toggle_field_widget.dart';
import '../widgets/searchable_packing_list_picker.dart';
import '../../../assignments/presentation/providers/assignment_providers.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
import '../../../master_data/presentation/providers/master_data_providers.dart';

/// Data class holding state for an individual armada/vehicle entry
class ArmadaFormEntry {
  ArmadaFormEntry({
    required this.id,
    required this.name,
    Map<String, TextEditingController>? controllers,
    Map<String, String>? photoMap,
  }) : controllers = controllers ?? {},
       photoMap = photoMap ?? {};

  final String id;
  String name;
  final Map<String, TextEditingController> controllers;
  final Map<String, String> photoMap; // slotKey -> photoPath / URL

  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
  }
}

/// Fallback demo image for emulator camera simulation
const String kDemoCargoPhotoUrl =
    'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?auto=format&fit=crop&w=800&q=80';

/// Legacy Activity Report Form Screen ("Laporan Aktivitas").
/// @deprecated This monolithic screen is deprecated in favor of the canonical modular
/// ReportTaskFormScreen accessed via MovementDetailScreen.
@deprecated
class ActivityReportScreen extends ConsumerStatefulWidget {
  const ActivityReportScreen({
    super.key,
    required this.assignmentId,
    required this.activityId,
  });

  final String assignmentId;
  final String activityId;

  @override
  ConsumerState<ActivityReportScreen> createState() =>
      _ActivityReportScreenState();
}

class _ActivityReportScreenState extends ConsumerState<ActivityReportScreen> {
  final _notesController = TextEditingController();
  final List<ArmadaFormEntry> _armadaEntries = [];
  final ImagePicker _imagePicker = ImagePicker();
  int _currentStageSeq = 1;

  static bool _isEventToggle(String fieldKey, String fieldType) {
    if (fieldType.toLowerCase() == 'event_toggle') return true;
    final lower = fieldKey.toLowerCase();
    return [
      'anchorage_arrival',
      'mother_vessel_arrival',
      'pbm_onboard',
      'berthing_confirmed',
      'cast_off_confirmed',
      'laporan_sandar_confirmed',
      'truck_departure',
      'site_arrival',
    ].contains(lower);
  }

  @override
  void dispose() {
    _notesController.dispose();
    for (final entry in _armadaEntries) {
      entry.dispose();
    }
    super.dispose();
  }

  void _initArmadaDefault(
    TemplateSnapshot? template,
    String activityTitle,
    Map<String, dynamic> existingValues,
    List<ReportPhotoEntity> existingPhotos,
  ) {
    if (_armadaEntries.isNotEmpty) return;

    final lower = activityTitle.toLowerCase();
    int stageSeq = 1;
    if (lower.contains('1') ||
        lower.contains('sts') ||
        lower.contains('tongkang')) {
      stageSeq = 1;
    } else if (lower.contains('2') ||
        lower.contains('sandar') ||
        lower.contains('pelindo') ||
        lower.contains('pelabuhan')) {
      stageSeq = 2;
    } else if (lower.contains('3') ||
        lower.contains('truck') ||
        lower.contains('truk') ||
        lower.contains('darat')) {
      stageSeq = 3;
    } else if (lower.contains('4') ||
        lower.contains('pod') ||
        lower.contains('site') ||
        lower.contains('terima')) {
      stageSeq = 4;
    }

    _currentStageSeq = stageSeq;

    final isTruckStage = stageSeq == 3 || stageSeq == 4;

    final defaultArmadaName =
        activityTitle.isNotEmpty &&
            !activityTitle.toLowerCase().contains('laporan') &&
            !activityTitle.toLowerCase().contains('tahap')
        ? activityTitle
        : (isTruckStage ? 'Truk 1' : 'Tongkang 1');

    final entry = ArmadaFormEntry(id: 'armada-1', name: defaultArmadaName);

    var resolvedFields = template?.fields ?? [];
    if (resolvedFields.isEmpty) {
      final fallbackTpl = _fallbackTemplate(stageSeq);
      resolvedFields = fallbackTpl.fields;
    }

    for (final f in resolvedFields) {
      final key = f.fieldKey.isNotEmpty
          ? f.fieldKey
          : f.label.toLowerCase().replaceAll(RegExp(r'\s+'), '_');
      final ctrl = TextEditingController();
      if (existingValues.containsKey(key)) {
        ctrl.text = existingValues[key]?.toString() ?? '';
      }
      entry.controllers[key] = ctrl;
    }

    for (final p in existingPhotos) {
      final photoPath = p.localFilePath ?? p.remoteUrl;
      if (photoPath != null && photoPath.isNotEmpty && p.fieldKey.isNotEmpty) {
        entry.photoMap[p.fieldKey] = photoPath;
      }
    }

    _armadaEntries.add(entry);
  }

  Future<void> _handlePhotoSlotTap(
    ArmadaFormEntry entry,
    String slotKey,
    String slotLabel,
  ) async {
    // Show bottom sheet to choose Camera or Gallery
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ambil Foto Bukti',
                          style: AppTypography.headlineMedium.copyWith(
                            color: const Color(0xFF06283A),
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          slotLabel,
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      AppIcons.close,
                      size: AppIconSize.action,
                      color: Color(0xFF64748B),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.borderMd,
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF06283A).withValues(alpha: 0.1),
                    borderRadius: AppRadius.borderMd,
                  ),
                  child: const Icon(AppIcons.camera, color: Color(0xFF06283A)),
                ),
                title: const Text(
                  'Buka Kamera',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Color(0xFF06283A),
                  ),
                ),
                subtitle: const Text(
                  'Ambil foto langsung melalui kamera HP',
                  style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.borderMd,
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6C343).withValues(alpha: 0.2),
                    borderRadius: AppRadius.borderMd,
                  ),
                  child: const Icon(AppIcons.gallery, color: Color(0xFFB45309)),
                ),
                title: const Text(
                  'Pilih dari Galeri',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Color(0xFF06283A),
                  ),
                ),
                subtitle: const Text(
                  'Gunakan foto yang tersimpan di galeri HP',
                  style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;

    try {
      final pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (pickedFile != null) {
        setState(() {
          entry.photoMap[slotKey] = pickedFile.path;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Foto "$slotLabel" berhasil disimpan'),
              duration: const Duration(seconds: 1),
              backgroundColor: AppColors.primary,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              source == ImageSource.camera
                  ? 'Kamera tidak tersedia pada perangkat atau simulator ini. Silakan pilih foto dari Galeri.'
                  : 'Gagal memilih foto "$slotLabel": $e',
            ),
            duration: const Duration(seconds: 3),
            backgroundColor: AppColors.statusError,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _submitReport(ActivityReport draft) async {
    FocusScope.of(context).unfocus();

    // Collect all field values & photos from all armada entries
    final allFieldValues = <String, dynamic>{};
    final allPhotoPaths = <String>[];

    for (int i = 0; i < _armadaEntries.length; i++) {
      final entry = _armadaEntries[i];
      for (final kv in entry.controllers.entries) {
        final key = _armadaEntries.length > 1
            ? '${kv.key}_armada_${i + 1}'
            : kv.key;
        allFieldValues[key] = kv.value.text.trim();
      }
      allPhotoPaths.addAll(entry.photoMap.values);
    }

    // Step 4 Validation: POD photo & recipient check
    if (_currentStageSeq == 4) {
      final recipient =
          allFieldValues['nama_penerima_site'] ??
          allFieldValues['nama_penerima'] ??
          allFieldValues.entries
              .firstWhere(
                (e) => e.key.toLowerCase().contains('penerima'),
                orElse: () => const MapEntry('', ''),
              )
              .value;

      if (recipient == null || recipient.toString().trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nama penerima di lokasi site wajib diisi.'),
            backgroundColor: AppColors.statusError,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final hasPodPhoto = _armadaEntries.any(
        (e) => e.photoMap.keys.any((k) {
          final lk = k.toLowerCase();
          return lk.contains('pod') ||
              lk.contains('surat_jalan') ||
              lk.contains('ttd_cap');
        }),
      );

      if (!hasPodPhoto) {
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

    final lat = draft.latitude;
    final lng = draft.longitude;

    final reportToSubmit = draft.copyWith(
      photoPaths: allPhotoPaths.isNotEmpty
          ? allPhotoPaths
          : [kDemoCargoPhotoUrl],
      notes: _notesController.text.trim(),
      fieldValues: allFieldValues,
      latitude: lat,
      longitude: lng,
      status: 'submitted',
    );

    final success = await ref
        .read(reportSubmissionNotifierProvider.notifier)
        .submitReport(reportToSubmit);

    if (success && mounted) {
      ref.invalidate(
        reportDraftProvider((
          assignmentId: widget.assignmentId,
          activityId: widget.activityId,
        )),
      );
      ref.invalidate(assignmentDetailProvider(widget.assignmentId));
      ref.invalidate(assignmentListProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(recentActivitiesProvider);
      context.go(
        '/assignments/${widget.assignmentId}/report/${widget.activityId}/success',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final draftAsync = ref.watch(
      reportDraftProvider((
        assignmentId: widget.assignmentId,
        activityId: widget.activityId,
      )),
    );
    final submissionState = ref.watch(reportSubmissionNotifierProvider);
    final isSubmitting = submissionState.isLoading;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF06283A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(AppIcons.arrowBack, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Laporan Aktivitas',
          style: AppTypography.headlineMedium.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: draftAsync.when(
          data: (draft) {
            final template = draft.templateSnapshot;

            // Initialize 1 default armada on first load
            _initArmadaDefault(
              template,
              draft.activityTitle,
              draft.fieldValues,
              draft.photos,
            );

            return SingleChildScrollView(
              padding: AppSpacing.paddingMd,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Assignment Header Info Card
                  GtdCard(
                    color: Colors.white,
                    borderColor: const Color(0xFFE2E8F0),
                    padding: AppSpacing.paddingMd,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                draft.assignmentNumber,
                                style: AppTypography.headlineMedium.copyWith(
                                  color: const Color(0xFF06283A),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFF6C343,
                                ).withValues(alpha: 0.2),
                                borderRadius: AppRadius.borderPill,
                              ),
                              child: Text(
                                draft.activityTitle,
                                style: AppTypography.labelSmall.copyWith(
                                  color: const Color(0xFF06283A),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (template != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            template.templateName,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Submission Error Banner if any
                  if (submissionState.hasError) ...[
                    GtdCard(
                      color: AppColors.statusError.withValues(alpha: 0.1),
                      borderColor: AppColors.statusError.withValues(alpha: 0.3),
                      padding: AppSpacing.paddingMd,
                      child: Text(
                        submissionState.error.toString(),
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.statusError,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // Render Armada Form Card with Fields & Photo Rectangle Slots
                  if (_armadaEntries.isNotEmpty)
                    _buildArmadaCard(
                      index: 0,
                      entry: _armadaEntries.first,
                      template: template,
                      isSubmitting: isSubmitting,
                    ),

                  const SizedBox(height: AppSpacing.md),

                  // General Notes & Timestamp Section
                  GtdCard(
                    color: Colors.white,
                    borderColor: const Color(0xFFE2E8F0),
                    padding: AppSpacing.paddingMd,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CATATAN OPERASIONAL',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            fontSize: 10.5,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        GtdTextField(
                          key: const ValueKey('notes_field'),
                          hint: 'Masukkan catatan tambahan operasional...',
                          controller: _notesController,
                          maxLines: 3,
                          enabled: !isSubmitting,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Primary Submit Button
                  GtdButton(
                    label: 'KIRIM LAPORAN',
                    isLoading: isSubmitting,
                    onPressed: isSubmitting ? null : () => _submitReport(draft),
                  ),

                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            );
          },
          loading: () => const Center(
            child: GtdLoading(message: 'Memuat form laporan...'),
          ),
          error: (err, stack) => Padding(
            padding: AppSpacing.paddingLg,
            child: GtdErrorState(
              title: 'Gagal Memuat Form',
              message: err.toString(),
              onRetry: () => ref.invalidate(
                reportDraftProvider((
                  assignmentId: widget.assignmentId,
                  activityId: widget.activityId,
                )),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildArmadaCard({
    required int index,
    required ArmadaFormEntry entry,
    required TemplateSnapshot? template,
    required bool isSubmitting,
  }) {
    var fields = template?.fields ?? [];
    var photoSlots = template?.photoSlots ?? [];

    if (fields.isEmpty && photoSlots.isEmpty) {
      final lower = entry.name.toLowerCase();
      int stageSeq = 1;
      if (lower.contains('1') ||
          lower.contains('sts') ||
          lower.contains('tongkang')) {
        stageSeq = 1;
      } else if (lower.contains('2') ||
          lower.contains('sandar') ||
          lower.contains('pelindo') ||
          lower.contains('pelabuhan')) {
        stageSeq = 2;
      } else if (lower.contains('3') ||
          lower.contains('truck') ||
          lower.contains('truk') ||
          lower.contains('darat')) {
        stageSeq = 3;
      } else if (lower.contains('4') ||
          lower.contains('pod') ||
          lower.contains('site') ||
          lower.contains('terima')) {
        stageSeq = 4;
      }
      final fallbackTpl = _fallbackTemplate(stageSeq);
      fields = fallbackTpl.fields;
      photoSlots = fallbackTpl.photoSlots;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Armada Header Bar
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 12,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF06283A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      entry.name,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF06283A),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF06283A).withValues(alpha: 0.08),
                    borderRadius: AppRadius.borderPill,
                  ),
                  child: Text(
                    '${fields.length} Field • ${photoSlots.length} Foto',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF06283A),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: AppSpacing.paddingMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Step 1 & 2: Repeated Discharge Progress Logger
                if (_currentStageSeq == 1 || _currentStageSeq == 2) ...[
                  DischargeProgressLoggerWidget(
                    key: ValueKey('discharge_logger_${entry.id}'),
                    sessionId: widget.assignmentId,
                    checkpointId: widget.activityId,
                    movementId: entry.id.isNotEmpty
                        ? entry.id
                        : widget.activityId,
                    allocatedQuantity: 1000.0,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],

                // Form Fields for this Armada
                if (fields.isNotEmpty) ...[
                  Text(
                    'DATA FORM ISIAN',
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.5,
                      fontSize: 10.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...fields.map((f) {
                    final fieldKey = f.fieldKey.isNotEmpty
                        ? f.fieldKey
                        : f.label.toLowerCase().replaceAll(RegExp(r'\s+'), '_');

                    if (!entry.controllers.containsKey(fieldKey)) {
                      entry.controllers[fieldKey] = TextEditingController();
                    }
                    final controller = entry.controllers[fieldKey]!;

                    // Handle Event Toggle Field Type (GPS Coordinates & Timestamp)
                    if (_isEventToggle(fieldKey, f.fieldType)) {
                      return Padding(
                        key: ValueKey('field_container_${entry.id}_$fieldKey'),
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: EventToggleFieldWidget(
                          key: ValueKey('event_toggle_${entry.id}_$fieldKey'),
                          fieldKey: fieldKey,
                          label: f.label,
                          initialValue: controller.text,
                          enabled: !isSubmitting,
                          onChanged: (mapVal) {
                            setState(() {
                              controller.text = jsonEncode(mapVal);
                            });
                          },
                        ),
                      );
                    }

                    // Handle Dropdown / Select Field Type
                    if (f.fieldType.toLowerCase() == 'select' ||
                        f.fieldType.toLowerCase() == 'dropdown') {
                      var options =
                          f.options ??
                          ['CLEARED', 'IN_PROGRESS', 'PENDING', 'REJECTED'];

                      if (fieldKey == 'packing_list_item') {
                        final packingAsync = ref.watch(
                          packingListItemsProvider(widget.assignmentId),
                        );
                        final items = packingAsync.valueOrNull;
                        if (items != null && items.isNotEmpty) {
                          final matched = items
                              .where(
                                (i) =>
                                    i.label == controller.text ||
                                    i.rawName == controller.text ||
                                    i.marksNumber == controller.text ||
                                    i.id == controller.text,
                              )
                              .firstOrNull;
                          return Padding(
                            key: ValueKey(
                              'field_container_${entry.id}_$fieldKey',
                            ),
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${f.label} *',
                                  style: AppTypography.labelSmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SearchablePackingListPicker(
                                  items: items,
                                  selectedItem: matched,
                                  readOnly: isSubmitting,
                                  hintText: 'Cari atau pilih nomor marking',
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() {
                                        controller.text = val.label;
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        }
                        options = [
                          'Cargo Utama (1,000 TON)',
                          'SESUAI_SURAT_JALAN',
                        ];
                      }
                      final selectedValue = options.contains(controller.text)
                          ? controller.text
                          : null;

                      return Padding(
                        key: ValueKey('field_container_${entry.id}_$fieldKey'),
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${f.label} *',
                              style: AppTypography.labelSmall.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: AppRadius.borderMd,
                                border: Border.all(
                                  color: const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  key: ValueKey(
                                    'dropdown_${entry.id}_$fieldKey',
                                  ),
                                  isExpanded: true,
                                  hint: Text(
                                    'Pilih ${f.label}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                  value: selectedValue,
                                  items: options.map((opt) {
                                    return DropdownMenuItem<String>(
                                      value: opt,
                                      child: Text(
                                        opt,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF06283A),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: isSubmitting
                                      ? null
                                      : (val) {
                                          if (val != null) {
                                            setState(() {
                                              controller.text = val;
                                            });
                                          }
                                        },
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // Master Data Dropdown: Berth (Dermaga Pelindo)
                    if (fieldKey == 'dermaga_pelindo' ||
                        fieldKey == 'berth_id') {
                      final berthsAsync = ref.watch(masterBerthsProvider);
                      final berths = berthsAsync.value ?? [];
                      final isBerthsLoading = berthsAsync.isLoading;
                      final isBerthsEmpty = berths.isEmpty && !isBerthsLoading;

                      if (isBerthsEmpty) {
                        return Padding(
                          key: ValueKey(
                            'field_container_${entry.id}_$fieldKey',
                          ),
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: AppRadius.borderSm,
                              border: Border.all(
                                color: const Color(0xFFFCA5A5),
                              ),
                            ),
                            child: const Text(
                              'Data master dermaga belum tersedia di cache offline. Harap sinkronisasi master data terlebih dahulu.',
                              style: TextStyle(
                                color: Color(0xFFB91C1C),
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }

                      final selectedBerth = berths
                          .where(
                            (b) =>
                                b.id == controller.text ||
                                b.name == controller.text,
                          )
                          .firstOrNull;
                      final selectedValue = selectedBerth?.id;

                      return Padding(
                        key: ValueKey('field_container_${entry.id}_$fieldKey'),
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${f.label} * (Master Data)',
                              style: AppTypography.labelSmall.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: AppRadius.borderMd,
                                border: Border.all(
                                  color: const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  key: ValueKey(
                                    'dropdown_${entry.id}_$fieldKey',
                                  ),
                                  isExpanded: true,
                                  hint: Text('Pilih ${f.label}'),
                                  value: selectedValue,
                                  items: berths
                                      .map(
                                        (b) => DropdownMenuItem<String>(
                                          value: b.id,
                                          child: Text(
                                            b.name,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: isSubmitting
                                      ? null
                                      : (val) {
                                          if (val != null) {
                                            setState(() {
                                              controller.text = val;
                                            });
                                          }
                                        },
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // Master Data Dropdown: Storage Location (Lokasi Storage)
                    if (fieldKey == 'lokasi_storage' ||
                        fieldKey == 'storage_location_id') {
                      final storagesAsync = ref.watch(
                        masterStorageLocationsProvider,
                      );
                      final storages = storagesAsync.value ?? [];
                      final isStoragesLoading = storagesAsync.isLoading;
                      final isStoragesEmpty =
                          storages.isEmpty && !isStoragesLoading;

                      if (isStoragesEmpty) {
                        return Padding(
                          key: ValueKey(
                            'field_container_${entry.id}_$fieldKey',
                          ),
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: AppRadius.borderSm,
                              border: Border.all(
                                color: const Color(0xFFFCA5A5),
                              ),
                            ),
                            child: const Text(
                              'Data master lokasi storage belum tersedia di cache offline. Harap sinkronisasi master data terlebih dahulu.',
                              style: TextStyle(
                                color: Color(0xFFB91C1C),
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }

                      final selectedStorage = storages
                          .where(
                            (s) =>
                                s.id == controller.text ||
                                s.name == controller.text,
                          )
                          .firstOrNull;
                      final selectedValue = selectedStorage?.id;

                      return Padding(
                        key: ValueKey('field_container_${entry.id}_$fieldKey'),
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${f.label} * (Master Data)',
                              style: AppTypography.labelSmall.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: AppRadius.borderMd,
                                border: Border.all(
                                  color: const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  key: ValueKey(
                                    'dropdown_${entry.id}_$fieldKey',
                                  ),
                                  isExpanded: true,
                                  hint: Text('Pilih ${f.label}'),
                                  value: selectedValue,
                                  items: storages
                                      .map(
                                        (s) => DropdownMenuItem<String>(
                                          value: s.id,
                                          child: Text(
                                            s.name,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: isSubmitting
                                      ? null
                                      : (val) {
                                          if (val != null) {
                                            setState(() {
                                              controller.text = val;
                                            });
                                          }
                                        },
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // Master Data Dropdown: Driver (Driver / Supir)
                    if (fieldKey == 'driver_name' || fieldKey == 'driver_id') {
                      final driversAsync = ref.watch(masterDriversProvider);
                      final drivers = driversAsync.value ?? [];
                      final isDriversLoading = driversAsync.isLoading;
                      final isDriversEmpty =
                          drivers.isEmpty && !isDriversLoading;

                      if (isDriversEmpty) {
                        return Padding(
                          key: ValueKey(
                            'field_container_${entry.id}_$fieldKey',
                          ),
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: AppRadius.borderSm,
                              border: Border.all(
                                color: const Color(0xFFFCA5A5),
                              ),
                            ),
                            child: const Text(
                              'Data master driver belum tersedia di cache offline. Harap sinkronisasi master data terlebih dahulu.',
                              style: TextStyle(
                                color: Color(0xFFB91C1C),
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }

                      final selectedDriver = drivers
                          .where(
                            (d) =>
                                d.id == controller.text ||
                                d.name == controller.text,
                          )
                          .firstOrNull;
                      final selectedValue = selectedDriver?.id;

                      return Padding(
                        key: ValueKey('field_container_${entry.id}_$fieldKey'),
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${f.label} * (Master Data)',
                              style: AppTypography.labelSmall.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: AppRadius.borderMd,
                                border: Border.all(
                                  color: const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  key: ValueKey(
                                    'dropdown_${entry.id}_$fieldKey',
                                  ),
                                  isExpanded: true,
                                  hint: Text('Pilih ${f.label}'),
                                  value: selectedValue,
                                  items: drivers.map((d) {
                                    final licenseInfo = d.licenseNumber != null
                                        ? ' (${d.licenseNumber})'
                                        : '';
                                    return DropdownMenuItem<String>(
                                      value: d.id,
                                      child: Text(
                                        '${d.name}$licenseInfo',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: isSubmitting
                                      ? null
                                      : (val) {
                                          if (val != null) {
                                            setState(() {
                                              controller.text = val;
                                            });
                                          }
                                        },
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // Default Text Field
                    return Padding(
                      key: ValueKey('field_container_${entry.id}_$fieldKey'),
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: GtdTextField(
                        key: ValueKey('text_field_${entry.id}_$fieldKey'),
                        label: '${f.label} *',
                        hint: 'Masukkan ${f.label.toLowerCase()}',
                        controller: controller,
                        enabled: !isSubmitting,
                      ),
                    );
                  }),
                  const SizedBox(height: AppSpacing.sm),
                ],

                // Mandatory Photo Slots for this Armada as Rectangle Camera Input Cards
                if (photoSlots.isNotEmpty) ...[
                  Text(
                    'FOTO DOKUMENTASI WAJIB (${photoSlots.length})',
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.5,
                      fontSize: 10.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...photoSlots.map((slot) {
                    final slotKey = slot.fieldKey.isNotEmpty
                        ? slot.fieldKey
                        : slot.label.toLowerCase().replaceAll(
                            RegExp(r'\s+'),
                            '_',
                          );
                    final photoPath = entry.photoMap[slotKey];
                    final isAttached =
                        photoPath != null && photoPath.isNotEmpty;

                    return Padding(
                      key: ValueKey(
                        'photo_slot_container_${entry.id}_$slotKey',
                      ),
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  slot.label,
                                  style: AppTypography.labelSmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              if (slot.required)
                                const Text(
                                  ' *',
                                  style: TextStyle(
                                    color: AppColors.statusError,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          GestureDetector(
                            key: ValueKey(
                              'photo_slot_touch_${entry.id}_$slotKey',
                            ),
                            onTap: isSubmitting
                                ? null
                                : () => _handlePhotoSlotTap(
                                    entry,
                                    slotKey,
                                    slot.label,
                                  ),
                            child: Container(
                              height: 120,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: isAttached
                                    ? Colors.black
                                    : const Color(0xFFF8FAFC),
                                borderRadius: AppRadius.borderMd,
                                border: Border.all(
                                  color: isAttached
                                      ? const Color(0xFF16A34A)
                                      : const Color(0xFFCBD5E1),
                                  width: isAttached ? 1.5 : 1.0,
                                ),
                              ),
                              child: isAttached
                                  ? ClipRRect(
                                      borderRadius: AppRadius.borderMd,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          _buildPhotoPreview(photoPath),
                                          // Dark gradient overlay top
                                          Positioned(
                                            top: 0,
                                            left: 0,
                                            right: 0,
                                            height: 40,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    Colors.black.withValues(
                                                      alpha: 0.6,
                                                    ),
                                                    Colors.transparent,
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          // Action Buttons (Retake / Delete)
                                          Positioned(
                                            top: 6,
                                            right: 6,
                                            child: Row(
                                              children: [
                                                // Retake Button
                                                GestureDetector(
                                                  key: ValueKey(
                                                    'retake_${entry.id}_$slotKey',
                                                  ),
                                                  onTap: isSubmitting
                                                      ? null
                                                      : () =>
                                                            _handlePhotoSlotTap(
                                                              entry,
                                                              slotKey,
                                                              slot.label,
                                                            ),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(5),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: 0.65,
                                                          ),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: const Icon(
                                                      AppIcons.refresh,
                                                      size: 15,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                // Delete Button
                                                GestureDetector(
                                                  key: ValueKey(
                                                    'delete_${entry.id}_$slotKey',
                                                  ),
                                                  onTap: isSubmitting
                                                      ? null
                                                      : () {
                                                          setState(() {
                                                            entry.photoMap
                                                                .remove(
                                                                  slotKey,
                                                                );
                                                          });
                                                        },
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(5),
                                                    decoration: BoxDecoration(
                                                      color: AppColors
                                                          .statusError
                                                          .withValues(
                                                            alpha: 0.85,
                                                          ),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: const Icon(
                                                      AppIcons.delete,
                                                      size: 15,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          // Bottom status pill
                                          Positioned(
                                            bottom: 6,
                                            left: 6,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFF16A34A,
                                                ).withValues(alpha: 0.9),
                                                borderRadius:
                                                    AppRadius.borderPill,
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    AppIcons.success,
                                                    size: 12,
                                                    color: Colors.white,
                                                  ),
                                                  SizedBox(width: 4),
                                                  Text(
                                                    'Foto Terlampir (Tap ganti)',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: const Color(
                                                0xFF06283A,
                                              ).withValues(alpha: 0.07),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              AppIcons.camera,
                                              size: AppIconSize.action,
                                              color: Color(0xFF06283A),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          const Text(
                                            'Tap untuk ambil foto / galeri',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoPreview(String photoPath) {
    if (photoPath.startsWith('http://') || photoPath.startsWith('https://')) {
      return Image.network(
        photoPath,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildFallbackPreview(),
      );
    }
    try {
      final file = File(photoPath);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildFallbackPreview(),
        );
      }
    } catch (_) {}

    return Image.network(
      kDemoCargoPhotoUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _buildFallbackPreview(),
    );
  }

  Widget _buildFallbackPreview() {
    return Container(
      color: const Color(0xFF1E293B),
      child: const Center(
        child: Icon(
          AppIcons.brokenImage,
          color: Colors.white54,
          size: AppIconSize.xl,
        ),
      ),
    );
  }

  static TemplateSnapshot _fallbackTemplate(int seq) {
    switch (seq) {
      case 1:
        return const TemplateSnapshot(
          templateName: 'Laporan STS (Bongkar MV ke Tongkang)',
          description: 'Bongkar muatan dari MV ke armada Tongkang / LCT.',
          fields: [
            TemplateFieldSnapshot(
              fieldKey: 'nama_mv',
              label: 'Nama Mother Vessel',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'nama_tongkang',
              label: 'Nama Tongkang',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'ciqp_status',
              label: 'Status CIQP',
              fieldType: 'select',
              options: ['CLEARED', 'IN_PROGRESS', 'PENDING', 'REJECTED'],
              required: true,
            ),
          ],
          photoSlots: [
            PhotoSlotSnapshot(
              fieldKey: 'foto_equipment_lct',
              label: 'Foto Equipment LCT',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_ciqp_approval',
              label: 'Foto CIQP Approval',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_lashing_tongkang',
              label: 'Foto Lashing Tongkang',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_barge_cast_off',
              label: 'Foto Barge Cast Off',
              required: true,
            ),
          ],
        );
      case 2:
        return const TemplateSnapshot(
          templateName: 'Laporan Transfer & Sandar (Pelindo)',
          description:
              'Kedatangan, sandar dermaga, dan penumpukan sementara cargo.',
          fields: [
            TemplateFieldSnapshot(
              fieldKey: 'dermaga_pelindo',
              label: 'Dermaga Pelindo',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'waktu_sandar',
              label: 'Waktu Sandar Tongkang',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'lokasi_storage',
              label: 'Lokasi Penumpukan Cargo',
              fieldType: 'text',
              required: true,
            ),
          ],
          photoSlots: [
            PhotoSlotSnapshot(
              fieldKey: 'foto_crane_sling_prep',
              label: 'Foto Kesiapan Crane / Sling',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_berthing_pelindo',
              label: 'Foto Sandar Dermaga Pelindo',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_discharge_port',
              label: 'Foto Pembongkaran Pelabuhan',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_cargo_temporary_storage',
              label: 'Foto Penumpukan Cargo',
              required: true,
            ),
          ],
        );
      case 3:
        return const TemplateSnapshot(
          templateName: 'Laporan Trucking (Transport Darat)',
          description:
              'Pemuatan ke truk darat dan perjalanan menuju site penyerahan.',
          fields: [
            TemplateFieldSnapshot(
              fieldKey: 'license_plate',
              label: 'Nomor Polisi Truk',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'driver_name',
              label: 'Nama Driver / Supir',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'packing_list_item',
              label: 'Item Packing List',
              fieldType: 'select',
              options: ['SESUAI_SURAT_JALAN', 'PARSIAL', 'SELISIH', 'RUSAK'],
              required: true,
            ),
          ],
          photoSlots: [
            PhotoSlotSnapshot(
              fieldKey: 'foto_truk_depan',
              label: 'Foto Truk Depan & Plat Nomor',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_truk_samping',
              label: 'Foto Truk Samping & Muatan',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_sim_supir',
              label: 'Foto SIM Pengemudi / Supir',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_stnk_truk',
              label: 'Foto STNK Truk',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_lashing_truk',
              label: 'Foto Lashing Cargo di Truk',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_truk_berangkat',
              label: 'Foto Truk Berangkat Pelabuhan',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_surat_jalan',
              label: 'Foto Surat Jalan Pengantaran',
              required: true,
            ),
          ],
        );
      case 4:
        return const TemplateSnapshot(
          templateName: 'Laporan Serah Terima POD (Site)',
          description:
              'Pembongkaran akhir di site dan penandatanganan berita acara POD.',
          fields: [
            TemplateFieldSnapshot(
              fieldKey: 'nama_penerima_site',
              label: 'Nama Penerima Site',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'kondisi_barang',
              label: 'Kondisi Barang POD',
              fieldType: 'select',
              options: ['LENGKAP_DAN_BAIK', 'RUSAK', 'KURANG', 'KEMASAN_SOBEK'],
              required: true,
            ),
          ],
          photoSlots: [
            PhotoSlotSnapshot(
              fieldKey: 'foto_truk_tiba_site',
              label: 'Foto Truk Tiba di Site',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_unlashing_cargo',
              label: 'Foto Buka Lashing Cargo',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_discharge_heavy_cargo',
              label: 'Foto Unloading Cargo Berat',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_posisi_akhir_site',
              label: 'Foto Posisi Akhir Cargo di Site',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_surat_jalan_ttd_cap',
              label: 'Foto Surat Jalan TTD & Cap',
              required: true,
            ),
          ],
        );
      default:
        return const TemplateSnapshot(
          templateName: 'Laporan Operasional Tahap',
          fields: [],
          photoSlots: [],
        );
    }
  }
}
