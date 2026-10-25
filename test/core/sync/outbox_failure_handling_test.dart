import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/sync/outbox_processor.dart';

class MockHttpClientAdapter implements HttpClientAdapter {
  MockHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late AppDatabase db;
  late Dio dio;
  late ApiClient apiClient;
  late OutboxProcessor processor;

  setUp(() async {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );

    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    apiClient = ApiClient(dio: dio, initialToken: 'test_token');
    processor = OutboxProcessor(db: db, apiClient: apiClient);

    // Seed session and checkpoint
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_01'),
        assignmentNo: Value('ASN-01'),
        cargoName: Value('Batubara'),
        totalQuantity: Value(50000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Test'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_01'),
        shippingSessionId: Value('sess_01'),
        sequence: Value(1),
        name: Value('Step 1'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Outbox Data Safety & Failure Handling Tests', () {
    test(
      'Rejected COMPLETED report marks operation FAILED with REPORT_ALREADY_COMPLETED and preserves payload',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Laporan armada yang sudah berstatus COMPLETED tidak dapat diubah lagi.',
              'error_code': 'BUSINESS_RULE_VIOLATION',
            }),
            422,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        const testPayload = '{"fields":{"kondisi_barang":"LENGKAP_DAN_BAIK"}}';

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('outbox_completed_report'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_01'),
            endpointPath: Value(
              '/api/v1/sessions/sess_01/checkpoints/chk_01/movements/mov_01/report',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value(testPayload),
            idempotencyKey: Value('idem_key_comp_rep'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();

        expect(result.success, isFalse);
        expect(result.failedCount, equals(1));

        final op = await db.outboxOperationsDao.getOperationById(
          'outbox_completed_report',
        );
        expect(op?.status, equals('FAILED'));
        expect(op?.lastErrorCode, equals('REPORT_ALREADY_COMPLETED'));
        expect(op?.payloadJson, equals(testPayload)); // Payload is preserved!
        expect(op?.retryCount, equals(0)); // Permanent error does not trigger infinite retry
      },
    );

    test(
      'Failed operation on one report does not block independent valid operation on another entity',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          if (options.path.contains('mov_rejected')) {
            return ResponseBody.fromString(
              jsonEncode({
                'success': false,
                'message': 'Laporan armada yang sudah berstatus COMPLETED tidak dapat diubah lagi.',
                'error_code': 'BUSINESS_RULE_VIOLATION',
              }),
              422,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          } else if (options.path.contains('mov_valid')) {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Report saved',
                'data': {'id': 'rep_valid'},
              }),
              200,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          }
          return ResponseBody.fromString('{"error":"not found"}', 404);
        });

