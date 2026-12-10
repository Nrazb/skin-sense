import 'package:shared_preferences/shared_preferences.dart';
import 'package:skinsense/core/constants/app_constants.dart';
import 'package:skinsense/features/profile/domain/entities/user_profile.dart';
import 'package:skinsense/features/recommendation/domain/entities/product.dart';
import 'package:skinsense/features/recommendation/domain/entities/recommendation.dart';
import 'package:skinsense/features/recommendation/domain/repositories/product_repository.dart';
import 'package:skinsense/features/scan/data/datasources/skin_remote_datasource.dart';
import 'package:skinsense/features/scan/domain/entities/skin_analysis.dart';

class GenerateRecommendationUseCase {
  GenerateRecommendationUseCase({
    ProductRepository? products,
    SkinRemoteDataSource? remote,
  }) : _remote = remote ?? SkinRemoteDataSource();

  final SkinRemoteDataSource _remote;

  Future<Recommendation> call({
    required SkinAnalysis analysis,
    required UserProfile profile,
    bool useCachedPayload = false,
  }) async {
    Map<String, dynamic>? payload = analysis.serverPayload;

    if (!useCachedPayload) {
      final prefs = await SharedPreferences.getInstance();
      final baseUrl =
          prefs.getString(AppConstants.prefsServerUrl) ??
          AppConstants.defaultServerUrl;

      if (baseUrl.isNotEmpty) {
        try {
          final avoidTerms = [
            for (final label in profile.avoidedIngredients)
              ...UserProfile.keywordsFor(label),
          ];

          final response = await _remote.classify(
            baseUrl: baseUrl,
            imagePath: analysis.imagePath,
            sensitivity: profile.sensitivity,
            avoidedIngredients: avoidTerms,
            categories: profile.preferredCategories,
          );
          payload = response.rawPayload;
        } catch (_) {
          // Gunakan payload hasil scan awal jika permintaan ulang gagal
        }
      }
    }

    return _parsePayload(payload, profile.preferredCategories);
  }

  bool _matchesSelectedCategory(String rawCategory, Set<String> selected) {
    if (selected.isEmpty) return true;
    final cat = rawCategory.toLowerCase().trim();
    for (final s in selected) {
      if (cat == s || cat.contains(s)) return true;
      if (s == 'cleanser' && (cat.contains('wash') || cat.contains('cleans'))) {
        return true;
      }
      if (s == 'moisturizer' &&
          (cat.contains('moist') ||
              cat.contains('cream') ||
              cat.contains('lotion'))) {
        return true;
      }
      if (s == 'serum' &&
          (cat.contains('serum') ||
              cat.contains('essence') ||
              cat.contains('ampoule'))) {
        return true;
      }
      if (s == 'sunscreen' && (cat.contains('sun') || cat.contains('spf'))) {
        return true;
      }
      if (s == 'toner' && cat.contains('toner')) {
        return true;
      }
    }
    return false;
  }

  Recommendation _parsePayload(
    Map<String, dynamic>? payload,
    List<String> preferredCategories,
  ) {
    if (payload == null) {
      return const Recommendation(treatments: [], products: []);
    }

    final selectedCats = preferredCategories
        .map((c) => c.toLowerCase().trim())
        .toSet();

    final rawProducts = payload['products'];
    final products = <RankedProduct>[];
    if (rawProducts is List) {
      for (final raw in rawProducts) {
        if (raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);

        final rawCat = (map['category'] ?? '').toString();
        if (!_matchesSelectedCategory(rawCat, selectedCats)) {
          continue;
        }

        final ingredients =
            (map['attention_ingredients'] as List?)
                ?.map((e) => e.toString())
                .where((e) => e.trim().isNotEmpty)
                .toList() ??
            const <String>[];

        final product = Product(
          id: (map['product_id'] ?? '').toString(),
          name: (map['name'] ?? '').toString(),
          brand: (map['brand'] ?? '').toString(),
          category: ProductCategory.fromName(rawCat),
          rawCategory: rawCat.toLowerCase().trim(),
          price: 0,
          rating: 0,
          oilControl: 0,
          hydration: 0,
          gentleness: 0,
          ingredients: ingredients,
        );

        products.add(
          RankedProduct(
            product: product,
            score: (map['score'] as num?)?.toDouble() ?? 0.0,
            rank: products.length + 1,
          ),
        );

        if (products.length >= 5) break;
      }
    }

    final rawTreatments = payload['treatments'];
    final treatments = <TreatmentRecommendation>[];
    if (rawTreatments is List) {
      for (final raw in rawTreatments) {
        if (raw is! Map) continue;
        treatments.add(
          TreatmentRecommendation.fromJson(Map<String, dynamic>.from(raw)),
        );
      }
    }

    return Recommendation(treatments: treatments, products: products);
  }
}
