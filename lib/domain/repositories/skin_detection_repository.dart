import '../entities/skin_prediction.dart';

abstract class SkinDetectionRepository {
  Future<SkinPrediction> predictSkin(String imagePath);
}
