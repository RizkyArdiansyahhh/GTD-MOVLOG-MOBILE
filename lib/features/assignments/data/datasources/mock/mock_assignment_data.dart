import 'dart:convert';
import '../../../domain/entities/assignment.dart';
import '../../../domain/entities/assignment_activity.dart';

/// Isolated mock data fixtures for operational assignments,
/// embedding the authoritative server-generated template snapshots
/// created upon supervisor document verification.
abstract class MockAssignmentData {
  static final String step1TemplateSnapshot = jsonEncode({
    'template_id': 'tpl-sts-001',
    'template_name': 'Laporan STS (Bongkar MV ke Tongkang)',
    'description':
        'Requirement laporan proses Ship-to-Ship pembongkaran dari Mother Vessel ke Tongkang',
    'version': 1,
    'fields': [
      {
        'field_key': 'nama_mv',
        'label': 'Nama MV',
        'field_type': 'text',
        'required': true,
        'sort_order': 1,
      },
      {
        'field_key': 'nama_tongkang',
        'label': 'Nama Tongkang',
        'field_type': 'text',
        'required': true,
        'sort_order': 2,
      },
      {
        'field_key': 'ciqp_status',
        'label': 'CIQP Status',
        'field_type': 'select',
        'required': true,
        'options': ['CLEARED', 'IN_PROGRESS', 'PENDING', 'REJECTED'],
        'sort_order': 3,
      },
    ],
    'photo_slots': [
      {
        'field_key': 'foto_equipment_lct',
        'label': 'Foto Equipment LCT',
        'required': true,
        'sort_order': 1,
      },
      {
        'field_key': 'foto_ciqp_approval',
        'label': 'Foto CIQP Approval',
        'required': true,
        'sort_order': 2,
      },
      {
        'field_key': 'foto_lashing_tongkang',
        'label': 'Foto Lashing Tongkang',
        'required': true,
        'sort_order': 3,
      },
      {
        'field_key': 'foto_barge_cast_off',
        'label': 'Foto Barge Cast Off',
        'required': true,
        'sort_order': 4,
      },
    ],
  });

  static final String step2TemplateSnapshot = jsonEncode({
    'template_id': 'tpl-tongkang-002',
    'template_name': 'Laporan Tongkang (Transport & Sandar Pelindo)',
    'description':
        'Requirement laporan proses transfer tongkang dan sandar di dermaga Pelindo',
    'version': 1,
    'fields': [
      {
        'field_key': 'dermaga_pelindo',
        'label': 'Dermaga Pelindo',
        'field_type': 'text',
        'required': true,
        'sort_order': 1,
      },
      {
        'field_key': 'waktu_sandar',
        'label': 'Waktu Sandar',
        'field_type': 'text',
        'required': true,
        'sort_order': 2,
      },
      {
        'field_key': 'lokasi_storage',
        'label': 'Lokasi Storage',
        'field_type': 'text',
        'required': true,
        'sort_order': 3,
      },
    ],
    'photo_slots': [
      {
        'field_key': 'foto_crane_sling_prep',
        'label': 'Foto Persiapan Crane & Sling',
        'required': true,
        'sort_order': 1,
      },
      {
        'field_key': 'foto_berthing_pelindo',
        'label': 'Foto Sandar Pelindo',
        'required': true,
        'sort_order': 2,
      },
      {
        'field_key': 'foto_discharge_port',
        'label': 'Foto Bongkar Pelabuhan',
        'required': true,
        'sort_order': 3,
      },
      {
        'field_key': 'foto_cargo_temporary_storage',
        'label': 'Foto Cargo di Area Penumpukan',
        'required': true,
        'sort_order': 4,
      },
    ],
  });

  static final String step3TemplateSnapshot = jsonEncode({
    'template_id': 'tpl-trucking-003',
    'template_name': 'Laporan Trucking (Transport Darat)',
    'description': 'Requirement laporan pemuatan kargo ke armada truk darat',
    'version': 1,
    'fields': [
      {
        'field_key': 'license_plate',
        'label': 'Plat Nomor',
        'field_type': 'text',
        'required': true,
        'sort_order': 1,
      },
      {
        'field_key': 'driver_name',
        'label': 'Nama Supir',
        'field_type': 'text',
        'required': true,
        'sort_order': 2,
      },
      {
        'field_key': 'packing_list_item',
        'label': 'Pilih Item Packing List',
        'field_type': 'select',
        'required': true,
        'options': [
          'Excavator CAT 320 Main Unit #1',
          'Excavator CAT 320 Main Unit #2',
          'Excavator CAT 320 Main Unit #3',
          'Bucket & Accessories Box',
        ],
        'sort_order': 3,
      },
    ],
    'photo_slots': [
      {
        'field_key': 'foto_truk_depan',
        'label': 'Foto Truk Depan (Plat Nomor)',
        'required': true,
        'sort_order': 1,
      },
      {
        'field_key': 'foto_truk_samping',
        'label': 'Foto Truk Samping (Muatan)',
        'required': true,
        'sort_order': 2,
      },
      {
        'field_key': 'foto_sim_supir',
        'label': 'Foto SIM Supir',
        'required': true,
        'sort_order': 3,
      },
      {
        'field_key': 'foto_stnk_truk',
        'label': 'Foto STNK Truk',
        'required': true,
        'sort_order': 4,
      },
      {
        'field_key': 'foto_lashing_truk',
        'label': 'Foto Lashing Truk',
        'required': true,
        'sort_order': 5,
      },
      {
        'field_key': 'foto_truk_berangkat',
        'label': 'Foto Truk Berangkat',
        'required': true,
        'sort_order': 6,
      },
      {
        'field_key': 'foto_surat_jalan',
        'label': 'Foto Surat Jalan',
        'required': true,
        'sort_order': 7,
      },
    ],
  });

