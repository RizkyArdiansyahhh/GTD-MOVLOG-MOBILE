import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Centralized configuration and base URL resolution for GTD REST API.
class ApiConfig {
  const ApiConfig._();

  /// Environment variable key for overriding API base URL via compile-time `--dart-define`.
  static const String envKey = 'API_BASE_URL';

  /// Default local development port for Laravel backend (Docker Compose port).
  static const int defaultPort = 8080;

  /// Default REST API version prefix.
  static const String defaultPrefix = '/api/v1';

  /// Default local base URL for Android Emulator (accessing host via 10.0.2.2).
  static const String defaultAndroidEmulatorUrl =
      'http://10.0.2.2:$defaultPort$defaultPrefix';

  /// Default local base URL for iOS Simulator / macOS / Localhost.
  static const String defaultLocalhostUrl =
      'http://127.0.0.1:$defaultPort$defaultPrefix';

  /// Resolves the effective API base URL.
  ///
  /// Priority:
  /// 1. Explicit [environmentUrl] (useful for testing or programmatic injection).
  /// 2. Compile-time `--dart-define=API_BASE_URL=...` override.
  /// 3. Platform-aware local development default:
  ///    - Android (emulator/device): [defaultAndroidEmulatorUrl] (`http://10.0.2.2:8080/api/v1`)
  ///    - iOS Simulator / Web / macOS / Other: [defaultLocalhostUrl] (`http://127.0.0.1:8080/api/v1`)
  ///
  /// Trailing slashes are automatically normalized so endpoint concatenation never results in double slashes.
  static String resolveBaseUrl({String? environmentUrl, bool? isAndroid}) {
    // 1. Check explicit or compile-time environment override
    final env = environmentUrl ?? const String.fromEnvironment(envKey);
    if (env.trim().isNotEmpty) {
      return normalizeBaseUrl(env.trim());
    }

    // 2. Resolve platform-aware local URL
    final effectiveIsAndroid = isAndroid ?? (!kIsWeb && _isAndroidPlatform());
    final defaultUrl = effectiveIsAndroid
        ? defaultAndroidEmulatorUrl
        : defaultLocalhostUrl;

    return normalizeBaseUrl(defaultUrl);
  }

  /// Normalizes a base URL string by removing trailing slashes.
  static String normalizeBaseUrl(String url) {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static bool _isAndroidPlatform() {
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }
}
