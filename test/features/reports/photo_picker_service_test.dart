import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/services/photo_picker_service.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/online_report_repository.dart';
import 'package:image_picker/image_picker.dart';

class _FakeImagePicker extends ImagePicker {
  ImageSource? lastSource;
  XFile? nextFile;
  Object? nextError;
  Duration delay = Duration.zero;
  int callCount = 0;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    callCount++;
    lastSource = source;
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (nextError != null) {
      throw nextError!;
    }
    return nextFile;
  }
}

class _StubUploadAdapter implements HttpClientAdapter {
  _StubUploadAdapter(this.onFetch);
  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      onFetch(options);
}

void main() {
  group('PhotoPickerService', () {
    test('calls gallery and camera with correct ImageSource and returns XFile', () async {
      final fake = _FakeImagePicker();
      final service = PhotoPickerService(picker: fake);

      fake.nextFile = XFile('/tmp/gallery_photo.jpg');
      final galleryFile = await service.pickPhoto(source: ImageSource.gallery);
      expect(fake.lastSource, ImageSource.gallery);
      expect(galleryFile?.path, '/tmp/gallery_photo.jpg');

      fake.nextFile = XFile('/tmp/camera_photo.jpg');
      final cameraFile = await service.pickPhoto(source: ImageSource.camera);
      expect(fake.lastSource, ImageSource.camera);
      expect(cameraFile?.path, '/tmp/camera_photo.jpg');
    });

    test('cancellation returns null cleanly', () async {
      final fake = _FakeImagePicker()..nextFile = null;
      final service = PhotoPickerService(picker: fake);

      final result = await service.pickPhoto(source: ImageSource.gallery);
      expect(result, isNull);
    });

    test('prevents concurrent picker calls while already picking', () async {
      final fake = _FakeImagePicker()
        ..delay = const Duration(milliseconds: 50)
        ..nextFile = XFile('/tmp/first.jpg');
      final service = PhotoPickerService(picker: fake);

      final f1 = service.pickPhoto(source: ImageSource.gallery);
      final f2 = service.pickPhoto(source: ImageSource.gallery);

      final results = await Future.wait([f1, f2]);
      expect(fake.callCount, 1);
      expect(results[0]?.path, '/tmp/first.jpg');
      expect(results[1], isNull);
    });

    test('maps permission denial and unavailable camera to informative PhotoPickerException', () async {
      final fake = _FakeImagePicker();
      final service = PhotoPickerService(picker: fake);

      fake.nextError = PlatformException(code: 'camera_access_denied');
      await expectLater(
        service.pickPhoto(source: ImageSource.camera),
        throwsA(
          isA<PhotoPickerException>().having(
            (e) => e.message,
            'message',
            contains('Izin akses kamera ditolak'),
          ),
        ),
      );

      fake.nextError = PlatformException(code: 'camera_unavailable');
      await expectLater(
        service.pickPhoto(source: ImageSource.camera),
        throwsA(
          isA<PhotoPickerException>().having(
            (e) => e.message,
            'message',
            contains('Kamera tidak tersedia'),
          ),
        ),
      );
    });

    testWidgets('showPhotoSourcePicker lets user choose Camera or Gallery', (tester) async {
      ImageSource? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  chosen = await showPhotoSourcePicker(context);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Kamera (Ambil Foto)'), findsOneWidget);
      expect(find.text('Pilih dari Galeri'), findsOneWidget);

      await tester.tap(find.text('Pilih dari Galeri'));
      await tester.pumpAndSettle();
      expect(chosen, ImageSource.gallery);
    });
  });

  group('Upload Integration with Real Picked File', () {
    test('OnlineReportRepository.savePhotoMetadata uploads real file via multipart without duplication', () async {
      final tmpDir = Directory.systemTemp.createTempSync('gtd_photo_upload_');
      addTearDown(() {
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      });
      final realFile = File('${tmpDir.path}/picked_real.png')
        ..writeAsBytesSync([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

      var uploadCount = 0;
      String? uploadedEndpoint;
      String? idempotencyKey;

      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8081/api/v1'));
      dio.httpClientAdapter = _StubUploadAdapter((options) async {
        uploadCount++;
        uploadedEndpoint = options.path;
        idempotencyKey = options.headers['X-Idempotency-Key']?.toString();
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'Foto berhasil diunggah.',
            'data': {'id': 'photo_1'},
          }),
          201,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final api = ApiClient(baseUrl: 'http://127.0.0.1:8081/api/v1', dio: dio);
      final repo = OnlineReportRepository(api);

      await repo.savePhotoMetadata(
        sessionId: 's1',
        checkpointId: 'cp1',
        movementId: 'mov1',
        reportId: 'rep_mov1',
        fieldKey: 'foto_sandar_longside',
        localFilePath: realFile.path,
        actionKey: 'sandar_longside',
      );

      expect(uploadCount, 1);
      expect(
        uploadedEndpoint,
        '/sessions/s1/checkpoints/cp1/movements/mov1/report/photos',
      );
      expect(idempotencyKey, isNotNull);
      expect(idempotencyKey, isNotEmpty);
    });
  });
}