  static final String step4TemplateSnapshot = jsonEncode({
    'template_id': 'tpl-site-004',
    'template_name': 'Laporan Site (Penerimaan & POD)',
    'description':
        'Requirement laporan penerimaan kargo dan Proof of Delivery di lokasi Site',
    'version': 1,
    'fields': [
      {
        'field_key': 'nama_penerima_site',
        'label': 'Nama Penerima Site',
        'field_type': 'text',
        'required': true,
        'sort_order': 1,
      },
      {
        'field_key': 'kondisi_barang',
        'label': 'Kondisi Barang',
        'field_type': 'select',
        'required': true,
        'options': [
          'LENGKAP_DAN_BAIK',
          'RUSAK',
          'KURANG',
          'KEMASAN_SOBEK',
        ],
        'sort_order': 2,
      },
    ],
    'photo_slots': [
      {
        'field_key': 'foto_surat_jalan_ttd_cap',
        'label': 'Foto Surat Jalan TTD & Cap',
        'required': true,
        'sort_order': 1,
      },
    ],
  });

  static final List<Assignment> assignments = [
    Assignment(
      id: 'asg-001',
      assignmentNumber: 'OPS-JKT-09241',
      title: 'Barge Unloading Operations',
      location: 'Pelabuhan Tanjung Priok, Dermaga 12',
      status: 'active',
      cargoName: 'Excavator CAT 320 GC',
      totalQuantity: 2,
      unit: 'Unit',
      customerName: 'PT Customer A',
      scheduledDate: '04 Sep 2026',
      activities: [
        AssignmentActivity(
          id: 'chk-001',
          checkpointId: 'chk-001',
          checkpointSequence: 1,
          type: 'tongkang',
          title: 'Kapal',
          quantityText: '2 Tongkang',
          estimatedTime: '14:00 WIB',
          status: 'in_progress',
          canReport: true,
          templateSnapshotJson: step1TemplateSnapshot,
        ),
        AssignmentActivity(
          id: 'chk-002',
          checkpointId: 'chk-002',
          checkpointSequence: 2,
          type: 'tongkang',
          title: 'Tongkang',
          quantityText: '2 Tongkang',
          estimatedTime: '16:30 WIB',
          status: 'completed',
          canReport: true,
          templateSnapshotJson: step2TemplateSnapshot,
        ),
        AssignmentActivity(
          id: 'chk-003',
          checkpointId: 'chk-003',
          checkpointSequence: 3,
          type: 'truck',
          title: 'Pelabuhan',
          quantityText: '3 Truk',
          estimatedTime: '19:00 WIB',
          status: 'in_progress',
          canReport: true,
          templateSnapshotJson: step3TemplateSnapshot,
        ),
        AssignmentActivity(
          id: 'chk-004',
          checkpointId: 'chk-004',
          checkpointSequence: 4,
          type: 'truck',
          title: 'Site',
          quantityText: '3 Truk',
          estimatedTime: '22:00 WIB',
          status: 'pending',
          canReport: false,
          templateSnapshotJson: step4TemplateSnapshot,
        ),
      ],
    ),
    Assignment(
      id: 'asg-002',
      assignmentNumber: 'SES-2048',
      title: 'Port Discharge & Stockpile Transfer',
      location: 'Dermaga 02 Pelindo Semayang',
      status: 'active',
      cargoName: 'Excavator CAT 320 GC',
      totalQuantity: 1,
      unit: 'Unit',
      customerName: 'PT United Mining',
      scheduledDate: '04 Sep 2026',
      activities: [
        AssignmentActivity(
          id: 'act-002-1',
          checkpointId: 'chk-002-1',
          checkpointSequence: 1,
          type: 'tongkang',
          title: 'Kapal',
          quantityText: '1 Tongkang',
          estimatedTime: '08:00 WIB',
          status: 'completed',
          canReport: true,
          templateSnapshotJson: step1TemplateSnapshot,
        ),
        AssignmentActivity(
          id: 'act-002-2',
          checkpointId: 'chk-002-2',
          checkpointSequence: 2,
          type: 'tongkang',
          title: 'Tongkang',
          quantityText: '1 Tongkang',
          estimatedTime: '12:00 WIB',
          status: 'completed',
          canReport: true,
          templateSnapshotJson: step2TemplateSnapshot,
        ),
        AssignmentActivity(
          id: 'act-002-3',
          checkpointId: 'chk-002-3',
          checkpointSequence: 3,
          type: 'truck',
          title: 'Pelabuhan',
          quantityText: '2 Truk',
          estimatedTime: '15:00 WIB',
          status: 'in_progress',
          canReport: true,
          templateSnapshotJson: step3TemplateSnapshot,
        ),
        AssignmentActivity(
          id: 'act-002-4',
          checkpointId: 'chk-002-4',
          checkpointSequence: 4,
          type: 'truck',
          title: 'Site',
          quantityText: '2 Truk',
          estimatedTime: '18:00 WIB',
          status: 'pending',
          canReport: false,
          templateSnapshotJson: step4TemplateSnapshot,
        ),
      ],
    ),
  ];
}
