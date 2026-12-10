import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    String? name,
    String? username,
    required this.email,
    this.phone,
    this.token = '',
    this.createdAt,
  }) : name = name ?? username ?? '';

  final String id;
  final String name;
  final String email;
  final String? phone;
  final String token;
  final DateTime? createdAt;

  String get username => name;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'token': token,
    if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
  };

  factory AuthUser.fromJson(
    Map<String, dynamic> json, {
    String? fallbackUsername,
    String? fallbackEmail,
  }) {
    final userObj = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : json;

    return AuthUser(
      id: (userObj['id'] ?? '').toString(),
      name: (userObj['name'] ?? userObj['username'] ?? fallbackUsername ?? '')
          .toString(),
      email: (userObj['email'] ?? fallbackEmail ?? '').toString(),
      phone: userObj['phone']?.toString(),
      token: (json['access_token'] ?? json['token'] ?? '').toString(),
      createdAt: userObj['created_at'] != null
          ? DateTime.tryParse(userObj['created_at'].toString())
          : null,
    );
  }

  @override
  List<Object?> get props => [id, name, email, phone, token, createdAt];
}
