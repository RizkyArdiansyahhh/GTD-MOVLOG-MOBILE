import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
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
  final String
  status; // 'not_started', 'draft', 'pending_sync', 'completed', 'needs_revision'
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
  final String? gateRule;
  final String? mode;
  final int sessionCount;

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
    this.gateRule,
    this.mode,
    this.sessionCount = 0,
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
    String? gateRule,
    String? mode,
    int? sessionCount,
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
      gateRule: gateRule ?? this.gateRule,
      mode: mode ?? this.mode,
      sessionCount: sessionCount ?? this.sessionCount,
    );
  }

  /// Factory helper creating tasks from server-provided immutable ReportActionSnapshots
  static List<MockReportTask> fromTemplateActions(
    List<ReportActionSnapshot> actions, {
    List<MockPicAssignment>? pics,
  }) {
    if (actions.isEmpty) return [];

    return actions.map((act) {
      final hasMultiPhotos = act.photoSlots.any(
        (p) => p.allowMultiple || p.maxPhotos > 1,
      );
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
        description: act.mode == 'discharge_sessions'
            ? '0 sesi · Belum mulai'
            : 'Pemeriksaan dan pelaporan bagian ${act.title}',
        status: 'not_started',
        mandatory: act.mode == 'discharge_sessions' ? true : act.required,
        multiplePhotos: hasMultiPhotos,
        assignedPic: picMatch?.name,
        picRole: picMatch?.role,
        assignedPicUserId: picMatch?.userId,
        responsibilityScope: picMatch?.responsibilityScope,
        formValues: {for (final f in act.fields) f.fieldKey: ''},
        scope: act.scope,
        gateRule: act.gateRule ??
            ((act.fields.any((f) => f.gateRule == 'ciqp_cleared') ||
                    act.photoSlots.any((p) => p.gateRule == 'ciqp_cleared'))
                ? 'ciqp_cleared'
                : null),
        mode: act.mode,
      );
    }).toList();
  }

  /// Status badge display label
  String get statusLabel {
    if (mode == 'discharge_sessions') {
      switch (status) {
        case 'completed':
          return 'Selesai';
        case 'draft':
          return 'Berlangsung';
        default:
          return 'Belum mulai';
      }
    }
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
      case 'persiapan_kapal':
      case 'persiapan_port':
      case 'preparation':
        return AppIcons.build;
      case 'ciqp':
        return AppIcons.verifiedUser;
      case 'pbm_movement':
      case 'perjalanan_pbm':
        return AppIcons.ship;
      case 'sandar_longside':
      case 'berthing':
      case 'jadwal_sandar':
        return AppIcons.barge;
      case 'bongkar_mv':
      case 'discharge_port':
      case 'discharge':
        return AppIcons.unarchive;
      case 'storage':
        return AppIcons.warehouse;
      case 'detail_kendaraan':
        return AppIcons.truck;
      case 'muat_barang':
      case 'quantity':
        return AppIcons.cargo;
      case 'lashing':
        return AppIcons.link;
      case 'cast_off':
        return AppIcons.sailing;
      case 'truk_berangkat':
        return AppIcons.departureBoard;
      case 'surat_jalan':
      case 'dokumen':
        return AppIcons.tasks;
      case 'penerimaan_site':
        return AppIcons.packingList;
      case 'dokumentasi':
      case 'photo':
        return AppIcons.camera;
      default:
        return AppIcons.report;
    }
  }

  /// Factory helper creating mock tasks tailored to movement type and checkpoint sequence
  static List<MockReportTask> createMockTasks({
    required String movementType,
    required int sequence,
    String? movementName,
  }) {
    if (sequence == 1) {
      // STEP 1: KAPAL (Ship to Ship)
      return [
        const MockReportTask(
          code: 'persiapan_kapal',
          title: 'Kesiapan Unit & Equipment STS',
          description:
              'Pemeriksaan kesiapan unit (LCT/STS, PBM, MV, Tongkang) & foto equipment LCT',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          scope: 'CHECKPOINT',
          formValues: {
            'kesiapan_unit': [
              'Equipment (LCT/STS)',
              'PBM (angkut pekerja)',
              'Mother Vessel',
              'Tongkang',
            ],
            'equipment_sts': [
              'Forklift',
              'Sling (tali baja)',
              'Hook',
              'Fender',
            ],
          },
        ),
        const MockReportTask(
          code: 'ciqp',
          title: 'Status CIQP & Port Clearance',
          description: 'Pemeriksaan status CIQP & foto dokumen approval CIQP',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
          scope: 'CHECKPOINT',
          formValues: {
            'status_ciqp': 'CLEARED',
            'instansi_ciqp': [
              'Bea Cukai',
              'Imigrasi',
              'Karantina',
              'Syahbandar',
            ],
          },
        ),
        MockReportTask(
          code: 'sandar_longside',
          title: 'Sandar Longside Tongkang ke MV',
          description:
              'Nama tongkang, kapasitas (Ton), waktu sandar, dan foto sandar longside',
          status: 'draft',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Rudi Wijaya',
          picRole: 'Operasional',
          scope: 'MOVEMENT',
          formValues: {
            'nama_tongkang': movementName ?? 'TB. Nusantara 01',
            'kapasitas_tongkang': '5000',
            'sandar_longside': '2026-10-26 08:00:00',
          },
        ),
        const MockReportTask(
          code: 'bongkar_mv',
          title: 'Bongkar Kargo MV ke Tongkang',
          description:
              'Catatan jumlah muatan dipindah (Ton), status proses bongkar, dan log progres',
          status: 'draft',
          mandatory: true,
          multiplePhotos: false,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          scope: 'MOVEMENT',
          formValues: {
            'jumlah_dipindah_sesi': '1,250.00',
            'satuan': 'TON',
            'status_bongkar': 'IN_PROGRESS',
          },
        ),
        const MockReportTask(
          code: 'lashing',
          title: 'Lashing',
          description: 'Dokumentasi foto pengamanan kargo di atas tongkang',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Rudi Wijaya',
          picRole: 'Lashing',
          scope: 'MOVEMENT',
        ),
        const MockReportTask(
          code: 'cast_off',
          title: 'Barge Cast Off (Lepas Sandar)',
          description:
              'Konfirmasi dan foto tongkang lepas sandar dari Mother Vessel',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
          scope: 'MOVEMENT',
        ),
        const MockReportTask(
          code: 'dokumen',
          title: 'Dokumen Manifest & BA',
          description:
              'Pemeriksaan dokumen manifest & berita acara muatan tongkang',
          status: 'completed',
          mandatory: true,
          multiplePhotos: false,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
          scope: 'MOVEMENT',
        ),
      ];
    } else if (sequence == 2) {
      // STEP 2: TONGKANG (Pelayaran ke Pelabuhan)
      return [
        const MockReportTask(
          code: 'persiapan_port',
          title: 'Persiapan Crane & Sling Pelabuhan',
          description:
              'Pemeriksaan crane, sling, hook di pelabuhan & foto persiapan',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          scope: 'CHECKPOINT',
          formValues: {
            'equipment_port': ['Crane', 'Sling', 'Hook'],
          },
        ),
        MockReportTask(
          code: 'jadwal_sandar',
          title: 'Dermaga & Jadwal Sandar Pelindo',
          description: 'Pilihan dermaga Pelindo dan jadwal rencana sandar',
          status: 'draft',
          mandatory: true,
          multiplePhotos: false,
          assignedPic: 'Rudi Wijaya',
          picRole: 'Operasional',
          scope: 'MOVEMENT',
          formValues: {
            'dermaga_pelindo': 'Dermaga 01 Semayang',
            'jadwal_sandar_pelindo': '2026-10-26 14:00:00',
          },
        ),
        const MockReportTask(
          code: 'berthing',
          title: 'Waktu Sandar & Foto Berthing Pelindo',
          description:
              'Konfirmasi waktu aktual sandar tongkang di dermaga Pelindo & foto berthing',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Rudi Wijaya',
          picRole: 'Operasional',
          scope: 'MOVEMENT',
          formValues: {'waktu_sandar': '2026-10-26 14:30:00'},
        ),
        const MockReportTask(
          code: 'discharge_port',
          title: 'Bongkar Pelabuhan (Discharge Port)',
          description:
              'Pencatatan jumlah muatan dibongkar di pelabuhan & foto proses bongkar',
          status: 'draft',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          scope: 'MOVEMENT',
          formValues: {
            'jumlah_didischarge_sesi': '1,250.00',
            'status_discharge': 'IN_PROGRESS',
          },
        ),
        const MockReportTask(
          code: 'storage',
          title: 'Lokasi Storage & Area Penumpukan',
          description:
              'Pilihan lokasi storage penumpukan kargo & foto kargo di area penumpukan',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
          scope: 'MOVEMENT',
          formValues: {'lokasi_storage': 'Lapangan Penumpukan A1'},
        ),
      ];
    } else if (sequence == 3) {
      // STEP 3: PELABUHAN (Bongkar ke Truk / Trucking)
      return [
        MockReportTask(
          code: 'detail_kendaraan',
          title: 'Detail Truk & Supir (Armada Darat)',
          description:
              'Plat nomor truk, nama supir, foto tampak depan (plat), samping, SIM, dan STNK',
          status: 'draft',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          scope: 'MOVEMENT',
          formValues: {
            'license_plate': movementName ?? 'B 9123 UXT',
            'driver_name': 'Pak Ahmad',
          },
        ),
        const MockReportTask(
          code: 'muat_barang',
          title: 'Pemuatan Kargo & Quantity Moved',
          description:
              'Pilihan item packing list, jumlah muatan yang dimuat ke truk (Ton), dan satuan',
          status: 'draft',
          mandatory: true,
          multiplePhotos: false,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          scope: 'MOVEMENT',
          formValues: {
            'packing_list_item': 'Pipa Baja Seamless 12 Inch',
            'quantity_moved': '25.00',
            'satuan': 'TON',
          },
        ),
        const MockReportTask(
          code: 'lashing',
          title: 'Lashing Truk (Pengikatan Kargo)',
          description:
              'Dokumentasi foto pengamanan kargo di atas bak truk (rantai/belt sling)',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Rudi Wijaya',
          picRole: 'Lashing',
          scope: 'MOVEMENT',
        ),
        const MockReportTask(
          code: 'truk_berangkat',
          title: 'Truk Berangkat (Keberangkatan)',
          description:
              'Waktu keberangkatan truk menuju site & foto armada berangkat',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Andi Pratama',
          picRole: 'Operasional',
          scope: 'MOVEMENT',
        ),
        const MockReportTask(
          code: 'surat_jalan',
          title: 'Surat Jalan (Delivery Order)',
          description: 'Dokumentasi foto surat jalan resmi keberangkatan truk',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
          scope: 'MOVEMENT',
        ),
      ];
    } else {
      // STEP 4: SITE (Penerimaan & POD)
      return [
        const MockReportTask(
          code: 'penerimaan_site',
          title: 'Penerimaan Kargo di Site & POD',
          description:
              'Nama penerima site, kondisi barang saat tiba, dan foto surat jalan bertanda tangan & cap basah',
          status: 'not_started',
          mandatory: true,
          multiplePhotos: true,
          assignedPic: 'Budi Santoso',
          picRole: 'Dokumentasi',
          scope: 'MOVEMENT',
          formValues: {
            'nama_penerima_site': '',
            'kondisi_barang': 'LENGKAP_DAN_BAIK',
          },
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
