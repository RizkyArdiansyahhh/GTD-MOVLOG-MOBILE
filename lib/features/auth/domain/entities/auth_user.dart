import 'package:flutter/foundation.dart';

/// Immutable domain entity representing an authenticated user.
@immutable
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.roles,
    required this.status,
    this.phone,
    this.avatarUrl,
  });

  final String id;
  final String name;
  final String email;
  final List<String> roles;
  final String status;
  final String? phone;
  final String? avatarUrl;

  bool get isActive => status.toLowerCase() == 'active';
  bool get isFieldWorker => roles.contains('field-worker');
  bool get isAdmin => roles.contains('admin') || roles.contains('super-admin');

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'roles': roles,
    'status': status,
    if (phone != null) 'phone': phone,
    if (avatarUrl != null) 'avatar_url': avatarUrl,
  };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final parsedRoles = rawRoles is List
        ? rawRoles.map((r) => r.toString()).toList()
        : <String>[];

    return AuthUser(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      roles: List.unmodifiable(parsedRoles),
      status: json['status']?.toString() ?? 'active',
      phone: json['phone']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthUser &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          email == other.email &&
          status == other.status &&
          listEquals(roles, other.roles);

  @override
  int get hashCode =>
      Object.hash(id, name, email, status, Object.hashAll(roles));

  @override
  String toString() =>
      'AuthUser(id: $id, name: $name, email: $email, roles: $roles, status: $status)';
}
