import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';

import '../constants/error_constants.dart';
import 'api_config.dart';
import 'api_exception.dart';
import 'api_response.dart';

/// Clean HTTP abstraction for GTD REST API communication.
class ApiClient {
  ApiClient({
    String? baseUrl,
    Dio? dio,
    String? initialToken,
    void Function(ApiException exception)? onUnauthorized,
  }) : _baseUrl = ApiConfig.normalizeBaseUrl(baseUrl ?? defaultBaseUrl),
       _token = initialToken,
       _onUnauthorized = onUnauthorized,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: ApiConfig.normalizeBaseUrl(baseUrl ?? defaultBaseUrl),
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 15),
               headers: {
                 'Accept': 'application/json',
                 'X-App-Version': appVersion,
               },
             ),
           );

  static const String appVersion = '1.0.0';
  static String get defaultBaseUrl => ApiConfig.resolveBaseUrl();

  final String _baseUrl;
  final Dio _dio;
  void Function(ApiException exception)? _onUnauthorized;
  String? _token;

  String get baseUrl => _baseUrl;
  String? get authToken => _token;

  void setAuthToken(String? token) {
    _token = token;
  }

  void setOnUnauthorizedCallback(
    void Function(ApiException exception)? callback,
  ) {
    _onUnauthorized = callback;
  }

  Options _buildOptions({
    Map<String, dynamic>? headers,
    String? idempotencyKey,
  }) {
    final mergedHeaders = <String, dynamic>{
      'Accept': 'application/json',
      'X-App-Version': appVersion,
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

  /// Downloads binary bytes (e.g., PDF export) using the authenticated Dio client.
  Future<List<int>> downloadBytes(String path) async {
    try {
      final opts = _buildOptions(
        headers: const {'Accept': 'application/pdf, application/json'},
      );
      final response = await _dio.get<List<int>>(
        _normalizeEndpoint(path),
        options: opts.copyWith(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 45),
        ),
      );
      return response.data ?? const <int>[];
    } on DioException catch (e) {
      final raw = e.response?.data;
      if (raw is List<int> && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(utf8.decode(raw));
          if (decoded is Map && decoded['message'] != null) {
            throw ApiException(
              message: decoded['message'].toString(),
              statusCode: e.response?.statusCode,
            );
          }
        } catch (err) {
          if (err is ApiException) rethrow;
        }
      }
      throw _normalizeDioException(e);
    } catch (e) {
      if (e is ApiException) rethrow;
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
    String? dischargeSessionId,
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
        if (capturedAt != null && capturedAt.isNotEmpty)
          'captured_at': capturedAt,
        if (actionKey != null && actionKey.isNotEmpty) 'action_key': actionKey,
        if (clientEventId != null && clientEventId.isNotEmpty)
          'client_event_id': clientEventId,
        if (allowMultiple != null) 'allow_multiple': allowMultiple,
        if (dischargeSessionId != null && dischargeSessionId.isNotEmpty)
          'discharge_session_id': dischargeSessionId,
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
      final rawMsg = '${e.message ?? ''} ${e.error ?? ''}'.toLowerCase();
      if (rawMsg.contains('connection refused')) {
        return ApiException(
          message:
              '${ErrorConstants.connectionRefusedMessage} ${ErrorConstants.connectionRefusedHint(_baseUrl)}',
          errorCode: ErrorConstants.codeConnectionRefused,
          isNetworkError: true,
        );
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return const ApiException(
          message: ErrorConstants.networkTimeoutMessage,
          errorCode: ErrorConstants.codeNetworkTimeout,
          isNetworkError: true,
        );
      }
      if (e.type == DioExceptionType.badCertificate) {
        return const ApiException(
          message: ErrorConstants.sslErrorMessage,
          errorCode: ErrorConstants.codeSslError,
          isNetworkError: true,
        );
      }
      return const ApiException(
        message: ErrorConstants.networkUnavailableMessage,
        errorCode: ErrorConstants.codeNetworkUnavailable,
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

    final apiException = ApiException(
      statusCode: statusCode,
      errorCode: errorCode,
      message: message,
      errors: errors,
      isNetworkError: false,
      retryAfterSeconds: retryAfterSeconds,
    );

    if (statusCode == 401 &&
        !e.requestOptions.path.contains('/auth/login') &&
        !e.requestOptions.path.contains('/auth/logout')) {
      _onUnauthorized?.call(apiException);
    }

    return apiException;
  }
}
