import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsense/core/constants/app_constants.dart';
import 'package:skinsense/core/errors/failures.dart';
import 'package:skinsense/core/network/api_client.dart';
import 'package:skinsense/features/auth/domain/entities/auth_user.dart';

class AuthRepository {
  AuthRepository({Dio? dio, SharedPreferences? prefs})
    : _dio = dio ?? ApiClient.instance.dio,
      _prefs = prefs;

  final Dio _dio;
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _preferences async =>
      _prefs ??= await SharedPreferences.getInstance();

  /// Dipakai secara sinkron oleh `SkinSenseApp` saat startup
  AuthUser? getCurrentUser() {
    if (_prefs == null) return null;
    final token = _prefs!.getString(AppConstants.prefsAuthToken);
    final rawUser = _prefs!.getString(AppConstants.prefsAuthUser);
    if (token == null || token.isEmpty || rawUser == null) return null;

    try {
      return AuthUser.fromJson(
        Map<String, dynamic>.from(jsonDecode(rawUser) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  /// POST /api/auth/register -> dilanjutkan auto-login agar langsung mendapat JWT_TOKEN
  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      await _dio.post(
        AppConstants.registerPath,
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
        },
      );

      return await login(email: email, password: password);
    } on DioException catch (e) {
      throw ApiClient.mapException(e);
    } catch (e) {
      if (e is Failure) rethrow;
      throw Failure('Gagal mendaftarkan akun: $e');
    }
  }

  /// POST /api/auth/login -> simpan `access_token` dan objek `user`
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        AppConstants.loginPath,
        data: {'email': email.trim(), 'password': password},
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const Failure('Format respons login tidak valid.');
      }

      final token = data['access_token']?.toString() ?? '';
      final rawUser = data['user'];
      if (token.isEmpty || rawUser is! Map) {
        throw const Failure('Token atau data pengguna tidak ditemukan.');
      }

      final user = AuthUser.fromJson(Map<String, dynamic>.from(rawUser));

      final prefs = await _preferences;
      await prefs.setString(AppConstants.prefsAuthToken, token);
      await prefs.setString(
        AppConstants.prefsAuthUser,
        jsonEncode(user.toJson()),
      );

      return user;
    } on DioException catch (e) {
      throw ApiClient.mapException(e);
    } catch (e) {
      if (e is Failure) rethrow;
      throw Failure('Gagal masuk ke akun: $e');
    }
  }

  /// GET /api/profile
  Future<AuthUser> fetchProfile() async {
    try {
      final response = await _dio.get(AppConstants.profilePath);
      final data = response.data;
      if (data is! Map) {
        throw const Failure('Format profil server tidak valid.');
      }
      final user = AuthUser.fromJson(Map<String, dynamic>.from(data));

      final prefs = await _preferences;
      await prefs.setString(
        AppConstants.prefsAuthUser,
        jsonEncode(user.toJson()),
      );
      return user;
    } on DioException catch (e) {
      throw ApiClient.mapException(e);
    }
  }

  /// PUT /api/profile
  Future<AuthUser> updateProfile({required String name, String? phone}) async {
    try {
      final response = await _dio.put(
        AppConstants.profilePath,
        data: {
          'name': name.trim(),
          'phone': (phone != null && phone.trim().isNotEmpty)
              ? phone.trim()
              : null,
        },
      );
      final data = response.data;
      if (data is! Map) {
        throw const Failure('Gagal memperbarui profil.');
      }
      final user = AuthUser.fromJson(Map<String, dynamic>.from(data));

      final prefs = await _preferences;
      await prefs.setString(
        AppConstants.prefsAuthUser,
        jsonEncode(user.toJson()),
      );
      return user;
    } on DioException catch (e) {
      throw ApiClient.mapException(e);
    }
  }

  Future<AuthUser?> getSavedSession() async {
    await _preferences;
    return getCurrentUser();
  }

  Future<void> logout() async {
    final prefs = await _preferences;
    await prefs.remove(AppConstants.prefsAuthToken);
    await prefs.remove(AppConstants.prefsAuthUser);
  }
}
