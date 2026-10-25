import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/template_snapshot.dart';

/// Presentation-only mock model representing a granular report task/action
/// within a specific operational Movement (e.g. CIQP, Lashing, Quantity, etc.).
///
/// NOTE: This is strictly for the presentation/demo layer to showcase the
/// new UX requested by the client, without modifying production Drift or API contracts.
class MockReportTask {
  final String code;
  final String title;
  final String description;
  final String status; // 'not_started', 'draft', 'pending_sync', 'completed', 'needs_revision'
  final bool mandatory;
  final bool multiplePhotos;
  final String? assignedPic;
  final String? picRole;
  final String? assignedPicUserId;
  final String? responsibilityScope;
  final String? notes;
  final List<String> photos;
  final Map<String, dynamic> formValues;
  final String scope; // 'CHECKPOINT' or 'MOVEMENT'

  const MockReportTask({
    required this.code,
    required this.title,
    required this.description,
    this.status = 'not_started',
    this.mandatory = true,
    this.multiplePhotos = false,
    this.assignedPic,
    this.picRole,
    this.assignedPicUserId,
    this.responsibilityScope,
    this.notes,
    this.photos = const [],
    this.formValues = const {},
    this.scope = 'MOVEMENT',
  });

  MockReportTask copyWith({
    String? code,
    String? title,
    String? description,
    String? status,
    bool? mandatory,
    bool? multiplePhotos,
    String? assignedPic,
    String? picRole,
    String? assignedPicUserId,
    String? responsibilityScope,
    String? notes,
    List<String>? photos,
    Map<String, dynamic>? formValues,
    String? scope,
  }) {
    return MockReportTask(
      code: code ?? this.code,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      mandatory: mandatory ?? this.mandatory,
      multiplePhotos: multiplePhotos ?? this.multiplePhotos,
      assignedPic: assignedPic ?? this.assignedPic,
      picRole: picRole ?? this.picRole,
      assignedPicUserId: assignedPicUserId ?? this.assignedPicUserId,
      responsibilityScope: responsibilityScope ?? this.responsibilityScope,
      notes: notes ?? this.notes,
      photos: photos ?? this.photos,
      formValues: formValues ?? this.formValues,
      scope: scope ?? this.scope,
    );
  }

  /// Factory helper creating tasks from server-provided immutable ReportActionSnapshots
  static List<MockReportTask> fromTemplateActions(
    List<ReportActionSnapshot> actions, {
    List<MockPicAssignment>? pics,
  }) {
    if (actions.isEmpty) return [];

    return actions.map((act) {
      final hasMultiPhotos =
          act.photoSlots.any((p) => p.allowMultiple || p.maxPhotos > 1);
      final picMatch = pics?.firstWhere(
        (p) =>
            p.role.toLowerCase().contains(act.key.toLowerCase()) ||
            act.key.toLowerCase().contains(p.role.toLowerCase()) ||
            p.responsibilityScope.toLowerCase().contains(act.key.toLowerCase()),
        orElse: () => pics.isNotEmpty
            ? pics.first
            : const MockPicAssignment(
                name: 'PIC Lapangan',
                role: 'Petugas',
                phone: '-',
              ),
      );

      return MockReportTask(
        code: act.key,
        title: act.title,
        description: 'Pemeriksaan dan pelaporan bagian ${act.title}',
        status: 'not_started',
        mandatory: act.required,
        multiplePhotos: hasMultiPhotos,
        assignedPic: picMatch?.name,
        picRole: picMatch?.role,
        assignedPicUserId: picMatch?.userId,
        responsibilityScope: picMatch?.responsibilityScope,
        formValues: {for (final f in act.fields) f.fieldKey: ''},
        scope: act.scope,
      );
    }).toList();
  }

  /// Status badge display label
  String get statusLabel {
    switch (status) {
      case 'draft':
        return 'Draft lokal';
      case 'pending_sync':
        return 'Menunggu sinkronisasi';
      case 'completed':
        return 'Sudah dilaporkan';
      case 'needs_revision':
        return 'Perlu diperbaiki';
      case 'not_started':
      default:
        return 'Belum dilaporkan';
    }
  }

  /// Status badge color configuration
  Color get statusColor {
    switch (status) {
      case 'draft':
        return AppColors.secondaryVariant;
      case 'pending_sync':
        return AppColors.statusInTransit;
      case 'completed':
        return AppColors.statusSuccess;
      case 'needs_revision':
        return AppColors.statusError;
      case 'not_started':
      default:
        return AppColors.textSecondary;
    }
  }

