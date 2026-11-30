import 'package:skin_sense/domain/entities/skin_analysis.dart';

abstract interface class SkinRepository {
  Future<SkinAnalysis> getLatestAnalysis();

  /// Terbaru lebih dulu.
  Future<List<SkinAnalysis>> getHistory();

  /// Menyimpan, atau menimpa hasil dengan id yang sama.
  Future<void> saveToHistory(SkinAnalysis analysis);

  Future<void> deleteFromHistory(String id);
}
