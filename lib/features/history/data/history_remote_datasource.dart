import 'package:dio/dio.dart';
import 'package:skinsense/core/constants/app_constants.dart';
import 'package:skinsense/core/errors/failures.dart';
import 'package:skinsense/core/network/api_client.dart';
import 'package:skinsense/features/history/domain/entities/history_record.dart';
import 'package:skinsense/features/profile/domain/entities/user_profile.dart';
import 'package:skinsense/features/scan/domain/entities/skin_analysis.dart';
import 'package:skinsense/shared/models/skin_type.dart';

class HistoryRemoteDataSource {
  HistoryRemoteDataSource([Dio? dio]) : _dio = dio ?? ApiClient.instance.dio;

  final Dio _dio;

  /// GET /api/history?limit=20&offset=0
  Future<List<HistoryRecord>> fetchHistory({
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        AppConstants.historyPath,
        queryParameters: {'limit': limit, 'offset': offset},
      );

      final raw = response.data;
      List<dynamic> list = const [];
      if (raw is List) {
        list = raw;
      } else if (raw is Map) {
        if (raw['items'] is List) {
          list = raw['items'] as List;
        } else if (raw['data'] is List) {
          list = raw['data'] as List;
        } else if (raw['history'] is List) {
          list = raw['history'] as List;
        }
      }

      return [
        for (final item in list)
          if (item is Map) _mapToRecord(Map<String, dynamic>.from(item)),
      ];
    } on DioException catch (e) {
      throw ApiClient.mapException(e);
    }
  }

  /// GET /api/history/{history_id}
  Future<HistoryRecord> fetchDetail(int historyId) async {
    try {
      final response = await _dio.get('${AppConstants.historyPath}/$historyId');
      final raw = response.data;
      if (raw is! Map) {
        throw const Failure('Format detail riwayat tidak valid.');
      }
      final payload = raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : Map<String, dynamic>.from(raw);
      return _mapToRecord(payload);
    } on DioException catch (e) {
      throw ApiClient.mapException(e);
    }
  }

  /// DELETE /api/history/{history_id}
  Future<void> deleteHistory(int historyId) async {
    try {
      await _dio.delete('${AppConstants.historyPath}/$historyId');
    } on DioException catch (e) {
      throw ApiClient.mapException(e);
    }
  }

  HistoryRecord _mapToRecord(Map<String, dynamic> map) {
    final historyId = (map['id'] ?? map['history_id'] as num?)?.toInt();
    final rawSkin = (map['skin_type'] ?? 'normal').toString();
    final skinType = SkinType.fromName(rawSkin) ?? SkinType.normal;

    final rawConf = (map['confidence'] as num?)?.toDouble() ?? 0.0;
    final conf = (rawConf > 1.0 ? rawConf / 100.0 : rawConf).clamp(0.0, 1.0);

    final Map<SkinType, double> probs = {};
    final rawProbs = (map['probabilities'] as Map?)?.cast<String, dynamic>();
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

    final createdRaw = (map['created_at'] ?? map['analyzed_at'])?.toString();
    final analyzedAt = createdRaw != null
        ? (DateTime.tryParse(createdRaw)?.toLocal() ?? DateTime.now())
        : DateTime.now();

    final imagePath = (map['image_path'] ?? '').toString();
    final imageUrl = (map['image_url'] ?? map['image'])?.toString();

    final rawSens = (map['sensitivity'] as num?)?.toDouble();
    final sensitivity = rawSens == null
        ? 3
        : (rawSens > 5 ? ((rawSens / 100 * 4).round() + 1) : rawSens.round())
              .clamp(1, 5);

    final avoided = (map['avoided_ingredients'] is List)
        ? (map['avoided_ingredients'] as List).map((e) => e.toString()).toList()
        : const <String>[];

    final categories = (map['categories'] is List)
        ? (map['categories'] as List).map((e) => e.toString()).toList()
        : UserProfile.defaultCategories;

    return HistoryRecord(
      analysis: SkinAnalysis(
        id: (historyId ?? analyzedAt.microsecondsSinceEpoch).toString(),
        imagePath: imagePath,
        skinType: skinType,
        confidence: conf,
        probabilities: probs,
        analyzedAt: analyzedAt,
        serverPayload: map,
        serverHistoryId: historyId,
        imageUrl: imageUrl,
      ),
      profile: UserProfile(
        sensitivity: sensitivity,
        avoidedIngredients: avoided,
        preferredCategories: categories,
      ),
    );
  }
}