  Color get statusBackgroundColor {
    switch (status) {
      case 'draft':
        return AppColors.statusPending.withValues(alpha: 0.15);
      case 'pending_sync':
        return AppColors.statusInTransit.withValues(alpha: 0.12);
      case 'completed':
        return AppColors.statusSuccess.withValues(alpha: 0.15);
      case 'needs_revision':
        return AppColors.statusError.withValues(alpha: 0.12);
      case 'not_started':
      default:
        return AppColors.background;
    }
  }

  /// Action button label
  String get actionLabel {
    switch (status) {
      case 'draft':
        return 'Edit';
      case 'pending_sync':
      case 'completed':
        return 'Lihat';
      case 'needs_revision':
        return 'Perbaiki';
      case 'not_started':
      default:
        return 'Lapor';
    }
  }

  /// Category icon for task identification
  IconData get icon {
    switch (code) {
      case 'preparation':
        return Icons.build_circle_outlined;
      case 'ciqp':
        return Icons.verified_user_outlined;
      case 'pbm_movement':
        return Icons.directions_boat_outlined;
      case 'berthing':
        return Icons.anchor_outlined;
      case 'discharge':
        return Icons.unarchive_outlined;
      case 'lashing':
        return Icons.link_rounded;
      case 'cast_off':
        return Icons.sailing_outlined;
      case 'quantity':
        return Icons.scale_outlined;
      case 'dokumentasi':
      case 'photo':
        return Icons.camera_alt_outlined;
      case 'dokumen':
      default:
        return Icons.description_outlined;
    }
  }

