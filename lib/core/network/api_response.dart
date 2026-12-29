/// Standardized API Response model mirroring the backend JSON envelope.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
    this.meta,
    this.warnings = const [],
  });

  final bool success;
  final String message;
  final T? data;
  final Map<String, dynamic>? meta;
  final List<Map<String, dynamic>> warnings;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, [
    T Function(dynamic data)? fromData,
  ]) {
    final rawData = json['data'];
    final rawWarnings = json['warnings'];
    final parsedWarnings = rawWarnings is List
        ? rawWarnings
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    return ApiResponse<T>(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      data: fromData != null && rawData != null
          ? fromData(rawData)
          : rawData as T?,
      meta: json['meta'] as Map<String, dynamic>?,
      warnings: parsedWarnings,
    );
  }
}
