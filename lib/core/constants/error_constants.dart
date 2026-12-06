import '../network/api_exception.dart';

/// High-level error classification for UI presentation and telemetry.
enum AppErrorCategory {
  validation,
  network,
  auth,
  permission,
  rateLimit,
  server,
  unknown,
}

/// Structured user-facing error descriptor mapped from technical exceptions.
class AppErrorDescriptor {
  const AppErrorDescriptor({
    required this.code,
    required this.title,
    required this.message,
    required this.category,
    this.hint,
  });

  final String code;
  final String title;
  final String message;
  final AppErrorCategory category;
  final String? hint;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppErrorDescriptor &&
          runtimeType == other.runtimeType &&
          code == other.code &&
          title == other.title &&
          message == other.message &&
          category == other.category &&
          hint == other.hint;

  @override
  int get hashCode => Object.hash(code, title, message, category, hint);

  @override
  String toString() => message;
}

/// Centralized application error constants, codes, and exception mappers.
class ErrorConstants {
  ErrorConstants._();

  // Standardized Machine-Readable Error Codes
  static const String codeValidationEmailRequired = 'VALIDATION_EMAIL_REQUIRED';
  static const String codeValidationEmailInvalid = 'VALIDATION_EMAIL_INVALID';
  static const String codeValidationPasswordRequired =
      'VALIDATION_PASSWORD_REQUIRED';
  static const String codeValidationPasswordMinLength =
      'VALIDATION_PASSWORD_MIN_LENGTH';
  static const String codeValidationError = 'VALIDATION_ERROR';

  static const String codeConnectionRefused = 'CONNECTION_REFUSED';
  static const String codeNetworkTimeout = 'NETWORK_TIMEOUT';
  static const String codeNetworkUnavailable = 'NO_INTERNET';
  static const String codeSslError = 'SSL_ERROR';

  static const String codeInvalidCredentials = 'INVALID_CREDENTIALS';
  static const String codeInactiveAccount = 'INACTIVE_ACCOUNT';
  static const String codeForbidden = 'FORBIDDEN';
  static const String codeSessionExpired = 'SESSION_EXPIRED';
  static const String codeRateLimited = 'RATE_LIMITED';
  static const String codeServerError = 'SERVER_ERROR';
  static const String codeUnknown = 'UNKNOWN_ERROR';

  // Form Validation Messages
  static const String emailRequired = 'Email wajib diisi.';
  static const String emailInvalid =
      'Format email tidak valid (contoh: nama@perusahaan.com).';
  static const String passwordRequired = 'Kata sandi wajib diisi.';
  static const String passwordMinLength = 'Kata sandi minimal 4 karakter.';

  // Network & Connectivity Messages
  static const String connectionRefusedTitle = 'Server Tidak Dapat Dijangkau';
  static const String connectionRefusedMessage =
      'Tidak dapat terhubung ke server backend. Pastikan layanan server sudah aktif.';
  static const String networkTimeoutTitle = 'Waktu Koneksi Habis';
  static const String networkTimeoutMessage =
      'Server membutuhkan waktu terlalu lama untuk merespons. Silakan coba lagi.';
  static const String networkUnavailableTitle = 'Tidak Ada Koneksi Jaringan';
  static const String networkUnavailableMessage =
      'Perangkat tidak dapat terhubung ke jaringan. Periksa Wi-Fi atau data seluler Anda.';
  static const String sslErrorTitle = 'Koneksi Tidak Aman';
  static const String sslErrorMessage =
      'Terjadi masalah sertifikat keamanan saat menghubungi server.';

  // Auth & Access Messages
  static const String invalidCredentialsTitle = 'Email atau Kata Sandi Salah';
  static const String invalidCredentialsMessage =
      'Kredensial yang Anda masukkan tidak cocok. Periksa kembali email dan kata sandi Anda.';
  static const String inactiveAccountTitle = 'Akun Dinonaktifkan';
  static const String inactiveAccountMessage =
      'Akun Anda sedang nonaktif. Hubungi Administrator untuk mengaktifkan kembali akun.';
  static const String forbiddenTitle = 'Akses Ditolak';
  static const String forbiddenMessage =
      'Akun Anda tidak memiliki izin untuk mengakses fitur ini.';
  static const String sessionExpiredTitle = 'Sesi Berakhir';
  static const String sessionExpiredMessage =
      'Sesi login Anda telah berakhir atau dicabut. Silakan masuk kembali.';

  // Server & Fallback Messages
  static const String rateLimitedTitle = 'Terlalu Banyak Percobaan';
  static const String rateLimitedMessage =
      'Percobaan login terlalu sering. Tunggu beberapa saat sebelum mencoba lagi.';
  static const String serverErrorTitle = 'Gangguan Server';
  static const String serverErrorMessage =
      'Server sedang mengalami gangguan. Silakan coba beberapa saat lagi.';
  static const String unknownTitle = 'Terjadi Kesalahan';
  static const String unknownMessage =
      'Terjadi kesalahan yang tidak terduga. Silakan coba lagi.';

  // Login Status Success Copy
  static const String loginSuccessMessage =
      'Login berhasil. Mengalihkan ke dasbor...';

  static String connectionRefusedHint([String? baseUrl]) {
    if (baseUrl != null && baseUrl.isNotEmpty) {
      return 'Pastikan backend berjalan dan dapat diakses di $baseUrl.';
    }
    return 'Pastikan backend berjalan atau periksa konfigurasi API_BASE_URL.';
  }

