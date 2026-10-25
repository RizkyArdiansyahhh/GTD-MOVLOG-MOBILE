import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/offline_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';
import 'package:gtd_mobile_app/features/reports/presentation/widgets/discharge_progress_logger_widget.dart';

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

ResponseBody _jsonResponse(Map<String, dynamic> data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late AppDatabase db;
  late Dio dio;
  late ApiClient apiClient;
  late OfflineReportRepository repository;
  late Future<ResponseBody> Function(RequestOptions options) responseHandler;

  const sessionId = 'SES-TEST-001';
  const checkpointId = 'CP-001';
  const movementId = 'MOV-001';
  const reportId = 'REP-001';

  setUp(() async {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );

    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    dio.httpClientAdapter = MockHttpClientAdapter((options) async {
      return responseHandler(options);
    });

    apiClient = ApiClient(baseUrl: ApiClient.defaultBaseUrl, dio: dio);
    repository = OfflineReportRepository(db, apiClient: apiClient);

    // Seed master prerequisites in SQLite
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value(sessionId),
        assignmentNo: Value('TRK-001'),
        customerName: Value('PT Nickel Miner'),
        cargoName: Value('Nickel Ore'),
        totalQuantity: Value(1000.0),
        unit: Value('TON'),
        status: Value('in_transit'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value(checkpointId),
        shippingSessionId: Value(sessionId),
        name: Value('Kapal'),
        sequence: Value(1),
        status: Value('in_progress'),
        templateSnapshot: Value('{"template_id": 1, "fields": []}'),
      ),
    );

    await db.movementsDao.insertMovement(
      const MovementsTableCompanion(
        id: Value(movementId),
        originCheckpointId: Value(checkpointId),
        movementName: Value('Tongkang Bahari 01'),
        movementType: Value('TRANSFER'),
        sequence: Value(1),
        status: Value('in_progress'),
        allocatedQuantity: Value(1000.0),
      ),
    );

    await db.reportsDao.insertReport(
      ReportsTableCompanion(
        id: const Value(reportId),
        sessionCheckpointId: const Value(checkpointId),
        movementId: const Value(movementId),
        status: const Value('in_progress'),
        version: const Value(1),
        isPendingSync: const Value(false),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Discharge Progress Pull Tests', () {
    test('Mobile pulls discharge progress logs recorded on Web and saves to SQLite', () async {
      responseHandler = (options) async {
        if (options.path.contains('/discharge-progress')) {
          return _jsonResponse({
            'success': true,
            'message': 'Riwayat progress pembongkaran berhasil diambil.',
            'data': {
              'logs': [
                {
                  'id': 'LOG-WEB-001',
                  'quantity': 250.0,
                  'event_at': '2026-10-25T10:00:00.000Z',
                  'notes': 'Bongkar Palka 1 via Web Admin',
                  'client_event_id': 'DP-WEB-001',
                  'created_by': {'id': '1', 'name': 'Super Admin'},
                  'created_at': '2026-10-25T10:05:00.000Z',
                },
                {
                  'id': 'LOG-WEB-002',
                  'quantity': 350.0,
                  'event_at': '2026-10-25T11:00:00.000Z',
                  'notes': 'Bongkar Palka 2 via Web Admin',
                  'client_event_id': 'DP-WEB-002',
                  'created_by': {'id': '1', 'name': 'Super Admin'},
                  'created_at': '2026-10-25T11:05:00.000Z',
                },
              ],
              'total_quantity': 600.0,
            },
          });
        }
        return _jsonResponse({'success': false}, statusCode: 404);
      };

      // Pull from server
      await repository.refreshDischargeProgress(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: movementId,
      );

      // Verify records in SQLite
      final localLogs = await repository.getDischargeProgressLogs(movementId);
      expect(localLogs.length, 2);

      final totalQty = localLogs.fold<double>(0.0, (sum, l) => sum + l.quantity);
      expect(totalQty, 600.0);

      final log1 = localLogs.firstWhere((l) => l.id == 'LOG-WEB-001');
      expect(log1.quantity, 250.0);
      expect(log1.notes, 'Bongkar Palka 1 via Web Admin');
      expect(log1.isPendingSync, false);
      expect(log1.createdBy, 'Super Admin');

      final log2 = localLogs.firstWhere((l) => l.id == 'LOG-WEB-002');
      expect(log2.quantity, 350.0);
      expect(log2.notes, 'Bongkar Palka 2 via Web Admin');
      expect(log2.isPendingSync, false);
    });

    test('Pull offline or network error retains local SQLite logs intact', () async {
      // Seed a local log in SQLite first
      await db.dischargeProgressLogsDao.insertLog(
        DischargeProgressLogsTableCompanion(
          id: const Value('LOG-LOCAL-001'),
          shippingSessionId: const Value(sessionId),
          movementId: const Value(movementId),
          reportId: const Value(reportId),
          quantity: const Value(120.0),
          eventAt: const Value('2026-10-25T08:00:00Z'),
          notes: const Value('Local log before offline pull'),
          isPendingSync: const Value(false),
        ),
      );

      // Handler throws DioException for network timeout
      responseHandler = (options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
          error: 'Connection timeout',
        );
      };

      // Should complete without unhandled exception
      await repository.refreshDischargeProgress(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: movementId,
      );

      // Local log must still be intact
      final localLogs = await repository.getDischargeProgressLogs(movementId);
      expect(localLogs.length, 1);
      expect(localLogs.first.id, 'LOG-LOCAL-001');
      expect(localLogs.first.quantity, 120.0);
    });

    test('Pending local logs (isPendingSync: true) are preserved and not overwritten', () async {
      // Insert a pending local log (entered offline by field worker)
      await db.dischargeProgressLogsDao.insertLog(
        DischargeProgressLogsTableCompanion(
          id: const Value('LOG-PENDING-LOCAL'),
          shippingSessionId: const Value(sessionId),
          movementId: const Value(movementId),
          reportId: const Value(reportId),
          quantity: const Value(80.0),
          eventAt: const Value('2026-10-25T09:00:00Z'),
          notes: const Value('Draft dirty local log'),
          clientEventId: const Value('DP-OFFLINE-UNIQUE-999'),
          isPendingSync: const Value(true),
        ),
      );

      // Server returns logs from Web (which does NOT include our pending log yet)
      responseHandler = (options) async {
        return _jsonResponse({
          'success': true,
          'message': 'OK',
          'data': {
            'logs': [
              {
                'id': 'LOG-WEB-NEW',
                'quantity': 300.0,
                'event_at': '2026-10-25T09:30:00Z',
                'notes': 'Recorded by Web PIC',
                'client_event_id': 'DP-WEB-NEW',
                'created_by': {'id': '2', 'name': 'Staff Kantor'},
              },
            ],
            'total_quantity': 300.0,
          },
        });
      };

      await repository.refreshDischargeProgress(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: movementId,
      );

      // Must now contain BOTH the preserved pending local log AND the newly pulled server log
      final localLogs = await repository.getDischargeProgressLogs(movementId);
      expect(localLogs.length, 2);

      final pendingLog = localLogs.firstWhere((l) => l.id == 'LOG-PENDING-LOCAL');
      expect(pendingLog.quantity, 80.0);
      expect(pendingLog.isPendingSync, true); // Still pending!
      expect(pendingLog.notes, 'Draft dirty local log');

      final serverLog = localLogs.firstWhere((l) => l.id == 'LOG-WEB-NEW');
      expect(serverLog.quantity, 300.0);
      expect(serverLog.isPendingSync, false);
      expect(serverLog.createdBy, 'Staff Kantor');
    });

    test('Matching clientEventId marks pending local log as confirmed/synced', () async {
      // Local has a log with clientEventId and isPendingSync: true
      await db.dischargeProgressLogsDao.insertLog(
        DischargeProgressLogsTableCompanion(
          id: const Value('LOG-TO-CONFIRM'),
          shippingSessionId: const Value(sessionId),
          movementId: const Value(movementId),
          reportId: const Value(reportId),
          quantity: const Value(150.0),
          eventAt: const Value('2026-10-25T10:00:00Z'),
          clientEventId: const Value('DP-CLIENT-CONFIRM-123'),
          isPendingSync: const Value(true),
        ),
      );

      // Server response includes the same client_event_id
      responseHandler = (options) async {
        return _jsonResponse({
          'success': true,
          'data': {
            'logs': [
              {
                'id': 'LOG-TO-CONFIRM',
                'quantity': 150.0,
                'event_at': '2026-10-25T10:00:00Z',
                'client_event_id': 'DP-CLIENT-CONFIRM-123',
                'created_by': {'id': '1', 'name': 'Field Worker'},
              },
            ],
            'total_quantity': 150.0,
          },
        });
      };

      await repository.refreshDischargeProgress(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: movementId,
      );

      final localLogs = await repository.getDischargeProgressLogs(movementId);
      expect(localLogs.length, 1);
      expect(localLogs.first.isPendingSync, false); // Successfully marked confirmed!
      expect(localLogs.first.syncedAt, isNotNull);
    });

    testWidgets('DischargeProgressLoggerWidget displays logs pulled from server', (tester) async {
      // Seed initial server logs
      responseHandler = (options) async {
        if (options.path.contains('/discharge-progress')) {
          return _jsonResponse({
            'success': true,
            'data': {
              'logs': [
                {
                  'id': 'LOG-WEB-WIDGET',
                  'quantity': 450.0,
                  'event_at': '2026-10-25T12:00:00Z',
                  'notes': 'Bongkar siang 450T',
                  'client_event_id': 'DP-WIDGET-01',
                  'created_by': {'id': '1', 'name': 'Petugas Lapangan'},
                },
              ],
              'total_quantity': 450.0,
            },
          });
        }
        return _jsonResponse({'success': false}, statusCode: 404);
      };

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: DischargeProgressLoggerWidget(
                sessionId: sessionId,
                checkpointId: checkpointId,
                movementId: movementId,
                allocatedQuantity: 1000.0,
                unit: 'TON',
                enabled: true,
              ),
            ),
          ),
        ),
      );

      // Allow microtask in initState and stream updates to settle
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      // Widget should display progress: 450.0 / 1000.0 TON (45.0%)
      expect(find.text('450.0 / 1000.0 TON'), findsOneWidget);
      expect(find.text('45.0%'), findsOneWidget);

      // Unmount widget tree to cancel stream and flush Drift's internal markAsClosed timer
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  });
}
