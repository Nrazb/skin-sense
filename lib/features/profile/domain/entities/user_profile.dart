import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  const UserProfile({
    this.sensitivity = 3,
    this.avoidedIngredients = const [],
    this.preferredCategories = defaultCategories,
  });

  final int sensitivity;
  final List<String> avoidedIngredients;
  final List<String> preferredCategories;

  static const defaultCategories = <String>[
    'cleanser',
    'moisturizer',
    'serum',
    'sunscreen',
    'toner',
  ];

  static const Map<String, List<String>> knownAllergens = {
    'Pewangi (Fragrance)': ['fragrance', 'parfum', 'linalool', 'limonene'],
    'Alkohol denat.': ['alcohol denat', 'alcohol'],
    'Paraben': ['methylparaben', 'propylparaben', 'paraben'],
    'Minyak esensial': ['essential oil', 'lavender oil', 'peppermint'],
    'Retinoid / Retinol': ['retinol', 'retinoid', 'retinal'],
    'AHA / BHA tinggi': ['glycolic acid', 'salicylic acid', 'lactic acid'],
  };

  static List<String> keywordsFor(String label) =>
      knownAllergens[label] ?? [label.toLowerCase()];

  UserProfile copyWith({
    int? sensitivity,
    List<String>? avoidedIngredients,
    List<String>? preferredCategories,
  }) {
    return UserProfile(
      sensitivity: sensitivity ?? this.sensitivity,
      avoidedIngredients: avoidedIngredients ?? this.avoidedIngredients,
      preferredCategories: preferredCategories ?? this.preferredCategories,
    );
  }

  Map<String, dynamic> toJson() => {
    'sensitivity': sensitivity,
    'avoided_ingredients': avoidedIngredients,
    'preferred_categories': preferredCategories,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    sensitivity: (json['sensitivity'] as num?)?.toInt() ?? 3,
    avoidedIngredients:
        (json['avoided_ingredients'] as List?)?.cast<String>() ?? const [],
    preferredCategories:
        (json['preferred_categories'] as List?)?.cast<String>() ??
        defaultCategories,
  );

  @override
  List<Object?> get props => [
    sensitivity,
    avoidedIngredients,
    preferredCategories,
  ];
}
