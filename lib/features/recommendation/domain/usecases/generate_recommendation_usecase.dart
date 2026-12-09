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
          );
          payload = response.rawPayload;
        } catch (_) {
          // Gunakan payload hasil scan awal jika permintaan ulang gagal
        }
      }
    }

    return _parsePayload(payload);
  }

  Recommendation _parsePayload(Map<String, dynamic>? payload) {
    if (payload == null) {
      return const Recommendation(treatments: [], products: []);
    }

    final rawProducts = payload['products'];
    final products = <RankedProduct>[];
    if (rawProducts is List) {
      for (var i = 0; i < rawProducts.length; i++) {
        final raw = rawProducts[i];
        if (raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);

        final ingredients =
            (map['attention_ingredients'] as List?)
                ?.map((e) => e.toString())
                .where((e) => e.trim().isNotEmpty)
                .toList() ??
            const <String>[];

        final rawCat = (map['category'] ?? '').toString();
        final product = Product(
          id: (map['product_id'] ?? '').toString(),
          name: (map['name'] ?? '').toString(),
          brand: (map['brand'] ?? '').toString(),
          category: ProductCategory.fromName(rawCat),
          rawCategory: rawCat,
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
            rank: (map['rank'] as num?)?.toInt() ?? (i + 1),
          ),
        );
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

    return Recommendation(
      treatments: treatments,
      products: products.take(5).toList(),
    );
  }
}
