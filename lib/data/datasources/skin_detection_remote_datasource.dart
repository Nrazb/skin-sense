import 'package:dio/dio.dart';

import 'api_config.dart';

class SkinDetectionRemoteDataSource {
  final Dio dio;

  SkinDetectionRemoteDataSource(this.dio);

  Future<Map<String, dynamic>> detectSkin(String imagePath) async {
    try {
      final fileName = imagePath.split('/').last;

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(imagePath, filename: fileName),
      });

      final response = await dio.post(
        ApiConfig.detectEndpoint,
        data: formData,
        options: Options(headers: {'Accept': 'application/json'}),
      );

      final responseData = response.data as Map<String, dynamic>;

      if (responseData['success'] != true) {
        throw Exception(
          responseData['message'] ?? 'Deteksi jenis kulit gagal.',
        );
      }

      return responseData['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      final message = e.response?.data is Map
          ? e.response?.data['detail']?.toString()
          : null;

      throw Exception(message ?? e.message ?? 'Gagal menghubungi server.');
    }
  }
}
