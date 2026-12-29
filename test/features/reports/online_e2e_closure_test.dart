import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/core/network/api_response.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/online_movement_repository.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/online_report_repository.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_top_toast.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('Task 1: Over-allocation warning flow', () {
    test('ApiResponse & OnlineMovementRepository parse warnings and do not leak across requests', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8081/api/v1'));
      var callCount = 0;
      dio.httpClientAdapter = _StubAdapter((options) async {
        callCount++;
        if (callCount == 1) {
          return _jsonResponse({
            'success': true,
            'message': 'Armada fisik berhasil didaftarkan.',
            'data': {
              'id': '01M98MOVB00000000000000001',
              'session_checkpoint_id': 'cp1',
              'movement_name': 'Tongkang B',
              'movement_type': 'TONGKANG',
              'sequence': 1,
              'allocated_quantity': 600,
              'allocated_unit': 'MT',
              'status': 'in_progress',
            },
            'warnings': [
              {
                'code': 'allocation_exceeds_remaining',
                'allocated_quantity': 600,
                'remaining_unallocated': 400,
                'unit': 'MT',
                'message': 'Alokasi (600.00) melebihi sisa packing list yang belum dialokasikan (400 MT).',
              },
            ],
          }, statusCode: 201);
        }
        if (callCount == 2) {
          return _jsonResponse({
            'success': true,
            'message': 'Armada fisik berhasil didaftarkan.',
            'data': {
              'id': '01M98MOVC00000000000000002',
              'session_checkpoint_id': 'cp1',
              'movement_name': 'Tongkang C',
              'movement_type': 'TONGKANG',
              'sequence': 1,
              'allocated_quantity': 100,
              'allocated_unit': 'MT',
              'status': 'in_progress',
            },
          }, statusCode: 201);
        }
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          message: 'Network down',
        );
      });

      final api = ApiClient(baseUrl: 'http://localhost:8081/api/v1', dio: dio);
      final parsed = ApiResponse<Map<String, dynamic>>.fromJson({
        'success': true,
        'message': 'ok',
        'data': {'id': '1'},
        'warnings': [
          {
            'code': 'allocation_exceeds_remaining',
            'allocated_quantity': 600,
            'remaining_unallocated': 400,
          },
        ],
      });
      expect(parsed.warnings.length, 1);
      expect(parsed.warnings.first['allocated_quantity'], 600);
      expect(parsed.warnings.first['remaining_unallocated'], 400);

      final repo = OnlineMovementRepository(api);

      await repo.createMovement(
        id: '01M98MOVB00000000000000001',
        sessionId: 's1',
        checkpointId: 'cp1',
        movementName: 'Tongkang B',
        movementType: 'TONGKANG',
        allocatedQuantity: 600,
        allocatedUnit: 'MT',
      );
      expect(repo.lastWarnings.length, 1);
      expect(repo.lastWarnings.first['code'], 'allocation_exceeds_remaining');
      expect(repo.lastWarnings.first['allocated_quantity'], 600);
      expect(repo.lastWarnings.first['remaining_unallocated'], 400);

      // Next request with no warnings must clear previous warnings
      await repo.createMovement(
        id: '01M98MOVC00000000000000002',
        sessionId: 's1',
        checkpointId: 'cp1',
        movementName: 'Tongkang C',
        movementType: 'TONGKANG',
        allocatedQuantity: 100,
        allocatedUnit: 'MT',
      );
      expect(repo.lastWarnings, isEmpty);
    });

    testWidgets('GtdTopToast renders over-allocation warning to PIC UI', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  GtdTopToast.show(
                    context,
                    title: 'Armada ditambahkan dengan peringatan',
                    description: 'Tongkang B: Alokasi (600.00) melebihi sisa packing list yang belum dialokasikan (400 MT).',
                    icon: Icons.warning_amber_rounded,
                  );
                },
                child: const Text('Trigger'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();
      expect(find.text('Armada ditambahkan dengan peringatan'), findsOneWidget);
      expect(find.textContaining('Alokasi (600.00) melebihi sisa packing list'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      GtdTopToast.dismiss();
      await tester.pumpAndSettle();
    });
  });

  group('Task 2: Local unsent draft persistence 7-step flow', () {
    test('Saves JSON on network drop, restores across repo restart, retries with same client_event_id, and deletes on success', () async {
      final tmpDir = Directory.systemTemp.createTempSync('gtd_draft_7step_');
      addTearDown(() {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      });

      final sentKeys = <String>[];
      var shouldFail = true;

      ApiClient makeClient() {
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8081/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) async {
          final idemKey = options.headers['X-Idempotency-Key']?.toString() ?? '';
          sentKeys.add(idemKey);
          if (shouldFail) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
              message: 'Connection refused',
            );
          }
          return _jsonResponse({
            'success': true,
            'message': 'Laporan disimpan.',
            'data': {'id': 'rep1', 'version': 2},
          });
        });
        return ApiClient(baseUrl: 'http://localhost:8081/api/v1', dio: dio);
      }

      // 1-2. PIC fills form & submits when connection drops
      final repoSession1 = OnlineReportRepository(makeClient(), unsentDraftDir: tmpDir);
      await expectLater(
        repoSession1.saveReportDraft(
          sessionId: 's1',
          checkpointId: 'cp1',
          movementId: 'mov1',
          reportId: 'rep_mov1',
          actionKey: 'bongkar_mv',
          fieldValues: {'status_bongkar': 'IN_PROGRESS', 'kapasitas_tongkang': '600'},
          notes: 'Draft saat sinyal putus',
        ),
        throwsA(isA<ApiException>()),
      );

      // 3. Local JSON backup is saved on disk
      final savedFiles = tmpDir.listSync().whereType<File>().toList();
      expect(savedFiles.length, 1);

      // 4-5. Simulate app close & reopen with a brand-new repository instance
      final repoSession2 = OnlineReportRepository(makeClient(), unsentDraftDir: tmpDir);
      final restored = await repoSession2.getUnsentDraft(
        checkpointId: 'cp1',
        movementId: 'mov1',
      );
      expect(restored, isNotNull);
      expect(restored!['notes'], 'Draft saat sinyal putus');
      expect((restored['fieldValues'] as Map)['kapasitas_tongkang'], '600');

      // 6. Connection returns -> retry uses the EXACT SAME client_event_id
      shouldFail = false;
      await repoSession2.saveReportDraft(
        sessionId: 's1',
        checkpointId: 'cp1',
        movementId: 'mov1',
        reportId: 'rep_mov1',
        actionKey: 'bongkar_mv',
        fieldValues: {'status_bongkar': 'IN_PROGRESS', 'kapasitas_tongkang': '600'},
        notes: 'Draft saat sinyal putus',
      );
      expect(sentKeys.length, 2);
      expect(sentKeys[0], isNotEmpty);
      expect(sentKeys[1], equals(sentKeys[0]));

      // 7. After success, local draft JSON is deleted
      final afterSuccess = await repoSession2.getUnsentDraft(
        checkpointId: 'cp1',
        movementId: 'mov1',
      );
      expect(afterSuccess, isNull);
      expect(tmpDir.listSync().whereType<File>().toList(), isEmpty);
    });
  });
}
