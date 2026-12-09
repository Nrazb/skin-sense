import 'package:dio/dio.dart';
import 'package:skinsense/core/constants/app_constants.dart';
import 'package:skinsense/core/errors/failures.dart';
import 'package:skinsense/shared/models/skin_type.dart';

class RemoteScanResponse {
  const RemoteScanResponse({
    required this.skinType,
    required this.confidence,
    required this.probabilities,
    required this.rawPayload,
  });

  final SkinType skinType;
  final double confidence;
  final Map<SkinType, double> probabilities;
  final Map<String, dynamic> rawPayload;
}

class SkinRemoteDataSource {
  SkinRemoteDataSource([Dio? dio])
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: AppConstants.connectionTimeout,
              receiveTimeout: AppConstants.requestTimeout,
            ),
          );

  final Dio _dio;

  Future<RemoteScanResponse> classify({
    required String baseUrl,
    required String imagePath,
    int sensitivity = 3,
    List<String> avoidedIngredients = const [],
  }) async {
    try {
      final cleanBase = baseUrl.replaceAll(RegExp(r'/+$'), '');
      final url = '$cleanBase${AppConstants.classifyPath}';
      final fileName = imagePath.split('/').last.split('\\').last;

      // Backend menerima sensitivity dalam rentang 0..100
      final sensitivityScore = ((sensitivity - 1) / 4 * 100).clamp(0, 100);

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(imagePath, filename: fileName),
        'sensitivity': sensitivityScore,
        'avoided_ingredients': avoidedIngredients.join(','),
        'top_n': 12,
      });

      final response = await _dio.post(
        url,
        data: formData,
        options: Options(
          headers: {
            'Accept': 'application/json',
            'ngrok-skip-browser-warning': 'true',
          },
        ),
      );

      final responseData = response.data;
      if (responseData is! Map<String, dynamic>) {
        throw const Failure('Format respons server tidak dikenali.');
      }

      final payload = responseData['data'] is Map<String, dynamic>
          ? responseData['data'] as Map<String, dynamic>
          : responseData;

      final rawSkinType = payload['skin_type']?.toString();
      final skinType = rawSkinType != null
          ? SkinType.fromName(rawSkinType)
          : null;
      if (skinType == null) {
        throw const Failure(
          'Respons server tidak berisi tipe kulit yang valid.',
        );
      }

      // Backend mengembalikan confidence 0..100 (misal 85.42), konversi ke 0.0..1.0
      final rawConf = (payload['confidence'] as num?)?.toDouble() ?? 0.0;
      final conf = (rawConf > 1.0 ? rawConf / 100.0 : rawConf).clamp(0.0, 1.0);

      // Bentuk probabilitas 3 kelas dari skin_type & confidence jika server tidak mengirim probabilities
      final Map<SkinType, double> probs = {};
      final rawProbs = (payload['probabilities'] as Map?)
          ?.cast<String, dynamic>();
      if (rawProbs != null && rawProbs.isNotEmpty) {
        for (final entry in rawProbs.entries) {
          final t = SkinType.fromName(entry.key);
          if (t != null && entry.value is num) {
            final v = (entry.value as num).toDouble();
            probs[t] = v > 1.0 ? v / 100.0 : v;
          }
        }
      } else {
        final remainder = (1.0 - conf).clamp(0.0, 1.0);
        final otherShare = remainder / (SkinType.values.length - 1);
        for (final t in SkinType.values) {
          probs[t] = (t == skinType) ? conf : otherShare;
        }
      }

      return RemoteScanResponse(
        skinType: skinType,
        confidence: conf,
        probabilities: probs,
        rawPayload: payload,
      );
    } on DioException catch (e) {
      final message = e.response?.data is Map
          ? (e.response?.data['detail'] ?? e.response?.data['message'])
                ?.toString()
          : null;
      throw Failure(message ?? e.message ?? 'Gagal menghubungi server.');
    }
  }
}
