import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsense/core/constants/app_constants.dart';
import 'package:skinsense/core/errors/failures.dart';

class ApiClient {
  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
        connectTimeout: AppConstants.connectionTimeout,
        receiveTimeout: AppConstants.requestTimeout,
        headers: {
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final baseUrl =
              prefs.getString(AppConstants.prefsServerUrl) ??
              AppConstants.defaultServerUrl;
          options.baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');

          final token = prefs.getString(AppConstants.prefsAuthToken);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.remove(AppConstants.prefsAuthToken);
            await prefs.remove(AppConstants.prefsAuthUser);
          }
          handler.next(error);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient._internal();
  late final Dio _dio;

  Dio get dio => _dio;

  /// Konversi DioException sesuai spesifikasi status code API SkinSense
  static Failure mapException(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;

    String? serverMsg;
    if (data is Map) {
      final detail = data['detail'];
      if (detail is String) {
        serverMsg = detail;
      } else if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first['msg'] != null) {
          serverMsg = first['msg'].toString();
        }
      } else if (data['message'] != null) {
        serverMsg = data['message'].toString();
      }
    }

    switch (status) {
      case 401:
        return Failure(
          serverMsg ??
              'Sesi berakhir atau token tidak valid. Silakan login kembali.',
        );
      case 413:
        return const Failure(
          'Ukuran gambar melebihi batas maksimal 10 MB. Pilih foto yang lebih kecil.',
        );
      case 422:
        return Failure(
          serverMsg ??
              'Data atau format gambar tidak valid. Pastikan foto wajah jelas.',
        );
      case 503:
        return Failure(
          serverMsg ??
              'Layanan AI sedang menyiapkan model atau dataset. Coba beberapa saat lagi.',
        );
      default:
        return Failure(
          serverMsg ?? e.message ?? 'Gagal terhubung ke server SkinSense.',
        );
    }
  }
}
