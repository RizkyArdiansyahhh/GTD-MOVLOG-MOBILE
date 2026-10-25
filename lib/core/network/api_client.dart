import 'dart:io';
import 'package:dio/dio.dart';

import 'api_config.dart';
import 'api_exception.dart';
import 'api_response.dart';

/// Clean HTTP abstraction for GTD REST API communication.
class ApiClient {
  ApiClient({String? baseUrl, Dio? dio, String? initialToken})
    : _baseUrl = ApiConfig.normalizeBaseUrl(baseUrl ?? defaultBaseUrl),
      _token = initialToken,
      _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: ApiConfig.normalizeBaseUrl(baseUrl ?? defaultBaseUrl),
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: {'Accept': 'application/json'},
            ),
          );

  static String get defaultBaseUrl => ApiConfig.resolveBaseUrl();

  final String _baseUrl;
  final Dio _dio;
  String? _token;

  String get baseUrl => _baseUrl;
  String? get authToken => _token;

  void setAuthToken(String? token) {
    _token = token;
  }

  Options _buildOptions({
    Map<String, dynamic>? headers,
    String? idempotencyKey,
  }) {
    final mergedHeaders = <String, dynamic>{
      'Accept': 'application/json',
      if (_token != null && _token!.isNotEmpty)
        'Authorization': 'Bearer $_token',
      if (idempotencyKey != null && idempotencyKey.isNotEmpty)
        'X-Idempotency-Key': idempotencyKey,
      ...?headers,
    };
    return Options(headers: mergedHeaders);
  }

  String _normalizeEndpoint(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    final base = _dio.options.baseUrl;
    if ((base.endsWith('/api/v1') || base.endsWith('/api/v1/')) &&
        path.startsWith('/api/v1/')) {
      return path.substring('/api/v1'.length);
    }
    return path;
  }

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    T Function(dynamic data)? fromData,
  }) async {
    try {
      final response = await _dio.get(
        _normalizeEndpoint(path),
        queryParameters: queryParameters,
        options: _buildOptions(headers: headers),
      );
      return _normalizeResponse<T>(response, fromData);
    } on DioException catch (e) {
      throw _normalizeDioException(e);
    } catch (e) {
      throw ApiException(message: e.toString(), isNetworkError: true);
    }
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? headers,
    String? idempotencyKey,
    T Function(dynamic data)? fromData,
  }) async {
    try {
      final response = await _dio.post(
        _normalizeEndpoint(path),
        data: data,
        options: _buildOptions(
          headers: headers,
          idempotencyKey: idempotencyKey,
        ),
      );
      return _normalizeResponse<T>(response, fromData);
    } on DioException catch (e) {
      throw _normalizeDioException(e);
    } catch (e) {
      throw ApiException(message: e.toString(), isNetworkError: true);
    }
  }

  Future<ApiResponse<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? headers,
    String? idempotencyKey,
    T Function(dynamic data)? fromData,
  }) async {
    try {
      final response = await _dio.patch(
        _normalizeEndpoint(path),
        data: data,
        options: _buildOptions(
          headers: headers,
          idempotencyKey: idempotencyKey,
        ),
      );
      return _normalizeResponse<T>(response, fromData);
    } on DioException catch (e) {
      throw _normalizeDioException(e);
    } catch (e) {
      throw ApiException(message: e.toString(), isNetworkError: true);
    }
  }

  Future<ApiResponse<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? headers,
    String? idempotencyKey,
    T Function(dynamic data)? fromData,
  }) async {
    try {
      final response = await _dio.put(
        _normalizeEndpoint(path),
        data: data,
        options: _buildOptions(
          headers: headers,
          idempotencyKey: idempotencyKey,
        ),
      );
      return _normalizeResponse<T>(response, fromData);
    } on DioException catch (e) {
      throw _normalizeDioException(e);
    } catch (e) {
      throw ApiException(message: e.toString(), isNetworkError: true);
    }
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? headers,
    String? idempotencyKey,
    T Function(dynamic data)? fromData,
  }) async {
    try {
      final response = await _dio.delete(
        _normalizeEndpoint(path),
        data: data,
        options: _buildOptions(
          headers: headers,
          idempotencyKey: idempotencyKey,
        ),
      );
      return _normalizeResponse<T>(response, fromData);
    } on DioException catch (e) {
      throw _normalizeDioException(e);
    } catch (e) {
      throw ApiException(message: e.toString(), isNetworkError: true);
    }
  }

  Future<ApiResponse<T>> postMultipart<T>(
    String path, {
    required String filePath,
    required String fieldKey,
    String? caption,
    String? takenAt,
    String? actionKey,
    String? clientEventId,
    bool? allowMultiple,
    double? latitude,
    double? longitude,
    String? capturedAt,
    Map<String, dynamic>? headers,
    String? idempotencyKey,
    T Function(dynamic data)? fromData,
  }) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      throw ApiException(
        message: 'Local photo file does not exist at path: $filePath',
        isNetworkError: false,
      );
    }

    try {
      final fileName = file.uri.pathSegments.last;
      final formData = FormData.fromMap({
        'photo': await MultipartFile.fromFile(filePath, filename: fileName),
        'field_key': fieldKey,
        if (caption != null && caption.isNotEmpty) 'caption': caption,
        if (takenAt != null && takenAt.isNotEmpty) 'taken_at': takenAt,
        if (capturedAt != null && capturedAt.isNotEmpty) 'captured_at': capturedAt,
        if (actionKey != null && actionKey.isNotEmpty) 'action_key': actionKey,
        if (clientEventId != null && clientEventId.isNotEmpty)
          'client_event_id': clientEventId,
        if (allowMultiple != null) 'allow_multiple': allowMultiple,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      });

      final response = await _dio.post(
        _normalizeEndpoint(path),
        data: formData,
        options: _buildOptions(
          headers: headers,
          idempotencyKey: idempotencyKey,
        ),
      );
      return _normalizeResponse<T>(response, fromData);
    } on DioException catch (e) {
      throw _normalizeDioException(e);
    } catch (e) {
      throw ApiException(message: e.toString(), isNetworkError: true);
    }
  }

  ApiResponse<T> _normalizeResponse<T>(
    Response response,
    T Function(dynamic data)? fromData,
  ) {
    if (response.data is Map<String, dynamic>) {
      return ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        fromData,
      );
    }
    return ApiResponse<T>(
      success:
          response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300,
      message: response.statusMessage ?? '',
      data: response.data as T?,
    );
  }

  ApiException _normalizeDioException(DioException e) {
    final response = e.response;
    if (response == null) {
      return ApiException(
        message: e.message ?? 'Network connection error.',
        isNetworkError: true,
      );
    }

    final statusCode = response.statusCode;
    String message = 'HTTP $statusCode error.';
    String? errorCode;
    dynamic errors;
    int? retryAfterSeconds;

    final retryAfterHeader = response.headers.value('retry-after');
    if (retryAfterHeader != null) {
      retryAfterSeconds = int.tryParse(retryAfterHeader.trim());
    }

    if (response.data is Map<String, dynamic>) {
      final data = response.data as Map<String, dynamic>;
      message = data['message'] as String? ?? message;
      errorCode = data['error_code'] as String?;
      errors = data['errors'];
    } else if (response.data is String) {
      message = response.data as String;
    }

    return ApiException(
      statusCode: statusCode,
      errorCode: errorCode,
      message: message,
      errors: errors,
      isNetworkError: false,
      retryAfterSeconds: retryAfterSeconds,
    );
  }
}
