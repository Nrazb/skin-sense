import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:skinsense/features/recommendation/domain/entities/product.dart';
import 'package:skinsense/features/recommendation/domain/repositories/product_repository.dart';

/// Katalog produk cadangan dari aset lokal (opsional jika backend aktif).
class ProductRepositoryImpl implements ProductRepository {
  List<Product>? _cache;

  @override
  Future<List<Product>> getAll() async {
    if (_cache != null) return _cache!;
    try {
      final raw = await rootBundle.loadString('assets/data/products.json');
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final items = <Product>[];
        for (final entry in decoded) {
          if (entry is Map<String, dynamic>) {
            items.add(Product.fromJson(entry));
          } else if (entry is Map) {
            items.add(Product.fromJson(Map<String, dynamic>.from(entry)));
          }
        }
        return _cache = items;
      }
      return _cache = const [];
    } catch (_) {
      return _cache = const [];
    }
  }
}
