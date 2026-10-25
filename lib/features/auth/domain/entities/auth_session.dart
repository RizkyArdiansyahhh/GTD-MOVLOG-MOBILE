import 'package:flutter/foundation.dart';
import 'auth_user.dart';

/// Immutable domain entity representing an active authenticated session.
@immutable
class AuthSession {
  const AuthSession({
    required this.token,
    required this.tokenType,
    required this.user,
  });

  final String token;
  final String tokenType;
  final AuthUser user;

  Map<String, dynamic> toJson() => {
    'token': token,
    'token_type': tokenType,
    'user': user.toJson(),
  };

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      token: json['token']?.toString() ?? '',
      tokenType: json['token_type']?.toString() ?? 'Bearer',
      user: AuthUser.fromJson(
        json['user'] is Map<String, dynamic>
            ? json['user'] as Map<String, dynamic>
            : {},
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthSession &&
          runtimeType == other.runtimeType &&
          token == other.token &&
          tokenType == other.tokenType &&
          user == other.user;

  @override
  int get hashCode => Object.hash(token, tokenType, user);

  @override
  String toString() => 'AuthSession(user: ${user.name}, tokenType: $tokenType)';
}
