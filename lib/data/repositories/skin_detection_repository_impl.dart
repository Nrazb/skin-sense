import '../../domain/entities/skin_prediction.dart';
import '../../domain/repositories/skin_detection_repository.dart';
import '../datasources/skin_detection_remote_datasource.dart';

class SkinDetectionRepositoryImpl implements SkinDetectionRepository {
  final SkinDetectionRemoteDataSource remoteDataSource;

  SkinDetectionRepositoryImpl(this.remoteDataSource);

  @override
  Future<SkinPrediction> predictSkin(String imagePath) async {
    final result = await remoteDataSource.detectSkin(imagePath);

    final rawProbabilities = result['probabilities'] as Map<String, dynamic>;

    final probabilities = rawProbabilities.map(
      (key, value) => MapEntry(key, (value as num).toDouble()),
    );

    return SkinPrediction(
      skinType: result['skin_type'].toString(),
      confidence: (result['confidence'] as num).toDouble(),
      probabilities: probabilities,
    );
  }
}
