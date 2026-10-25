import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_assignment_repository.dart';
import 'package:gtd_mobile_app/features/dashboard/data/repositories/offline_dashboard_repository.dart';

class MockHttpHandlerAdapter implements HttpClientAdapter {
  MockHttpHandlerAdapter(this.handler);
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
  late OfflineAssignmentRepository assignmentRepo;
  late OfflineDashboardRepository dashboardRepo;
  late Future<ResponseBody> Function(RequestOptions options) httpHandler;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    dio.httpClientAdapter = MockHttpHandlerAdapter((options) async {
      return httpHandler(options);
    });
    apiClient = ApiClient(dio: dio, initialToken: 'test_token');
    assignmentRepo = OfflineAssignmentRepository(db, apiClient: apiClient);
    dashboardRepo = OfflineDashboardRepository(
      db: db,
      apiClient: apiClient,
      assignmentRepository: assignmentRepo,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('OfflineDashboardRepository Unit & Offline Tests', () {
    test(
      '1. Online pull & Drift aggregation: Pulls live sessions into Drift and computes DashboardSummary',
      () async {
        httpHandler = (options) async {
          expect(options.path, contains('/sessions'));
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Sessions retrieved successfully.',
              'data': [
                {
                  'id': 'sess_01',
                  'assignment_no': 'SES-1001',
                  'status': 'in_transit',
                  'cargo_name': 'Batubara',
                  'total_quantity': 10000.0,
                  'unit': 'MT',
                  'customer': {'id': 'cust_01', 'name': 'PT Adaro'},
                  'checkpoints': [],
                  'units': [],
                },
                {
                  'id': 'sess_02',
                  'assignment_no': 'SES-1002',
                  'status': 'in_transit',
                  'cargo_name': 'Nikel Ore',
                  'total_quantity': 5000.0,
                  'unit': 'MT',
                  'customer': {'id': 'cust_02', 'name': 'PT Vale'},
                  'checkpoints': [],
                  'units': [],
                },
                {
                  'id': 'sess_03',
                  'assignment_no': 'SES-1003',
                  'status': 'delivered',
                  'cargo_name': 'Bauksit',
                  'total_quantity': 2000.0,
                  'unit': 'MT',
                  'customer': {'id': 'cust_03', 'name': 'PT Antam'},
                  'checkpoints': [],
                  'units': [],
                },
                {
                  'id': 'sess_04',
                  'assignment_no': 'SES-1004',
                  'status': 'pending',
                  'cargo_name': 'Pasir Besi',
                  'total_quantity': 8000.0,
                  'unit': 'MT',
                  'customer': {'id': 'cust_04', 'name': 'PT Krakatau'},
                  'checkpoints': [],
                  'units': [],
                },
              ],
              'meta': {'current_page': 1, 'last_page': 1, 'total': 4},
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        final summary = await dashboardRepo.getDashboardSummary();

        expect(summary.totalShipments, equals(4));
        expect(summary.inTransitCount, equals(2));
        expect(summary.deliveredTodayCount, equals(1));
        expect(summary.pendingPickupCount, equals(1));
        expect(summary.assignedDeliveriesCount, equals(4));
        expect(summary.completedDeliveriesCount, equals(1));

        // Verify recent activities derived from Drift
        final activities = await dashboardRepo.getRecentActivities();
        expect(activities.length, equals(4));
        expect(activities.any((a) => a.waybillNumber == 'SES-1001'), isTrue);
        expect(activities.any((a) => a.waybillNumber == 'SES-1002'), isTrue);
      },
    );

    test(
      '2. Offline fallback: Serves cached metrics from Drift SQLite when network is disconnected',
      () async {
        // Pre-populate Drift DB
        await db
            .into(db.shippingSessionsTable)
            .insert(
              ShippingSessionsTableCompanion.insert(
                id: 'cached_sess_01',
                assignmentNo: 'SES-OFFLINE-01',
                cargoName: 'Semen Curah',
                totalQuantity: 15000,
                unit: 'TON',
                status: 'in_transit',
                customerName: 'PT Semen Gresik',
              ),
            );
        await db
            .into(db.shippingSessionsTable)
            .insert(
              ShippingSessionsTableCompanion.insert(
                id: 'cached_sess_02',
                assignmentNo: 'SES-OFFLINE-02',
                cargoName: 'Klinker',
                totalQuantity: 8000,
                unit: 'TON',
                status: 'completed',
                customerName: 'PT Solusi Bangun',
              ),
            );

        // Network error
        httpHandler = (options) async {
          throw DioException(
            requestOptions: options,
            error: 'No internet connection',
            type: DioExceptionType.connectionError,
          );
        };

        final summary = await dashboardRepo.getDashboardSummary();

        expect(summary.totalShipments, equals(2));
        expect(summary.inTransitCount, equals(1));
        expect(summary.completedDeliveriesCount, equals(1));
        expect(summary.pendingPickupCount, equals(0));

        final activities = await dashboardRepo.getRecentActivities();
        expect(activities.length, equals(2));
        expect(activities.first.waybillNumber, equals('SES-OFFLINE-01'));
      },
    );

    test(
      '3. Empty state: Returns zero counts and empty list when no sessions exist',
      () async {
        httpHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'No sessions found.',
              'data': [],
              'meta': {'current_page': 1, 'last_page': 1, 'total': 0},
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        final summary = await dashboardRepo.getDashboardSummary();

        expect(summary.totalShipments, equals(0));
        expect(summary.inTransitCount, equals(0));
        expect(summary.completedDeliveriesCount, equals(0));
        expect(summary.pendingPickupCount, equals(0));

        final activities = await dashboardRepo.getRecentActivities();
        expect(activities, isEmpty);
      },
    );

    test(
      '4. deliveredTodayCount: counts sessions delivered today, excludes delivered yesterday',
      () async {
        final fixedNow = DateTime(2026, 9, 4, 14, 30);
        final customRepo = OfflineDashboardRepository(
          db: db,
          apiClient: apiClient,
          assignmentRepository: assignmentRepo,
          clock: () => fixedNow,
        );

        // Disconnect HTTP so it reads directly from Drift
        httpHandler = (options) async => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );

        // 1. Delivered today (2026-09-04 10:00:00)
        await db.shippingSessionsDao.upsertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_today'),
            assignmentNo: Value('TRK-TODAY'),
            cargoName: Value('Kargo Hari Ini'),
            totalQuantity: Value(1.0),
            unit: Value('Unit'),
            status: Value('delivered'),
            customerName: Value('PT Pelanggan'),
            syncedAt: Value('2026-09-04T10:00:00.000Z'),
          ),
        );

        // 2. Delivered yesterday (2026-09-03 16:00:00)
        await db.shippingSessionsDao.upsertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_yesterday'),
            assignmentNo: Value('TRK-YESTERDAY'),
            cargoName: Value('Kargo Kemarin'),
            totalQuantity: Value(1.0),
            unit: Value('Unit'),
            status: Value('delivered'),
            customerName: Value('PT Pelanggan'),
            syncedAt: Value('2026-09-03T16:00:00.000Z'),
          ),
        );

        // 3. In-transit today (2026-09-04 11:00:00)
        await db.shippingSessionsDao.upsertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_intransit_today'),
            assignmentNo: Value('TRK-INTRANSIT'),
            cargoName: Value('Kargo In Transit'),
            totalQuantity: Value(1.0),
            unit: Value('Unit'),
            status: Value('in_transit'),
            customerName: Value('PT Pelanggan'),
            syncedAt: Value('2026-09-04T11:00:00.000Z'),
          ),
        );

        final summary = await customRepo.getDashboardSummary();

        expect(summary.totalShipments, equals(3));
        expect(summary.inTransitCount, equals(1));
        expect(
          summary.completedDeliveriesCount,
          equals(2),
        ); // both delivered sessions
        expect(
          summary.deliveredTodayCount,
          equals(1),
        ); // ONLY the one delivered today!
      },
    );

    test(
      '5. deliveredTodayCount: multiple delivered sessions across different dates',
      () async {
        final fixedNow = DateTime(2026, 9, 4, 12, 0);
        final customRepo = OfflineDashboardRepository(
          db: db,
          apiClient: apiClient,
          assignmentRepository: assignmentRepo,
          clock: () => fixedNow,
        );

        httpHandler = (options) async => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );

        // 2 delivered today
        await db.shippingSessionsDao.upsertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_today_1'),
            assignmentNo: Value('TRK-TODAY-1'),
            cargoName: Value('Kargo 1'),
            totalQuantity: Value(1.0),
            unit: Value('Unit'),
            status: Value('completed'),
            customerName: Value('PT Pelanggan'),
            syncedAt: Value('2026-09-04T08:00:00.000Z'),
          ),
        );
        await db.shippingSessionsDao.upsertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_today_2'),
            assignmentNo: Value('TRK-TODAY-2'),
            cargoName: Value('Kargo 2'),
            totalQuantity: Value(1.0),
            unit: Value('Unit'),
            status: Value('delivered'),
            customerName: Value('PT Pelanggan'),
            syncedAt: Value('2026-09-04T11:30:00.000Z'),
          ),
        );

        // 3 delivered in the past
        await db.shippingSessionsDao.upsertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_past_1'),
            assignmentNo: Value('TRK-PAST-1'),
            cargoName: Value('Kargo 3'),
            totalQuantity: Value(1.0),
            unit: Value('Unit'),
            status: Value('delivered'),
            customerName: Value('PT Pelanggan'),
            syncedAt: Value('2026-09-01T10:00:00.000Z'),
          ),
        );
        await db.shippingSessionsDao.upsertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_past_2'),
            assignmentNo: Value('TRK-PAST-2'),
            cargoName: Value('Kargo 4'),
            totalQuantity: Value(1.0),
            unit: Value('Unit'),
            status: Value('delivered'),
            customerName: Value('PT Pelanggan'),
            syncedAt: Value('2026-08-28T15:00:00.000Z'),
          ),
        );

        final summary = await customRepo.getDashboardSummary();

        expect(summary.totalShipments, equals(4));
        expect(summary.completedDeliveriesCount, equals(4));
        expect(
          summary.deliveredTodayCount,
          equals(2),
        ); // Exactly the 2 delivered today
      },
    );

    test('6. deliveredTodayCount: timezone date boundary behavior', () async {
      // Test near midnight boundary in local time
      // 2026-09-04 23:59:00 local time
      final fixedNow = DateTime(2026, 9, 4, 23, 59);
      final customRepo = OfflineDashboardRepository(
        db: db,
        apiClient: apiClient,
        assignmentRepository: assignmentRepo,
        clock: () => fixedNow,
      );

      httpHandler = (options) async => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );

      // Completed on 2026-09-04 00:01:00 local time
      final todayStart = DateTime(2026, 9, 4, 0, 1).toUtc().toIso8601String();
      // Completed on 2026-09-05 00:01:00 local time (tomorrow)
      final tomorrowStart = DateTime(
        2026,
        9,
        5,
        0,
        1,
      ).toUtc().toIso8601String();

      await db.shippingSessionsDao.upsertSession(
        ShippingSessionsTableCompanion(
          id: const Value('sess_today_boundary'),
          assignmentNo: const Value('TRK-BOUNDARY-1'),
          cargoName: const Value('Kargo Boundary'),
          totalQuantity: const Value(1.0),
          unit: const Value('Unit'),
          status: const Value('delivered'),
          customerName: const Value('PT Pelanggan'),
          syncedAt: Value(todayStart),
        ),
      );

      await db.shippingSessionsDao.upsertSession(
        ShippingSessionsTableCompanion(
          id: const Value('sess_tomorrow_boundary'),
          assignmentNo: const Value('TRK-BOUNDARY-2'),
          cargoName: const Value('Kargo Boundary Tomorrow'),
          totalQuantity: const Value(1.0),
          unit: const Value('Unit'),
          status: const Value('delivered'),
          customerName: const Value('PT Pelanggan'),
          syncedAt: Value(tomorrowStart),
        ),
      );

      final summary = await customRepo.getDashboardSummary();
      expect(
        summary.deliveredTodayCount,
        equals(1),
      ); // Only today, not tomorrow
    });
  });
}
