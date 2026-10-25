/// Standardized API Response model mirroring the backend JSON envelope.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
    this.meta,
  });

  final bool success;
  final String message;
  final T? data;
  final Map<String, dynamic>? meta;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, [
    T Function(dynamic data)? fromData,
  ]) {
    final rawData = json['data'];
    return ApiResponse<T>(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      data: fromData != null && rawData != null
          ? fromData(rawData)
          : rawData as T?,
      meta: json['meta'] as Map<String, dynamic>?,
    );
  }
}
