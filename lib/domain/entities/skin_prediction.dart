class SkinPrediction {
  final String skinType;
  final double confidence;
  final Map<String, double> probabilities;

  const SkinPrediction({
    required this.skinType,
    required this.confidence,
    required this.probabilities,
  });
}
