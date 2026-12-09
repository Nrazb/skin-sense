import 'package:skinsense/features/profile/domain/entities/user_profile.dart';
import 'package:skinsense/features/recommendation/domain/entities/product.dart';
import 'package:skinsense/features/recommendation/domain/entities/recommendation.dart';
import 'package:skinsense/features/recommendation/domain/repositories/product_repository.dart';
import 'package:skinsense/features/recommendation/domain/services/fuzzy_sugeno_engine.dart';
import 'package:skinsense/features/recommendation/domain/services/routine_builder.dart';
import 'package:skinsense/features/recommendation/domain/services/saw_ranker.dart';
import 'package:skinsense/features/scan/domain/entities/skin_analysis.dart';

/// Pipeline hybrid: Fuzzy Sugeno -> bobot dinamis -> SAW per kategori.
class GenerateRecommendationUseCase {
  const GenerateRecommendationUseCase({
    required ProductRepository products,
    FuzzySugenoEngine engine = const FuzzySugenoEngine(),
    SawRanker ranker = const SawRanker(),
    RoutineBuilder routine = const RoutineBuilder(),
    this.topPerCategory = 3,
  }) : _products = products,
       _engine = engine,
       _ranker = ranker,
       _routine = routine;

  final ProductRepository _products;
  final FuzzySugenoEngine _engine;
  final SawRanker _ranker;
  final RoutineBuilder _routine;
  final int topPerCategory;

  Future<Recommendation> call({
    required SkinAnalysis analysis,
    required UserProfile profile,
  }) async {
    final hasServerProducts =
        (analysis.serverPayload?['products'] is List) &&
        (analysis.serverPayload!['products'] as List).isNotEmpty;

    final catalog = hasServerProducts
        ? const <Product>[]
        : await _products.getAll();
    return build(analysis: analysis, profile: profile, catalog: catalog);
  }

  bool _matchesCategory(String rawCategory, ProductCategory target) {
    final cat = rawCategory.toLowerCase().trim();
    switch (target) {
      case ProductCategory.cleanser:
        return cat.contains('cleans') ||
            cat.contains('wash') ||
            cat.contains('sabun');
      case ProductCategory.serum:
        return cat.contains('serum') ||
            cat.contains('essence') ||
            cat.contains('ampoule');
      case ProductCategory.moisturizer:
        return cat.contains('moist') ||
            cat.contains('cream') ||
            cat.contains('gel') ||
            cat.contains('lotion');
      case ProductCategory.sunscreen:
        return cat.contains('sun') || cat.contains('spf') || cat.contains('uv');
    }
  }

  Recommendation build({
    required SkinAnalysis analysis,
    required UserProfile profile,
    required List<Product> catalog,
  }) {
    final need = _engine.infer(
      probabilities: analysis.probabilities,
      sensitivity: profile.sensitivity,
    );

    final avoidKeywords = [
      for (final label in profile.avoidedIngredients)
        ...UserProfile.keywordsFor(label),
    ];

    final result = <ProductCategory, List<RankedProduct>>{};

    // 1. Gunakan daftar produk hasil ranking Fuzzy-SAW dari backend FastAPI
    final serverProducts = analysis.serverPayload?['products'];
    if (serverProducts is List && serverProducts.isNotEmpty) {
      for (final category in ProductCategory.values) {
        final matched = <RankedProduct>[];
        for (final raw in serverProducts) {
          if (raw is! Map) continue;
          final rawCat = (raw['category'] ?? '').toString();
          if (!_matchesCategory(rawCat, category)) continue;

          final ingredients =
              (raw['attention_ingredients'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const <String>[];

          final product = Product(
            id: (raw['product_id'] ?? '').toString(),
            name: (raw['name'] ?? '').toString(),
            brand: (raw['brand'] ?? '').toString(),
            category: category,
            price: 0,
            rating: 4.8,
            oilControl: need.oilControl / 10,
            hydration: need.hydration / 10,
            gentleness: need.gentleness / 10,
            ingredients: ingredients,
          );

          if (product.containsAny(avoidKeywords)) continue;

          matched.add(
            RankedProduct(
              product: product,
              score: (raw['score'] as num?)?.toDouble() ?? 0.0,
              rank: matched.length + 1,
            ),
          );
        }
        result[category] = matched.take(topPerCategory).toList();
      }
    }

    // 2. Fallback SAW lokal jika ada kategori yang kosong dan katalog lokal tersedia
    if (catalog.isNotEmpty) {
      final dynamicWeights = SawRanker.dynamicWeights(need);
      for (final category in ProductCategory.values) {
        if ((result[category] ?? const []).isNotEmpty) continue;

        final candidates = catalog
            .where(
              (p) => p.category == category && !p.containsAny(avoidKeywords),
            )
            .toList();

        final fuzzyRanked = _ranker.rank(candidates, dynamicWeights);
        final fixedRanked = _ranker.rank(candidates, SawRanker.fixedWeights);
        final fixedRankById = {
          for (final r in fixedRanked) r.product.id: r.rank,
        };

        result[category] = fuzzyRanked
            .take(topPerCategory)
            .map((r) => r.withFixedRank(fixedRankById[r.product.id] ?? r.rank))
            .toList();
      }
    }

    return Recommendation(
      need: need,
      morning: _routine.morning(need),
      night: _routine.night(need),
      recommendedIngredients: _routine.recommendedIngredients(need, profile),
      avoidedIngredients: _routine.avoidedIngredients(need, profile),
      products: result,
    );
  }
}