        // Insert movement for valid report so dependency resolver allows it
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_valid'),
            originCheckpointId: Value('chk_01'),
            movementName: Value('TB Valid'),
            movementType: Value('barge'),
            status: Value('in_progress'),
          ),
        );

        // Op 1: Rejected op
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_1_rejected'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_rejected'),
            endpointPath: Value(
              '/api/v1/sessions/sess_01/checkpoints/chk_01/movements/mov_rejected/report',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value('{"fields":{"catatan":"test 1"}}'),
            idempotencyKey: Value('idem_op_1'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Op 2: Valid independent op
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_2_valid'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_valid'),
            endpointPath: Value(
              '/api/v1/sessions/sess_01/checkpoints/chk_01/movements/mov_valid/report',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value('{"fields":{"catatan":"test 2"}}'),
            idempotencyKey: Value('idem_op_2'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:01:00Z'),
            updatedAt: Value('2026-09-03T10:01:00Z'),
          ),
        );

        final result = await processor.processOutbox();

        expect(result.processedCount, equals(2));
        expect(result.failedCount, equals(1));
        expect(result.successCount, equals(1));

        final op1 = await db.outboxOperationsDao.getOperationById('op_1_rejected');
        expect(op1?.status, equals('FAILED'));
        expect(op1?.lastErrorCode, equals('REPORT_ALREADY_COMPLETED'));

        final op2 = await db.outboxOperationsDao.getOperationById('op_2_valid');
        expect(op2?.status, equals('SUCCESS'));
      },
    );

    test(
      'Permanent 409 Conflict transitions operation to FAILED preserving payload and error reason',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Perubahan konflik terdeteksi pada nomor segel.',
              'error_code': 'VERSION_CONFLICT',
            }),
            409,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        const payloadStr = '{"fields":{"nomor_segel":"SEAL-999"}}';

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('outbox_conflict'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_conflict'),
            endpointPath: Value(
              '/api/v1/sessions/sess_01/checkpoints/chk_01/movements/mov_01/report',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value(payloadStr),
            idempotencyKey: Value('idem_key_conflict'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();

        expect(result.success, isFalse);
        expect(result.failedCount, equals(1));

        final op = await db.outboxOperationsDao.getOperationById('outbox_conflict');
        expect(op?.status, equals('FAILED'));
        expect(op?.lastErrorCode, equals('VERSION_CONFLICT'));
        expect(op?.payloadJson, equals(payloadStr));
        expect(op?.retryCount, equals(0));
      },
    );

    test(
      'REPORT_ALREADY_COMPLETED is recognized strictly from error_code even with generic message',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Custom error message from server',
              'error_code': 'REPORT_ALREADY_COMPLETED',
            }),
            422,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('outbox_code_test'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_code_test'),
            endpointPath: Value('/api/v1/sessions/sess_01/checkpoints/chk_01/movements/mov_01/report'),
            httpMethod: Value('POST'),
            payloadJson: Value('{"fields":{"test":"1"}}'),
            idempotencyKey: Value('idem_code_test'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.failedCount, equals(1));

        final op = await db.outboxOperationsDao.getOperationById('outbox_code_test');
        expect(op?.status, equals('FAILED'));
        expect(op?.lastErrorCode, equals('REPORT_ALREADY_COMPLETED'));
      },
    );

    test(
      'Generic 422 validation error is NOT classified as REPORT_ALREADY_COMPLETED',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'The given data was invalid.',
              'errors': {'moved_quantity': ['The moved_quantity must be a number.']},
            }),
            422,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('outbox_val_err'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_val_err'),
            endpointPath: Value('/api/v1/sessions/sess_01/checkpoints/chk_01/movements/mov_01/report'),
            httpMethod: Value('POST'),
            payloadJson: Value('{"moved_quantity":"invalid"}'),
            idempotencyKey: Value('idem_val_err'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.failedCount, equals(1));

        final op = await db.outboxOperationsDao.getOperationById('outbox_val_err');
        expect(op?.status, equals('FAILED'));
        expect(op?.lastErrorCode, equals('UNPROCESSABLE_ENTITY'));
        expect(op?.lastErrorCode, isNot(equals('REPORT_ALREADY_COMPLETED')));
      },
    );

    test(
      'Dependent operation (COMPLETE_REPORT) is blocked with PARENT_DEPENDENCY_FAILED when SAVE_REPORT_DRAFT fails',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          if (options.path.contains('/report') && !options.path.contains('/complete')) {
            return ResponseBody.fromString(
              jsonEncode({
                'success': false,
                'message': 'Laporan armada yang sudah berstatus COMPLETED tidak dapat diubah lagi.',
                'error_code': 'REPORT_ALREADY_COMPLETED',
              }),
              422,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          }
          return ResponseBody.fromString('{"success":true}', 200);
        });

        // Op 1: Draft
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_draft_fails'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_dep_test'),
            endpointPath: Value('/api/v1/sessions/sess_01/checkpoints/chk_01/movements/mov_01/report'),
            httpMethod: Value('POST'),
            payloadJson: Value('{"fields":{"notes":"draft"}}'),
            idempotencyKey: Value('idem_draft_fails'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Op 2: Complete Report (dependent on Draft)
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_complete_child'),
            operationType: Value('COMPLETE_REPORT'),
            entityType: Value('report'),
            entityId: Value('rep_dep_test'),
            endpointPath: Value('/api/v1/sessions/sess_01/checkpoints/chk_01/movements/mov_01/report/complete'),
            httpMethod: Value('POST'),
            payloadJson: Value('{}'),
            idempotencyKey: Value('idem_complete_child'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:01:00Z'),
            updatedAt: Value('2026-09-03T10:01:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.failedCount, equals(2));

        final draftOp = await db.outboxOperationsDao.getOperationById('op_draft_fails');
        expect(draftOp?.status, equals('FAILED'));
        expect(draftOp?.lastErrorCode, equals('REPORT_ALREADY_COMPLETED'));

        final completeOp = await db.outboxOperationsDao.getOperationById('op_complete_child');
        expect(completeOp?.status, equals('FAILED'));
        expect(completeOp?.lastErrorCode, equals('PARENT_DEPENDENCY_FAILED'));
      },
    );

    test(
      'Failed outbox operation retains full local audit trails and entity relationships in SQLite',
      () async {
        const testRepId = 'rep_recovery_test';
        const testPhotoId = 'photo_recovery_test';
        const testFilePath = '/data/user/0/com.gtd.logistics/cache/inspection_123.jpg';

        // Seed movement first to satisfy foreign key constraint
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_01'),
            originCheckpointId: Value('chk_01'),
            movementName: Value('TB 01'),
            movementType: Value('barge'),
            status: Value('in_progress'),
          ),
        );

        // 1. Seed report in SQLite
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value(testRepId),
            sessionCheckpointId: Value('chk_01'),
            movementId: Value('mov_01'),
            status: Value('in_progress'),
            notes: Value('Pemeriksaan fisik palka'),
            isPendingSync: Value(true),
          ),
        );

        // 2. Seed dynamic report values
        await db.reportValuesDao.batchUpsertValues([
          const ReportValuesTableCompanion(
            reportId: Value(testRepId),
            fieldKey: Value('nomor_segel'),
            fieldValue: Value('SEAL-RECOVER-777'),
          ),
          const ReportValuesTableCompanion(
            reportId: Value(testRepId),
            fieldKey: Value('kondisi_barang'),
            fieldValue: Value('LENGKAP_DAN_BAIK'),
          ),
        ]);

        // 3. Seed report photo with local path
        await db.reportPhotosDao.into(db.reportPhotosTable).insert(
          const ReportPhotosTableCompanion(
            id: Value(testPhotoId),
            reportId: Value(testRepId),
            fieldKey: Value('foto_segel'),
            localFilePath: Value(testFilePath),
            uploadStatus: Value('failed'),
          ),
        );

        // 4. Seed outbox failed record
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('outbox_rec_op'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value(testRepId),
            endpointPath: Value('/api/v1/sessions/sess_01/checkpoints/chk_01/movements/mov_01/report'),
            httpMethod: Value('POST'),
            payloadJson: Value('{"fields":{"nomor_segel":"SEAL-RECOVER-777"}}'),
            filePath: Value(testFilePath),
            idempotencyKey: Value('idem_rec_777'),
            status: Value('FAILED'),
            lastErrorCode: Value('REPORT_ALREADY_COMPLETED'),
            lastErrorMessage: Value('Laporan armada yang sudah berstatus COMPLETED tidak dapat diubah lagi.'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:05:00Z'),
          ),
        );

        // 5. Query repository and DAOs to prove data is accessible
        final reportData = await db.reportsDao.getReportById(testRepId);
        expect(reportData, isNotNull);
        expect(reportData?.notes, equals('Pemeriksaan fisik palka'));

        final values = await db.reportValuesDao.getValuesForReport(testRepId);
        expect(values.length, equals(2));
        expect(values.firstWhere((v) => v.fieldKey == 'nomor_segel').fieldValue, equals('SEAL-RECOVER-777'));

        final photos = await db.reportPhotosDao.getPhotosForReport(testRepId);
        expect(photos.length, equals(1));
        expect(photos.first.localFilePath, equals(testFilePath));

        final outboxOp = await db.outboxOperationsDao.getOperationById('outbox_rec_op');
        expect(outboxOp?.status, equals('FAILED'));
        expect(outboxOp?.lastErrorCode, equals('REPORT_ALREADY_COMPLETED'));
        expect(outboxOp?.payloadJson, contains('SEAL-RECOVER-777'));
        expect(outboxOp?.filePath, equals(testFilePath));
      },
    );
  });
}
