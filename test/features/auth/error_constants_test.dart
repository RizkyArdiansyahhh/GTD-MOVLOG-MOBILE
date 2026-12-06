import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/constants/error_constants.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';

void main() {
  group('ErrorConstants', () {
    test('maps connection refused network error with hint', () {
      const exception = ApiException(
        message: 'Connection refused',
        errorCode: ErrorConstants.codeConnectionRefused,
        isNetworkError: true,
      );

      final descriptor = ErrorConstants.fromApiException(
        exception,
        baseUrl: 'http://127.0.0.1:8080/api/v1',
      );

      expect(descriptor.code, ErrorConstants.codeConnectionRefused);
      expect(descriptor.title, ErrorConstants.connectionRefusedTitle);
      expect(descriptor.message, ErrorConstants.connectionRefusedMessage);
      expect(descriptor.category, AppErrorCategory.network);
      expect(descriptor.hint, contains('http://127.0.0.1:8080/api/v1'));
    });

    test('maps network timeout error', () {
      const exception = ApiException(
        message: 'Receive timeout',
        errorCode: ErrorConstants.codeNetworkTimeout,
        isNetworkError: true,
      );

      final descriptor = ErrorConstants.fromApiException(exception);

      expect(descriptor.code, ErrorConstants.codeNetworkTimeout);
      expect(descriptor.title, ErrorConstants.networkTimeoutTitle);
      expect(descriptor.category, AppErrorCategory.network);
    });

    test('maps 401 and 422 invalid credentials consistently', () {
      const unauthorized = ApiException(
        statusCode: 401,
        message: 'Unauthenticated.',
      );
      const wrongCredentials = ApiException(
        statusCode: 422,
        message: 'The provided credentials are incorrect.',
      );

      final desc401 = ErrorConstants.fromApiException(unauthorized);
      final desc422 = ErrorConstants.fromApiException(wrongCredentials);

      expect(desc401.code, ErrorConstants.codeInvalidCredentials);
      expect(desc422.code, ErrorConstants.codeInvalidCredentials);
      expect(desc422.title, ErrorConstants.invalidCredentialsTitle);
      expect(desc422.category, AppErrorCategory.auth);
    });

    test('maps deactivated account message', () {
      const exception = ApiException(
        statusCode: 422,
        message: 'Your account is currently deactivated.',
      );

      final descriptor = ErrorConstants.fromApiException(exception);

      expect(descriptor.code, ErrorConstants.codeInactiveAccount);
      expect(descriptor.title, ErrorConstants.inactiveAccountTitle);
      expect(descriptor.category, AppErrorCategory.auth);
    });

    test('maps 429 rate limit, 403 forbidden, and 500 server error', () {
      final rateLimit = ErrorConstants.fromApiException(
        const ApiException(statusCode: 429, message: 'Too many requests'),
      );
      final forbidden = ErrorConstants.fromApiException(
        const ApiException(statusCode: 403, message: 'Forbidden'),
      );
      final server = ErrorConstants.fromApiException(
        const ApiException(statusCode: 500, message: 'Server error'),
      );

      expect(rateLimit.code, ErrorConstants.codeRateLimited);
      expect(rateLimit.category, AppErrorCategory.rateLimit);
      expect(forbidden.code, ErrorConstants.codeForbidden);
      expect(forbidden.category, AppErrorCategory.permission);
      expect(server.code, ErrorConstants.codeServerError);
      expect(server.category, AppErrorCategory.server);
    });

    test('resolveError normalizes raw generic Exception strings', () {
      final descriptor = ErrorConstants.resolveError(
        Exception('SocketException: Connection refused'),
        baseUrl: 'http://10.0.2.2:8080/api/v1',
      );

      expect(descriptor.code, ErrorConstants.codeConnectionRefused);
      expect(descriptor.hint, contains('10.0.2.2:8080'));
    });
  });
}
