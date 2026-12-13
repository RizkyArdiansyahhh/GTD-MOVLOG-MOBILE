import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';

class _CapturingAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    return ResponseBody.fromString(
      '{"success":true,"data":{}}',
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('ApiClient sends X-App-Version header on requests', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
    final adapter = _CapturingAdapter();
    dio.httpClientAdapter = adapter;

    final client = ApiClient(baseUrl: 'https://example.test/api/v1', dio: dio);
    await client.get('/health');

    expect(adapter.lastOptions?.headers['X-App-Version'], ApiClient.appVersion);
  });
}
