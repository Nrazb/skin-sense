import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsense/core/constants/app_constants.dart';
import 'package:skinsense/features/auth/data/auth_datasource.dart';
import 'package:skinsense/features/auth/domain/entities/auth_user.dart';

class AuthRepository {
  AuthRepository({
    required AuthDataSource dataSource,
    required SharedPreferences prefs,
  })  : _dataSource = dataSource,
        _prefs = prefs;

  final AuthDataSource _dataSource;
  final SharedPreferences _prefs;

  AuthUser? getCurrentUser() {
    final raw = _prefs.getString(AppConstants.prefsAuthUser);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return AuthUser(
        id: (map['id'] ?? '').toString(),
        username: (map['username'] ?? '').toString(),
        email: (map['email'] ?? '').toString(),
        token: (map['token'] ?? '').toString(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<AuthUser> login({
    required String identifier,
    required String password,
  }) async {
    final user = await _dataSource.login(
      identifier: identifier,
      password: password,
    );
    await _prefs.setString(AppConstants.prefsAuthUser, jsonEncode(user.toJson()));
    return user;
  }

  Future<AuthUser> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final user = await _dataSource.register(
      username: username,
      email: email,
      password: password,
    );
    await _prefs.setString(AppConstants.prefsAuthUser, jsonEncode(user.toJson()));
    return user;
  }

  Future<void> logout() async {
    await _prefs.remove(AppConstants.prefsAuthUser);
  }
}
