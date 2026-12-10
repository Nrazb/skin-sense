import 'package:equatable/equatable.dart';
import 'package:skinsense/features/recommendation/domain/entities/product.dart';

class RoutineStep extends Equatable {
  const RoutineStep(this.title, this.detail);

  final String title;
  final String detail;

  @override
  List<Object?> get props => [title, detail];
}

class TreatmentRecommendation extends Equatable {
  const TreatmentRecommendation({
    required this.rank,
    required this.treatmentId,
    required this.name,
    required this.category,
    required this.description,
    required this.score,
  });

  final int rank;
  final String treatmentId;
  final String name;
  final String category;
  final String description;
  final double score;

  String get categoryLabel {
    final clean = category.replaceAll('_', ' ').trim();
    if (clean.isEmpty) return '';
    return clean[0].toUpperCase() + clean.substring(1).toLowerCase();
  }

  factory TreatmentRecommendation.fromJson(Map<String, dynamic> json) {
    return TreatmentRecommendation(
      rank: (json['rank'] as num?)?.toInt() ?? 1,
      treatmentId: (json['treatment_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  List<Object?> get props => [
    rank,
    treatmentId,
    name,
    category,
    description,
    score,
  ];
}

class RankedProduct extends Equatable {
  const RankedProduct({
    required this.product,
    required this.score,
    required this.rank,
    this.fixedRank,
  });

  final Product product;
  final double score;
  final int rank;
  final int? fixedRank;

  RankedProduct withFixedRank(int value) => RankedProduct(
    product: product,
    score: score,
    rank: rank,
    fixedRank: value,
  );

  @override
  List<Object?> get props => [product, score, rank, fixedRank];
}

class Recommendation extends Equatable {
  const Recommendation({required this.treatments, required this.products});

  final List<TreatmentRecommendation> treatments;
  final List<RankedProduct> products;

  @override
  List<Object?> get props => [treatments, products];
}
