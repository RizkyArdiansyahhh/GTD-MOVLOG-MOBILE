import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/screens/movement_detail_screen.dart';
import 'package:gtd_mobile_app/features/master_data/domain/entities/master_entities.dart';
import 'package:gtd_mobile_app/features/master_data/presentation/providers/master_data_providers.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/online_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/packing_list_item.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/template_snapshot.dart';
import 'package:gtd_mobile_app/features/reports/presentation/models/mock_report_task.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';
import 'package:gtd_mobile_app/features/reports/presentation/screens/report_task_form_screen.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.onRequest);

  final Future<ResponseBody> Function(RequestOptions options) onRequest;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) => onRequest(options);
}

ResponseBody _okJson(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

TemplateSnapshot _buildTestTemplate() {
  return const TemplateSnapshot(
    templateName: 'Template Test',
    fields: [
      TemplateFieldSnapshot(
        fieldKey: 'status_ciqp',
        label: 'Status CIQP',
        fieldType: 'select',
        required: true,
        scope: 'CHECKPOINT',
        actionKey: 'ciqp',
      ),
      TemplateFieldSnapshot(
        fieldKey: 'license_plate',
        label: 'Plat Nomor',
        fieldType: 'text',
        required: true,
        scope: 'MOVEMENT',
        actionKey: 'detail_kendaraan',
      ),
      TemplateFieldSnapshot(
        fieldKey: 'driver_id',
        label: 'Supir',
        fieldType: 'select',
        required: true,
        scope: 'MOVEMENT',
        actionKey: 'detail_kendaraan',
      ),
      TemplateFieldSnapshot(
        fieldKey: 'jumlah_dipindah_sesi',
        label: 'Jumlah Dipindah',
        fieldType: 'number',
        required: true,
        scope: 'MOVEMENT',
        actionKey: 'bongkar_mv',
      ),
    ],
    photoSlots: [
      PhotoSlotSnapshot(
        fieldKey: 'foto_equipment_lct',
        label: 'Foto Equipment LCT',
        required: true,
        allowMultiple: true,
        scope: 'CHECKPOINT',
        actionKey: 'persiapan_kapal',
      ),
      PhotoSlotSnapshot(
        fieldKey: 'foto_truk_depan',
        label: 'Foto Truk Depan',
        required: true,
        allowMultiple: false,
        scope: 'MOVEMENT',
        actionKey: 'detail_kendaraan',
      ),
    ],
    actions: [
      ReportActionSnapshot(
        key: 'persiapan_kapal',
        title: 'Persiapan Kapal',
        scope: 'CHECKPOINT',
        fields: [],
        photoSlots: [
          PhotoSlotSnapshot(
            fieldKey: 'foto_equipment_lct',
            label: 'Foto Equipment LCT',
            required: true,
            allowMultiple: true,
            scope: 'CHECKPOINT',
            actionKey: 'persiapan_kapal',
          ),
        ],
      ),
      ReportActionSnapshot(
        key: 'detail_kendaraan',
        title: 'Detail Kendaraan',
        scope: 'MOVEMENT',
        fields: [
          TemplateFieldSnapshot(
            fieldKey: 'license_plate',
            label: 'Plat Nomor',
            fieldType: 'text',
            required: true,
            scope: 'MOVEMENT',
            actionKey: 'detail_kendaraan',
          ),
          TemplateFieldSnapshot(
            fieldKey: 'driver_id',
            label: 'Supir',
            fieldType: 'select',
            required: true,
            scope: 'MOVEMENT',
            actionKey: 'detail_kendaraan',
          ),
        ],
        photoSlots: [
          PhotoSlotSnapshot(
            fieldKey: 'foto_truk_depan',
            label: 'Foto Truk Depan',
            required: true,
            allowMultiple: false,
            scope: 'MOVEMENT',
            actionKey: 'detail_kendaraan',
          ),
        ],
      ),
    ],
  );
}

void main() {
  testWidgets(
    'General Report filters out MOVEMENT fields and sends valid multiple photo fieldKey',
    (tester) async {
      final recordedPosts = <({String path, dynamic data, String? fieldKey})>[];
      final tmpDir = Directory.systemTemp.createTempSync('gtd_gen_fix_');
      addTearDown(() {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      });
      final realPhoto = File('${tmpDir.path}/real.png')
        ..writeAsBytesSync([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8081/api/v1'));
      dio.httpClientAdapter = _RecordingAdapter((options) async {
        if (options.method == 'GET') {
          return _okJson({
            'success': true,
            'message': 'ok',
            'data': {'id': 'rep_gen', 'values': {}, 'photos': [], 'version': 1},
          });
        }
        String? fk;
        if (options.data is FormData) {
          final fd = options.data as FormData;
          for (final f in fd.fields) {
            if (f.key == 'field_key') fk = f.value;
          }
        }
        recordedPosts.add((
          path: options.path,
          data: options.data,
          fieldKey: fk,
        ));
        return _okJson({
          'success': true,
          'message': 'ok',
          'data': {'id': 'rep_gen', 'version': 2},
        });
      });

      final repo = OnlineReportRepository(
        ApiClient(baseUrl: 'http://127.0.0.1:8081/api/v1', dio: dio),
      );
      final tpl = _buildTestTemplate();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [reportRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: ReportTaskFormScreen(
              task: MockReportTask(
                code: 'persiapan_kapal',
                title: 'Persiapan Kapal',
                description: 'Persiapan',
                scope: 'CHECKPOINT',
                formValues: const {'license_plate': 'B 9999 LEAK'},
                photos: [realPhoto.path],
              ),
              movementName: 'Laporan Umum Step 1',
              movementId: 'general',
              sessionId: 's1',
              checkpointId: 'cp1',
              sequence: 1,
              templateSnapshot: tpl,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final saveBtn = find.text('Simpan Draft');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final reportPost = recordedPosts.firstWhere(
        (r) => r.path.endsWith('/general-report'),
      );
      final fields =
          (reportPost.data as Map<String, dynamic>)['fields']
              as Map<String, dynamic>;
      expect(fields.containsKey('license_plate'), isFalse);
      expect(fields.containsKey('equipment_sts'), isTrue);
      expect(fields.containsKey('jenis_equipment'), isFalse);
    },
  );

  test(
    'Multiple photo upload with valid slot fieldKey (foto_equipment_lct) succeeds without synthetic key',
    () async {
      final recordedPosts = <({String path, String? fieldKey})>[];
      final tmpDir = Directory.systemTemp.createTempSync('gtd_multi_photo_');
      addTearDown(() {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      });
      final realPhoto = File('${tmpDir.path}/real.png')
        ..writeAsBytesSync([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8081/api/v1'));
      dio.httpClientAdapter = _RecordingAdapter((options) async {
        String? fk;
        if (options.data is FormData) {
          final fd = options.data as FormData;
          for (final f in fd.fields) {
            if (f.key == 'field_key') fk = f.value;
          }
        }
        recordedPosts.add((path: options.path, fieldKey: fk));
        return _okJson({
          'success': true,
          'message': 'ok',
          'data': {'id': 'p1'},
        });
      });
      final repo = OnlineReportRepository(
        ApiClient(baseUrl: 'http://127.0.0.1:8081/api/v1', dio: dio),
      );

      await repo.savePhotoMetadata(
        sessionId: 's1',
        checkpointId: 'cp1',
        movementId: 'general',
        reportId: 'REP-cp1-GENERAL',
        fieldKey: 'foto_equipment_lct',
        localFilePath: realPhoto.path,
        actionKey: 'persiapan_kapal',
        allowMultiple: true,
      );

      expect(recordedPosts.length, 1);
      expect(
        recordedPosts.first.path,
        '/sessions/s1/checkpoints/cp1/general-report/photos',
      );
      expect(recordedPosts.first.fieldKey, 'foto_equipment_lct');
    },
  );

  testWidgets(
    'Movement Report uses movement endpoint even if task.scope is CHECKPOINT and sends driver_id',
    (tester) async {
      final recordedPosts = <({String path, dynamic data})>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8081/api/v1'));
      dio.httpClientAdapter = _RecordingAdapter((options) async {
        if (options.method == 'GET') {
          return _okJson({
            'success': true,
            'message': 'ok',
            'data': {
              'id': 'rep_mov',
              'values': {'license_plate': 'B 1234 GTD'},
              'photos': [
                {
                  'id': 'p1',
                  'field_key': 'foto_truk_depan',
                  'photo_url': 'http://127.0.0.1:8081/storage/front.png',
                },
              ],
              'version': 1,
            },
          });
        }
        recordedPosts.add((path: options.path, data: options.data));
        return _okJson({
          'success': true,
          'message': 'ok',
          'data': {'id': 'rep_mov', 'version': 2},
        });
      });

      final repo = OnlineReportRepository(
        ApiClient(baseUrl: 'http://127.0.0.1:8081/api/v1', dio: dio),
      );
      final tpl = _buildTestTemplate();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportRepositoryProvider.overrideWithValue(repo),
            masterDriversProvider.overrideWith(
              (_) async => const [MasterDriver(id: '42', name: 'Budi Santoso')],
            ),
            masterTrucksProvider.overrideWith((_) async => const []),
          ],
          child: MaterialApp(
            home: ReportTaskFormScreen(
              task: const MockReportTask(
                code: 'detail_kendaraan',
                title: 'Detail Kendaraan',
                description: 'Truk',
                scope:
                    'CHECKPOINT', // deliberately wrong scope on a real movement!
              ),
              movementName: 'B 1234 GTD',
              movementId: 'mov_truck_1',
              sessionId: 's1',
              checkpointId: 'cp3',
              sequence: 3,
              templateSnapshot: tpl,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Server photo rehydrated into _slotPhotos (shows Hapus foto button)
      expect(find.byTooltip('Hapus foto', skipOffstage: false), findsOneWidget);

      // Select master driver
      final driverDropdown = find.text('Pilih dari Master Supir');
      await tester.ensureVisible(driverDropdown);
      await tester.tap(driverDropdown);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Budi Santoso').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final saveBtn = find.text('Simpan Draft');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final movPost = recordedPosts.firstWhere(
        (r) =>
            r.path ==
            '/sessions/s1/checkpoints/cp3/movements/mov_truck_1/report',
      );
      final fields =
          (movPost.data as Map<String, dynamic>)['fields']
              as Map<String, dynamic>;
      expect(fields['license_plate'], 'B 1234 GTD');
      expect(fields['driver_id'], '42');
      expect(fields['driver_name'], 'Budi Santoso');
    },
  );

  testWidgets(
    'bongkar_mv uses packing list unit (UNIT/MT) instead of hardcoded Ton and CIQP omits legacy ciqp_status',
    (tester) async {
      final recordedPosts = <({String path, dynamic data})>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8081/api/v1'));
      dio.httpClientAdapter = _RecordingAdapter((options) async {
        if (options.method == 'GET') {
          return _okJson({
            'success': true,
            'message': 'ok',
            'data': {'id': 'rep1', 'values': {}, 'photos': [], 'version': 1},
          });
        }
        recordedPosts.add((path: options.path, data: options.data));
        return _okJson({
          'success': true,
          'message': 'ok',
          'data': {'id': 'rep1', 'version': 2},
        });
      });
      final repo = OnlineReportRepository(
        ApiClient(baseUrl: 'http://127.0.0.1:8081/api/v1', dio: dio),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportRepositoryProvider.overrideWithValue(repo),
            packingListItemsProvider('s2').overrideWith(
              (_) async => const [
                PackingListItem(
                  id: 'item_1',
                  label: 'Excavator (3 UNIT)',
                  rawName: 'Excavator',
                  quantity: 3,
                  unit: 'UNIT',
                  measureType: 'COUNT',
                ),
              ],
            ),
          ],
          child: MaterialApp(
            home: ReportTaskFormScreen(
              task: const MockReportTask(
                code: 'bongkar_mv',
                title: 'Bongkar MV',
                description: 'Bongkar',
                scope: 'MOVEMENT',
              ),
              movementName: 'LCT 1',
              movementId: 'mov_barge_1',
              sessionId: 's2',
              checkpointId: 'cp1',
              sequence: 1,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final saveBtn = find.text('Simpan Draft');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final fields =
          (recordedPosts.first.data as Map<String, dynamic>)['fields']
              as Map<String, dynamic>;
      expect(fields['satuan'], 'UNIT');
      expect(fields.containsKey('ciqp_status'), isFalse);
    },
  );

  testWidgets(
    'MovementDetailScreen rehydrates task status from server fieldValues & photos',
    (tester) async {
      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8081/api/v1'));
      dio.httpClientAdapter = _RecordingAdapter((options) async {
        return _okJson({
          'success': true,
          'message': 'ok',
          'data': {
            'id': 'rep_mov',
            'status': 'in_progress',
            'values': {'license_plate': 'B 1234 GTD'},
            'photos': [
              {
                'id': 'p1',
                'field_key': 'foto_truk_depan',
                'photo_url': 'http://127.0.0.1:8081/storage/front.png',
              },
            ],
            'version': 2,
          },
        });
      });

      final repo = OnlineReportRepository(
        ApiClient(baseUrl: 'http://127.0.0.1:8081/api/v1', dio: dio),
      );
      final tpl = _buildTestTemplate();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [reportRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: MovementDetailScreen(
              movementId: 'mov_truck_1',
              movementName: 'B 1234 GTD',
              movementType: 'TRUCK',
              sequence: 3,
              status: 'in_progress',
              sessionId: 's1',
              checkpointId: 'cp3',
              templateSnapshot: tpl,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Draft tersimpan', skipOffstage: false), findsOneWidget);
    },
  );
}