  /// Maps an [ApiException] into a consistent [AppErrorDescriptor].
  static AppErrorDescriptor fromApiException(
    ApiException exception, {
    String? baseUrl,
  }) {
    final normalizedCode = exception.errorCode?.toUpperCase() ?? '';
    final normalizedMsg = exception.message.toLowerCase();

    // 1. Network-level errors (statusCode == 0 or isNetworkError)
    if (exception.isNetworkError || exception.statusCode == 0) {
      if (normalizedCode == codeConnectionRefused ||
          normalizedMsg.contains('connection refused')) {
        return AppErrorDescriptor(
          code: codeConnectionRefused,
          title: connectionRefusedTitle,
          message: connectionRefusedMessage,
          hint: connectionRefusedHint(baseUrl),
          category: AppErrorCategory.network,
        );
      }

      if (normalizedCode == codeNetworkTimeout ||
          normalizedMsg.contains('timeout') ||
          normalizedMsg.contains('timed out')) {
        return const AppErrorDescriptor(
          code: codeNetworkTimeout,
          title: networkTimeoutTitle,
          message: networkTimeoutMessage,
          hint: 'Pastikan koneksi stabil lalu ketuk tombol Sign in kembali.',
          category: AppErrorCategory.network,
        );
      }

      if (normalizedCode == codeSslError ||
          normalizedMsg.contains('certificate') ||
          normalizedMsg.contains('handshake')) {
        return const AppErrorDescriptor(
          code: codeSslError,
          title: sslErrorTitle,
          message: sslErrorMessage,
          category: AppErrorCategory.network,
        );
      }

      return const AppErrorDescriptor(
        code: codeNetworkUnavailable,
        title: networkUnavailableTitle,
        message: networkUnavailableMessage,
        hint: 'Periksa koneksi internet Anda lalu coba lagi.',
        category: AppErrorCategory.network,
      );
    }

    // 2. Account deactivated / disabled
    if (normalizedMsg.contains('deactivated') ||
        normalizedMsg.contains('inactive') ||
        normalizedMsg.contains('nonaktif')) {
      return const AppErrorDescriptor(
        code: codeInactiveAccount,
        title: inactiveAccountTitle,
        message: inactiveAccountMessage,
        category: AppErrorCategory.auth,
      );
    }

    // 3. Rate limit (429)
    if (exception.isRateLimited) {
      return const AppErrorDescriptor(
        code: codeRateLimited,
        title: rateLimitedTitle,
        message: rateLimitedMessage,
        category: AppErrorCategory.rateLimit,
      );
    }

    // 4. Invalid credentials (401 or credential 422)
    if (exception.isAuthError ||
        (exception.isValidationError &&
            (normalizedMsg.contains('credentials') ||
                normalizedMsg.contains('incorrect') ||
                normalizedMsg.contains('password') ||
                normalizedMsg.contains('salah')))) {
      return const AppErrorDescriptor(
        code: codeInvalidCredentials,
        title: invalidCredentialsTitle,
        message: invalidCredentialsMessage,
        category: AppErrorCategory.auth,
      );
    }

    // 5. Other 422 validation errors (e.g. email format validation from server)
    if (exception.isValidationError) {
      final cleaned = exception.message.trim();
      final mappedMsg = normalizedMsg.contains('valid email')
          ? emailInvalid
          : (cleaned.isNotEmpty ? cleaned : invalidCredentialsMessage);
      return AppErrorDescriptor(
        code: codeValidationError,
        title: 'Data Tidak Valid',
        message: mappedMsg,
        category: AppErrorCategory.validation,
      );
    }

    // 6. Forbidden (403)
    if (exception.isForbidden) {
      return const AppErrorDescriptor(
        code: codeForbidden,
        title: forbiddenTitle,
        message: forbiddenMessage,
        category: AppErrorCategory.permission,
      );
    }

    // 7. Server errors (5xx)
    if (exception.isServerError) {
      return const AppErrorDescriptor(
        code: codeServerError,
        title: serverErrorTitle,
        message: serverErrorMessage,
        category: AppErrorCategory.server,
      );
    }

    // 8. Fallback for other API status codes
    final fallbackMsg = exception.message.trim();
    return AppErrorDescriptor(
      code: exception.errorCode ?? codeUnknown,
      title: unknownTitle,
      message: fallbackMsg.isNotEmpty ? fallbackMsg : unknownMessage,
      category: AppErrorCategory.unknown,
    );
  }

  /// Resolves any thrown [Object] into a clean [AppErrorDescriptor].
  static AppErrorDescriptor resolveError(
    Object error, {
    String? baseUrl,
  }) {
    if (error is AppErrorDescriptor) {
      return error;
    }
    if (error is ApiException) {
      return fromApiException(error, baseUrl: baseUrl);
    }

    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    final lower = raw.toLowerCase();

    if (lower.contains('connection refused')) {
      return AppErrorDescriptor(
        code: codeConnectionRefused,
        title: connectionRefusedTitle,
        message: connectionRefusedMessage,
        hint: connectionRefusedHint(baseUrl),
        category: AppErrorCategory.network,
      );
    }
    if (lower.contains('timeout') || lower.contains('timed out')) {
      return const AppErrorDescriptor(
        code: codeNetworkTimeout,
        title: networkTimeoutTitle,
        message: networkTimeoutMessage,
        category: AppErrorCategory.network,
      );
    }
    if (lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network')) {
      return const AppErrorDescriptor(
        code: codeNetworkUnavailable,
        title: networkUnavailableTitle,
        message: networkUnavailableMessage,
        category: AppErrorCategory.network,
      );
    }

    return AppErrorDescriptor(
      code: codeUnknown,
      title: unknownTitle,
      message: raw.isNotEmpty ? raw : unknownMessage,
      category: AppErrorCategory.unknown,
    );
  }
}