  /// Factory helper creating mock tasks tailored to movement type and checkpoint sequence
  static List<MockReportTask> createMockTasks({
    required String movementType,
    required int sequence,
    String? movementName,
  }) {
    final isTongkang = movementType.toUpperCase() == 'TONGKANG';

    // Tongkang (Ship to Ship Step 1 & Step 2) - Full 15 operational fields
    if (isTongkang) {
      return [
        const MockReportTask(
          code: 'ciqp',
          title: 'CIQP',
          description: 'Pemeriksaan kepabeanan, imigrasi, karantina, & port clearance',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
          scope: 'CHECKPOINT',
          formValues: {
            'nomor_ciqp': 'CIQP-JKT-8821',
            'status_ciqp': 'CLEARED',
            'tanggal_berlaku': '12 Sep 2026',
          },
        ),
        const MockReportTask(
          code: 'lashing',
          title: 'Lashing',
          description: 'Dokumentasi pengamanan muatan & pengunci kargo di atas tongkang',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Rudi Wijaya',
          picRole: 'Lashing',
          scope: 'MOVEMENT',
          formValues: {
            'status_lashing': 'Sudah dilakukan & aman',
            'jenis_pengaman': 'Wire rope 24mm & turnbuckle M32',
          },
          photos: [
            'assets/mock/lashing_left.jpg',
            'assets/mock/lashing_right.jpg',
          ],
        ),
        const MockReportTask(
          code: 'quantity',
          title: 'Quantity',
          description: 'Input kuantitas muatan aktual yang dibongkar ke tongkang',
          status: 'draft',
          mandatory: true,
          multiplePhotos: false,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          scope: 'MOVEMENT',
          notes: 'Draf penghitungan draft survey awal 1,250 Ton',
          formValues: {
            'quantity': '1,250.00',
            'unit': 'Ton',
            'waktu_ukur': '12 Sep 2026 14:30 WIB',
          },
        ),
        const MockReportTask(
          code: 'dokumentasi',
          title: 'Dokumentasi Tongkang',
          description: 'Foto visual kondisi fisik tongkang, mooring, dan posisi lambung',
          status: 'completed',
          mandatory: false,
          multiplePhotos: true,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
          scope: 'MOVEMENT',
          photos: [
            'assets/mock/tongkang_dock.jpg',
          ],
        ),
        const MockReportTask(
          code: 'dokumen',
          title: 'Dokumen Manifest & BA',
          description: 'Berita acara serah terima muatan & manifest pelayaran',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: false,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
          scope: 'MOVEMENT',
        ),
        const MockReportTask(
          code: 'preparation',
          title: 'Equipment & Persiapan',
          description: 'Pemeriksaan equipment (Forklift, Sling, Hook, Fender) & foto setiap alat',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          scope: 'CHECKPOINT',
          formValues: {
            'jenis_equipment': ['Forklift', 'Sling', 'Hook', 'Fender'],
          },
        ),
        const MockReportTask(
          code: 'pbm_movement',
          title: 'Pergerakan PBM ke Kapal',
          description: 'Konfirmasi PBM tiba di Anchorage, tiba di MV, onboard MV, & foto discharge equipment',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          scope: 'CHECKPOINT',
          formValues: {
            'anchorage_arrival': {
              'checked': true,
              'timestamp': '2026-09-12 08:30:00',
              'latitude': -3.1234,
              'longitude': 114.5678,
            },
            'pbm_arrival_mv': {
              'checked': true,
              'timestamp': '2026-09-12 09:15:00',
              'latitude': -3.1239,
              'longitude': 114.5682,
            },
            'pbm_onboard_mv': {
              'checked': true,
              'timestamp': '2026-09-12 09:30:00',
            },
          },
        ),
        const MockReportTask(
          code: 'berthing',
          title: 'Proses Sandar Tongkang',
          description: 'Konfirmasi proses sandar tongkang ke MV & dokumentasi foto proses sandar',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Rudi Wijaya',
          picRole: 'Operasional',
          formValues: {
            'barge_berthing_mv': {
              'checked': true,
              'timestamp': '2026-09-12 10:00:00',
              'latitude': -3.1245,
              'longitude': 114.5690,
            },
          },
        ),
        const MockReportTask(
          code: 'discharge',
          title: 'Bongkar Kargo ke Mother Vessel',
          description: 'Target kargo naik MV, status proses bongkar, & log progres bongkar berkala',
          status: 'draft',
          mandatory: true,
          multiplePhotos: false,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          notes: 'Target alokasi kargo 1,250 Ton',
          formValues: {
            'jumlah_kargo_naik_mv': '1,250.00',
            'status_proses_bongkar': 'In Progress',
          },
        ),
        const MockReportTask(
          code: 'cast_off',
          title: 'Barge Cast Off & Selesai',
          description: 'Dokumentasi foto tongkang lepas sandar (cast off) & catatan operasional',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
          formValues: {
            'catatan_tambahan': 'Kondisi cuaca cerah, ombak tenang 0.5m',
          },
        ),
      ];
    } else {
      // Truk Darat (Step 3 / Step 4)
      return [
        const MockReportTask(
          code: 'quantity',
          title: 'Tonnage / Quantity Truk',
          description: 'Catatan timbangan muatan kargo di jembatan timbang',
          status: 'draft',
          mandatory: true,
          multiplePhotos: false,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          formValues: {
            'quantity': '25.00',
            'unit': 'Ton',
            'waktu_timbang': '12 Sep 2026 15:10 WIB',
          },
        ),
        const MockReportTask(
          code: 'lashing',
          title: 'Lashing & Pengikatan Truk',
          description: 'Dokumentasi rantai, belt sling, dan stopper roda kargo',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Rudi Wijaya',
          picRole: 'Lashing',
        ),
        const MockReportTask(
          code: 'dokumentasi',
          title: 'Foto Plat & Fisik Armada',
          description: 'Foto nomor polisi truk, supir, dan tampak samping muatan',
          status: 'completed',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
        ),
        const MockReportTask(
          code: 'dokumen',
          title: 'Surat Jalan (Delivery Order)',
          description: 'Dokumen surat jalan resmi pelabuhan ke site tujuan',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: false,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
        ),
      ];
    }
  }
}

/// Presentation-only mock model for Multiple PIC responsible for a step or movement
class MockPicAssignment {
  final String? userId;
  final String name;
  final String role;
  final String phone;
  final String responsibilityScope;
  final bool isPrimary;

  const MockPicAssignment({
    this.userId,
    required this.name,
    required this.role,
    required this.phone,
    this.responsibilityScope = 'ALL',
    this.isPrimary = false,
  });

  static List<MockPicAssignment> defaultList() {
    return const [
      MockPicAssignment(
        userId: 'usr_budi_01',
        name: 'Budi Santoso',
        role: 'Dokumentasi',
        phone: '0812-3456-7890',
        responsibilityScope: 'dokumentasi',
        isPrimary: false,
      ),
      MockPicAssignment(
        userId: 'usr_andi_01',
        name: 'Andi Pratama',
        role: 'Operasional',
        phone: '0813-9876-5432',
        responsibilityScope: 'ALL',
        isPrimary: true,
      ),
      MockPicAssignment(
        userId: 'usr_rudi_01',
        name: 'Rudi Wijaya',
        role: 'Lashing',
        phone: '0811-2233-4455',
        responsibilityScope: 'lashing',
        isPrimary: false,
      ),
    ];
  }
}
