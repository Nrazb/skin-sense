import 'package:equatable/equatable.dart';

enum ProductCategory {
  cleanser,
  serum,
  moisturizer,
  sunscreen;

  String get label => switch (this) {
    ProductCategory.cleanser => 'Cleanser',
    ProductCategory.serum => 'Serum',
    ProductCategory.moisturizer => 'Moisturizer',
    ProductCategory.sunscreen => 'Sunscreen',
  };

  static ProductCategory fromName(String raw) {
    final lower = raw.toLowerCase().trim();
    return ProductCategory.values.firstWhere(
      (c) => lower.contains(c.name),
      orElse: () => ProductCategory.serum,
    );
  }
}

class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    this.rawCategory,
    required this.price,
    required this.rating,
    required this.oilControl,
    required this.hydration,
    required this.gentleness,
    required this.ingredients,
  });

  final String id;
  final String name;
  final String brand;
  final ProductCategory category;
  final String? rawCategory;
  final int price;
  final double rating;
  final double oilControl;
  final double hydration;
  final double gentleness;
  final List<String> ingredients;

  String get categoryDisplay {
    final raw = rawCategory?.trim() ?? '';
    if (raw.isEmpty) return category.label;
    return raw[0].toUpperCase() + raw.substring(1).toLowerCase();
  }

  bool containsAny(Iterable<String> keywords) {
    final lower = ingredients.map((e) => e.toLowerCase()).toList();
    return keywords.any((k) => lower.any((i) => i.contains(k.toLowerCase())));
  }

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: (json['id'] ?? json['product_id'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    brand: (json['brand'] ?? '').toString(),
    category: ProductCategory.fromName((json['category'] ?? '').toString()),
    rawCategory: json['category']?.toString(),
    price: (json['price'] as num?)?.toInt() ?? 0,
    rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
    oilControl: (json['oil_control'] as num?)?.toDouble() ?? 0.0,
    hydration: (json['hydration'] as num?)?.toDouble() ?? 0.0,
    gentleness: (json['gentleness'] as num?)?.toDouble() ?? 0.0,
    ingredients:
        (json['ingredients'] as List?)?.map((e) => e.toString()).toList() ??
        const [],
  );

  @override
  List<Object?> get props => [id];
}
