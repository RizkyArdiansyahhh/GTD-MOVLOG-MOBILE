import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_config.dart';
import 'package:gtd_mobile_app/core/sync/sync_providers.dart';

void main() {
  group('ApiConfig Base URL Resolution Tests', () {
    test(
      'Defaults to 10.0.2.2 for Android Emulator when no override provided',
      () {
        final url = ApiConfig.resolveBaseUrl(isAndroid: true);
        expect(url, equals('http://10.0.2.2:8080/api/v1'));
      },
    );

    test(
      'Defaults to 127.0.0.1 for iOS Simulator / non-Android when no override provided',
      () {
        final url = ApiConfig.resolveBaseUrl(isAndroid: false);
        expect(url, equals('http://127.0.0.1:8080/api/v1'));
      },
    );

    test('Explicit environmentUrl overrides platform default', () {
      final url = ApiConfig.resolveBaseUrl(
        environmentUrl: 'https://staging-api.gtd.co.id/api/v1',
        isAndroid: true,
      );
      expect(url, equals('https://staging-api.gtd.co.id/api/v1'));
    });

    test('Normalizes single and multiple trailing slashes', () {
      expect(
        ApiConfig.normalizeBaseUrl('http://10.0.2.2:8080/api/v1/'),
        equals('http://10.0.2.2:8080/api/v1'),
      );
      expect(
        ApiConfig.normalizeBaseUrl('https://api.gtd.co.id/api/v1///'),
        equals('https://api.gtd.co.id/api/v1'),
      );
      expect(
        ApiConfig.resolveBaseUrl(
          environmentUrl: 'https://api.gtd.co.id/api/v1/',
        ),
        equals('https://api.gtd.co.id/api/v1'),
      );
    });

    test(
      'Ignores whitespace-only environmentUrl and falls back to platform default',
      () {
        final url = ApiConfig.resolveBaseUrl(
          environmentUrl: '   ',
          isAndroid: true,
        );
        expect(url, equals('http://10.0.2.2:8080/api/v1'));
      },
    );
  });

  group('ApiClient Base URL Integration Tests', () {
    test(
      'ApiClient adopts defaultBaseUrl when constructed without explicit baseUrl',
      () {
        final client = ApiClient();
        expect(client.baseUrl, equals(ApiClient.defaultBaseUrl));
      },
    );

    test('ApiClient normalizes explicit baseUrl with trailing slash', () {
      final client = ApiClient(baseUrl: 'http://custom-host:9000/api/v1/');
      expect(client.baseUrl, equals('http://custom-host:9000/api/v1'));
    });

    test(
      'ApiClient preserves custom baseUrl without mutating standard endpoints',
      () {
        final client = ApiClient(baseUrl: 'https://api.custom.com/api/v1');
        expect(client.baseUrl, equals('https://api.custom.com/api/v1'));
      },
    );
  });

  group('Riverpod Provider Wiring Tests', () {
    test('apiBaseUrlProvider exposes ApiClient.defaultBaseUrl by default', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final resolvedUrl = container.read(apiBaseUrlProvider);
      expect(resolvedUrl, equals(ApiClient.defaultBaseUrl));
    });

    test('apiClientProvider injects baseUrl from apiBaseUrlProvider', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final client = container.read(apiClientProvider);
      expect(client.baseUrl, equals(ApiClient.defaultBaseUrl));
    });

    test(
      'Overriding apiBaseUrlProvider cleanly updates apiClientProvider without recreating client structure',
      () {
        final container = ProviderContainer(
          overrides: [
            apiBaseUrlProvider.overrideWithValue(
              'https://injected-api.gtd.co.id/api/v1',
            ),
          ],
        );
        addTearDown(container.dispose);

        final client = container.read(apiClientProvider);
        expect(client.baseUrl, equals('https://injected-api.gtd.co.id/api/v1'));
      },
    );
  });
}
