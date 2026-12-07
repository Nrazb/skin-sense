import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
    this.token = '',
  });

  final String id;
  final String username;
  final String email;
  final String token;

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'token': token,
      };

  factory AuthUser.fromJson(
    Map<String, dynamic> json, {
    String? fallbackUsername,
    String? fallbackEmail,
  }) {
    final userMap = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : (json['data'] is Map<String, dynamic> && json['data']['user'] is Map<String, dynamic>
            ? json['data']['user'] as Map<String, dynamic>
            : json);

    final token = (json['access_token'] ??
            json['token'] ??
            (json['data'] is Map
                ? (json['data']['access_token'] ?? json['data']['token'])
                : null) ??
            '')
        .toString();

    final email = (userMap['email'] ?? fallbackEmail ?? '').toString();
    final rawUsername =
        (userMap['username'] ?? userMap['name'] ?? fallbackUsername ?? '').toString();
    final username = rawUsername.isNotEmpty
        ? rawUsername
        : (email.contains('@') ? email.split('@').first : 'Pengguna');

    return AuthUser(
      id: (userMap['id'] ?? userMap['_id'] ?? DateTime.now().millisecondsSinceEpoch).toString(),
      username: username,
      email: email,
      token: token,
    );
  }

  @override
  List<Object?> get props => [id, username, email, token];
}
