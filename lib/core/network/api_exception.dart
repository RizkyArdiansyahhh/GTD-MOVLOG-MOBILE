/// Normalized network and API exception for GTD mobile client.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.errorCode,
    this.errors,
    this.isNetworkError = false,
    this.retryAfterSeconds,
  });

  final int? statusCode;
  final String? errorCode;
  final String message;
  final dynamic errors;
  final bool isNetworkError;
  final int? retryAfterSeconds;

  bool get isAuthError => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isValidationError => statusCode == 422;
  bool get isRateLimited => statusCode == 429;
  bool get isServerError =>
      statusCode != null && statusCode! >= 500 && statusCode! < 600;

  @override
  String toString() =>
      'ApiException(status: $statusCode, code: $errorCode, message: $message, isNetwork: $isNetworkError, retryAfter: $retryAfterSeconds)';
}
