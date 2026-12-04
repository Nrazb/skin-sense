import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/skin_detection_repository.dart';
import 'skin_detection_state.dart';

class SkinDetectionCubit extends Cubit<SkinDetectionState> {
  final SkinDetectionRepository repository;

  SkinDetectionCubit(this.repository) : super(const SkinDetectionState());

  Future<void> detectSkin(String imagePath) async {
    emit(const SkinDetectionState(status: SkinDetectionStatus.loading));

    try {
      final prediction = await repository.predictSkin(imagePath);

      emit(
        SkinDetectionState(
          status: SkinDetectionStatus.success,
          prediction: prediction,
        ),
      );
    } catch (e) {
      emit(
        SkinDetectionState(
          status: SkinDetectionStatus.error,
          errorMessage: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  void reset() {
    emit(const SkinDetectionState());
  }
}
