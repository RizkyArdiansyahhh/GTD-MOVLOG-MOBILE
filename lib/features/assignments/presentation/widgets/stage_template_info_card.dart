import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../reports/domain/entities/template_snapshot.dart';

/// Clean & modern operational form card for stage default report templates.
/// Displays required form fields, photo upload requirements, and direct action.
class StageTemplateInfoCard extends StatelessWidget {
  const StageTemplateInfoCard({
    super.key,
    required this.sequence,
    this.templateSnapshot,
    this.customTemplateName,
    this.assignmentId,
    this.checkpointId,
    this.onOpenReportForm,
  });

  final int sequence;
  final TemplateSnapshot? templateSnapshot;
  final String? customTemplateName;
  final String? assignmentId;
  final String? checkpointId;
  final VoidCallback? onOpenReportForm;

  @override
  Widget build(BuildContext context) {
    // 1. Resolve from templateSnapshot (server-generated) or fallback to sequence defaults
    final templateName =
        customTemplateName ??
        (templateSnapshot?.templateName.isNotEmpty == true
            ? templateSnapshot!.templateName
            : _fallbackTemplateName(sequence));

    final description =
        templateSnapshot?.description ?? _fallbackDescription(sequence);

    final photoSlots =
        templateSnapshot?.photoSlots ?? _fallbackPhotoSlots(sequence);

    final formFields = templateSnapshot?.fields ?? _fallbackFields(sequence);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header: Title & Description ─────────────────────
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TEMPLATE LAPORAN TAHAP $sequence',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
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
                        'Resmi Server',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  templateName,
                  style: AppTypography.headlineMedium.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const Divider(height: 1, color: AppColors.border),

          // ── Section 1: FORM DATA WAJIB DIISI ────────────────────────
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FORM DATA WAJIB (${formFields.length})',
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Clean Form Input Field Mockups
                ...formFields.map((field) {
                  final isSelect = field.fieldType.toLowerCase() == 'select';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                    child: InkWell(
                      onTap: onOpenReportForm,
                      borderRadius: AppRadius.borderSm,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: AppSpacing.xs + 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: AppRadius.borderSm,
                          border: Border.all(
                            color: AppColors.border.withValues(alpha: 0.8),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${field.label} *',
                                    style: AppTypography.labelSmall.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    isSelect
                                        ? 'Pilih opsi validasi...'
                                        : 'Ketik isian data...',
                                    style: AppTypography.labelSmall.copyWith(
                                      fontSize: 10.5,
                                      color: AppColors.textSecondary.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: isSelect
                                    ? AppColors.secondary.withValues(
                                        alpha: 0.15,
                                      )
                                    : const Color(0xFFE2E8F0),
                                borderRadius: AppRadius.borderPill,
                              ),
                              child: Text(
                                isSelect ? 'Pilihan' : 'Teks',
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: isSelect
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),

          const Divider(height: 1, color: AppColors.border),

          // ── Section 2: FOTO DOKUMENTASI ────────────────────────
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FOTO DOKUMENTASI (${photoSlots.length})',
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Clean Photo Slot Cards
                ...photoSlots.map((slot) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                    child: InkWell(
                      onTap: onOpenReportForm,
                      borderRadius: AppRadius.borderSm,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: AppSpacing.xs + 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: AppRadius.borderSm,
                          border: Border.all(
                            color: AppColors.border.withValues(alpha: 0.8),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                slot.label,
                                style: AppTypography.labelSmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.secondary.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: AppRadius.borderPill,
                              ),
                              child: Text(
                                'Wajib Foto',
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),

          // ── Bottom Action Button: Buka / Isi Form Laporan ────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: ElevatedButton(
              onPressed: onOpenReportForm,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
                elevation: 0,
              ),
              child: Text(
                'Isi Form Laporan Tahap Ini',
                style: AppTypography.buttonText.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Authoritative Fallback Helpers ────────────────────────────────────────

  static String _fallbackTemplateName(int seq) {
    switch (seq) {
      case 1:
        return 'Laporan STS (Bongkar MV ke Tongkang)';
      case 2:
        return 'Laporan Transfer & Sandar (Pelindo)';
      case 3:
        return 'Laporan Trucking (Transport Darat)';
      case 4:
        return 'Laporan Serah Terima POD (Site)';
      default:
        return 'Laporan Operasional Tahap';
    }
  }

  static String _fallbackDescription(int seq) {
    switch (seq) {
      case 1:
        return 'Bongkar muatan dari MV ke armada Tongkang / LCT.';
      case 2:
        return 'Kedatangan, sandar dermaga, dan penumpukan sementara cargo.';
      case 3:
        return 'Pemuatan ke truk darat dan perjalanan menuju site penyerahan.';
      case 4:
        return 'Pembongkaran akhir di site dan penandatanganan berita acara POD.';
      default:
        return 'Form laporan wajib sesuai verifikasi supervisor.';
    }
  }

  static List<PhotoSlotSnapshot> _fallbackPhotoSlots(int seq) {
    switch (seq) {
      case 1:
        return const [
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
        ];
      case 2:
        return const [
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
        ];
      case 3:
        return const [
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
            fieldKey: 'tire_photos',
            label: 'Foto Ban',
            required: false,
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
        ];
      case 4:
        return const [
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
        ];
      default:
        return const [];
    }
  }

  static List<TemplateFieldSnapshot> _fallbackFields(int seq) {
    switch (seq) {
      case 1:
        return const [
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
            required: true,
          ),
        ];
      case 2:
        return const [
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
        ];
      case 3:
        return const [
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
            required: true,
          ),
        ];
      case 4:
        return const [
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
            required: true,
          ),
        ];
      default:
        return const [];
    }
  }
}
