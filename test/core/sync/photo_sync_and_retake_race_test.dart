import 'dart:convert';
import 'dart:io';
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
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('gtd_photo_test_');

    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );

    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    apiClient = ApiClient(dio: dio, initialToken: 'test_token');
    processor = OutboxProcessor(db: db, apiClient: apiClient);

    // Seed session, checkpoint, movement, and report
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_photo'),
        assignmentNo: Value('ASN-PHOTO'),
        cargoName: Value('Batubara'),
        totalQuantity: Value(1000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Test'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_photo'),
        shippingSessionId: Value('sess_photo'),
        sequence: Value(1),
        name: Value('Step 1'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );

    await db.movementsDao.insertMovement(
      const MovementsTableCompanion(
        id: Value('mov_photo'),
        originCheckpointId: Value('chk_photo'),
        movementName: Value('TB Photo'),
        movementType: Value('TONGKANG'),
        status: Value('in_progress'),
      ),
    );

    await db.reportsDao.insertReport(
      const ReportsTableCompanion(
        id: Value('rep_photo'),
        sessionCheckpointId: Value('chk_photo'),
        movementId: Value('mov_photo'),
        status: Value('in_progress'),
      ),
    );
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('Photo Sync and Retake Race Tests', () {
    test(
      'Photo upload sends multipart, commits SQLite, and deletes local file only after commit',
      () async {
        final photoFile = File('${tempDir.path}/ciqp.jpg');
        await photoFile.writeAsBytes([1, 2, 3, 4]);

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          expect(options.method, equals('POST'));
          expect(options.path, contains('/report/photos'));
          expect(options.data is FormData, isTrue);

          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Foto berhasil diunggah.',
              'data': {
                'id': 'photo_server_123',
                'field_key': 'foto_ciqp',
                'photo_url':
                    'https://storage.gtd.co.id/reports/photos/ciqp.jpg',
              },
            }),
            201,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Insert photo slot in DB
        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('photo_slot_01'),
            reportId: const Value('rep_photo'),
            fieldKey: const Value('foto_ciqp'),
            localFilePath: Value(photoFile.path),
            uploadStatus: const Value('pending'),
          ),
        );

        // Enqueue upload outbox operation
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_photo_upload'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: const Value('photo_slot_01'),
            endpointPath: const Value(
              '/api/v1/sessions/sess_photo/checkpoints/chk_photo/movements/mov_photo/report/photos',
            ),
            httpMethod: const Value('POST'),
            filePath: Value(photoFile.path),
            payloadJson: const Value('{"field_key":"foto_ciqp"}'),
            idempotencyKey: const Value('photo_idem_key'),
            status: const Value('PENDING'),
            createdAt: const Value('2026-09-03T10:00:00Z'),
            updatedAt: const Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.success, isTrue);

        // Verify outbox status in DB
        final op = await db.outboxOperationsDao.getOperationById(
          'op_photo_upload',
        );
        expect(op?.status, equals('SUCCESS'));

        // Verify photo slot updated in DB
        final slot = await db.reportPhotosDao.getPhotoBySlot(
          'rep_photo',
          'foto_ciqp',
        );
        expect(
          slot?.remoteUrl,
          equals('https://storage.gtd.co.id/reports/photos/ciqp.jpg'),
        );
        expect(slot?.uploadStatus, equals('synced'));

        // CRITICAL: Verify local file was deleted AFTER successful DB commit!
        expect(photoFile.existsSync(), isFalse);
      },
    );

    test(
      'Transaction failure after HTTP success retains local file and keeps outbox recoverable',
      () async {
        final photoFile = File('${tempDir.path}/ciqp_fail.jpg');
        await photoFile.writeAsBytes([1, 2, 3, 4]);

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Foto uploaded',
              'data': {
                'photo_url': 'https://storage.gtd.co.id/photos/fail.jpg',
              },
            }),
            201,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Install a SQLite trigger that will abort the transaction on outbox update
        await db.customStatement('''
        CREATE TRIGGER simulate_db_failure_after_upload
        BEFORE UPDATE ON outbox_operations
        WHEN NEW.id = 'op_photo_tx_fail' AND NEW.status = 'SUCCESS'
        BEGIN
          SELECT RAISE(ABORT, 'Simulated SQLite failure after HTTP upload');
        END;
      ''');

        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('photo_slot_tx_fail'),
            reportId: const Value('rep_photo'),
            fieldKey: const Value('foto_ciqp'),
            localFilePath: Value(photoFile.path),
            uploadStatus: const Value('pending'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_photo_tx_fail'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: const Value('photo_slot_tx_fail'),
            endpointPath: const Value(
              '/api/v1/sessions/sess_photo/checkpoints/chk_photo/movements/mov_photo/report/photos',
            ),
            httpMethod: const Value('POST'),
            filePath: Value(photoFile.path),
            payloadJson: const Value('{"field_key":"foto_ciqp"}'),
            idempotencyKey: const Value('photo_tx_fail_key'),
            status: const Value('PENDING'),
            createdAt: const Value('2026-09-03T10:00:00Z'),
            updatedAt: const Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.success, isFalse);

        // CRITICAL VERIFICATION:
        // 1. Local photo file MUST NOT be deleted!
        expect(photoFile.existsSync(), isTrue);

        // 2. Outbox must NOT be falsely marked SUCCESS
        final op = await db.outboxOperationsDao.getOperationById(
          'op_photo_tx_fail',
        );
        expect(op?.status, isNot(equals('SUCCESS')));

        await db.customStatement(
          'DROP TRIGGER simulate_db_failure_after_upload;',
        );
      },
    );

    test(
      'Photo retake race: Photo A in-flight finishes, but user already retook Photo B; Photo A response does NOT overwrite Photo B',
      () async {
        final fileA = File('${tempDir.path}/photo_a.jpg');
        await fileA.writeAsBytes([1, 1, 1]);

        final fileB = File('${tempDir.path}/photo_b.jpg');
        await fileB.writeAsBytes([2, 2, 2]);

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          if (options.headers['X-Idempotency-Key'] == 'idem_photo_a') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Photo A uploaded',
                'data': {
                  'photo_url': 'https://storage.gtd.co.id/photos/photo_a.jpg',
                },
              }),
              201,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          } else {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Photo B uploaded',
                'data': {
                  'photo_url': 'https://storage.gtd.co.id/photos/photo_b.jpg',
                },
              }),
              201,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
        });

        // Photo A was captured first, and its outbox operation was enqueued
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_photo_a'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: const Value('slot_photo_a_row_id'),
            endpointPath: const Value(
              '/api/v1/sessions/sess_photo/checkpoints/chk_photo/movements/mov_photo/report/photos',
            ),
            httpMethod: const Value('POST'),
            filePath: Value(fileA.path),
            payloadJson: const Value('{"field_key":"foto_ciqp"}'),
            idempotencyKey: const Value('idem_photo_a'),
            status: const Value('PENDING'),
            createdAt: const Value('2026-09-03T10:00:00Z'),
            updatedAt: const Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Now user retakes photo! Active slot in report_photos becomes Photo B with ID 'slot_photo_b_row_id'
        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('slot_photo_b_row_id'),
            reportId: const Value('rep_photo'),
            fieldKey: const Value('foto_ciqp'),
            localFilePath: Value(fileB.path),
            uploadStatus: const Value('pending'),
          ),
        );

        // Operation B is enqueued
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_photo_b'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: const Value('slot_photo_b_row_id'),
            endpointPath: const Value(
              '/api/v1/sessions/sess_photo/checkpoints/chk_photo/movements/mov_photo/report/photos',
            ),
            httpMethod: const Value('POST'),
            filePath: Value(fileB.path),
            payloadJson: const Value('{"field_key":"foto_ciqp"}'),
            idempotencyKey: const Value('idem_photo_b'),
            status: const Value('PENDING'),
            createdAt: const Value('2026-09-03T10:01:00Z'),
            updatedAt: const Value('2026-09-03T10:01:00Z'),
          ),
        );

        // Process outbox
        final result = await processor.processOutbox();
        expect(result.success, isTrue);

        // CRITICAL CHECK:
        // Active slot must be Photo B (remote url is photo_b.jpg, NOT photo_a.jpg!)
        final activeSlot = await db.reportPhotosDao.getPhotoBySlot(
          'rep_photo',
          'foto_ciqp',
        );
        expect(activeSlot?.id, equals('slot_photo_b_row_id'));
        expect(
          activeSlot?.remoteUrl,
          equals('https://storage.gtd.co.id/photos/photo_b.jpg'),
        );
      },
    );
  });
}
