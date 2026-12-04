import '../../domain/entities/skin_prediction.dart';

enum SkinDetectionStatus { initial, loading, success, error }

class SkinDetectionState {
  final SkinDetectionStatus status;
  final SkinPrediction? prediction;
  final String? errorMessage;

  const SkinDetectionState({
    this.status = SkinDetectionStatus.initial,
    this.prediction,
    this.errorMessage,
  });

  SkinDetectionState copyWith({
    SkinDetectionStatus? status,
    SkinPrediction? prediction,
    String? errorMessage,
  }) {
    return SkinDetectionState(
      status: status ?? this.status,
      prediction: prediction ?? this.prediction,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
