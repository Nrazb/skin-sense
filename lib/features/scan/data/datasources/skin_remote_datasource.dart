import 'package:dio/dio.dart';
import 'package:skinsense/core/constants/app_constants.dart';
import 'package:skinsense/core/errors/failures.dart';
import 'package:skinsense/shared/models/skin_type.dart';

class SkinRemoteDataSource {
  SkinRemoteDataSource([Dio? dio])
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: AppConstants.connectionTimeout,
                receiveTimeout: AppConstants.requestTimeout,
              ),
            );

  final Dio _dio;

  Future<Map<SkinType, double>> classify({
    required String baseUrl,
    required String imagePath,
  }) async {
    try {
      final cleanBase = baseUrl.replaceAll(RegExp(r'/+$'), '');
      final url = '$cleanBase${AppConstants.classifyPath}';
      final fileName = imagePath.split('/').last.split('\\').last;

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(imagePath, filename: fileName),
      });

      final response = await _dio.post(
        url,
        data: formData,
        options: Options(headers: {'Accept': 'application/json'}),
      );

      final responseData = response.data;
      if (responseData is! Map<String, dynamic>) {
        throw const Failure('Format respons server tidak dikenali.');
      }

      if (responseData.containsKey('success') && responseData['success'] != true) {
        throw Failure(
          responseData['message']?.toString() ?? 'Deteksi jenis kulit gagal.',
        );
      }

      final payload = responseData['data'] is Map<String, dynamic>
          ? responseData['data'] as Map<String, dynamic>
          : responseData;

      final raw = (payload['probabilities'] as Map?)?.cast<String, dynamic>();
      if (raw == null) {
        throw const Failure('Respons server tidak berisi probabilitas.');
      }

      final result = <SkinType, double>{};
      for (final entry in raw.entries) {
        final type = SkinType.fromName(entry.key);
        if (type != null && entry.value is num) {
          result[type] = (entry.value as num).toDouble();
        }
      }
      if (result.isEmpty) {
        throw const Failure('Probabilitas tipe kulit dari server kosong.');
      }
      return result;
    } on DioException catch (e) {
      final message = e.response?.data is Map
          ? (e.response?.data['detail'] ?? e.response?.data['message'])?.toString()
          : null;
      throw Failure(message ?? e.message ?? 'Gagal menghubungi server.');
    }
  }
}
