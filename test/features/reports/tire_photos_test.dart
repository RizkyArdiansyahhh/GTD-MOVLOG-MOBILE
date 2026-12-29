import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/online_report_repository.dart';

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
  group('Foto Ban (tire_photos) Repository & Mapping', () {
    test('getReportByCheckpointAndMovement preserves multiple tire_photos from server', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8081/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        return _jsonResponse({
          'success': true,
          'data': {
            'id': 'rep-1',
            'version': 2,
            'status': 'in_progress',
            'values': {'license_plate': 'B 9988 TP'},
            'photos': [
              {
                'id': 'p1',
                'field_key': 'tire_photos',
                'action_key': 'detail_kendaraan',
                'photo_url': 'https://example.com/tire1.jpg',
              },
              {
                'id': 'p2',
                'field_key': 'tire_photos',
                'action_key': 'detail_kendaraan',
                'photo_url': 'https://example.com/tire2.jpg',
              },
            ],
          },
        });
      });

      final repo = OnlineReportRepository(ApiClient(dio: dio));
      final report = await repo.getReportByCheckpointAndMovement(
        'chk-3',
        'mov-3',
        sessionId: 'sess-1',
      );

      expect(report, isNotNull);
      final tirePhotos = report!.photos
          .where((p) => p.fieldKey == 'tire_photos')
          .toList();
      expect(tirePhotos.length, 2);
      expect(tirePhotos[0].remoteUrl, 'https://example.com/tire1.jpg');
      expect(tirePhotos[1].remoteUrl, 'https://example.com/tire2.jpg');
    });

    test('savePhotoMetadata sends allow_multiple=1 and preserves client_event_id on retry', () async {
      final tmpDir = await Directory.systemTemp.createTemp('tire_photo_test');
      final file = File('${tmpDir.path}/tire1.jpg')..writeAsBytesSync([1, 2, 3, 4]);

      final sentEventIds = <String>[];
      var attempt = 0;

      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8081/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        attempt++;
        final data = options.data;
        if (data is FormData) {
          final eventField = data.fields.firstWhere(
            (e) => e.key == 'client_event_id',
            orElse: () => const MapEntry('', ''),
          );
          sentEventIds.add(eventField.value);
          expect(
            data.fields.any(
              (e) =>
                  e.key == 'allow_multiple' &&
                  (e.value == 'true' || e.value == '1'),
            ),
            isTrue,
          );
        }
        if (attempt == 1) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return _jsonResponse({'success': true, 'data': {'id': 'p1'}}, statusCode: 201);
      });

      final repo = OnlineReportRepository(ApiClient(dio: dio));

      await expectLater(
        () => repo.savePhotoMetadata(
          sessionId: 'sess-1',
          checkpointId: 'chk-3',
          movementId: 'mov-3',
          reportId: 'rep-1',
          fieldKey: 'tire_photos',
          localFilePath: file.path,
          actionKey: 'detail_kendaraan',
          allowMultiple: true,
        ),
        throwsA(isA<ApiException>()),
      );

      await repo.savePhotoMetadata(
        sessionId: 'sess-1',
        checkpointId: 'chk-3',
        movementId: 'mov-3',
        reportId: 'rep-1',
        fieldKey: 'tire_photos',
        localFilePath: file.path,
        actionKey: 'detail_kendaraan',
        allowMultiple: true,
      );

      expect(sentEventIds.length, 2);
      expect(sentEventIds[0], isNotEmpty);
      expect(sentEventIds[0], sentEventIds[1]);

      await tmpDir.delete(recursive: true);
    });
  });
}
