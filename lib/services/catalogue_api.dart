import 'dart:convert';

import '../models/category.dart';
import '../models/product.dart';
import 'api_client.dart';

/// Une page de résultats : les produits et le nombre total de pages.
class PageProduits {
  PageProduits({
    required this.produits,
    required this.total,
    required this.totalPages,
  });

  final List<Product> produits;

  /// Lus dans les en-têtes X-WP-Total et X-WP-TotalPages de la réponse.
  final int total;
  final int totalPages;
}

/// Lecture du catalogue : produits (paginés, filtrables par catégorie) et catégories.
class CatalogueApi {
  final _api = ApiClient.instance;

  Future<PageProduits> fetchProducts({
    int page = 1,
    int perPage = 6,
    int? categoryId,
  }) async {
    final filtre = categoryId == null ? '' : '&category=$categoryId';
    final res = await _api.get('/products?per_page=$perPage&page=$page$filtre');
    final List data = jsonDecode(res.body);
    return PageProduits(
      produits: data.map((e) => Product.fromJson(e)).toList(),
      total: int.tryParse(res.headers['x-wp-total'] ?? '') ?? data.length,
      totalPages: int.tryParse(res.headers['x-wp-totalpages'] ?? '') ?? 1,
    );
  }

  /// Catégories qui contiennent au moins un produit.
  Future<List<Category>> fetchCategories() async {
    final res = await _api.get('/products/categories');
    final List data = jsonDecode(res.body);
    return data
        .map((e) => Category.fromJson(e))
        .where((c) => c.count > 0)
        .toList();
  }

  Future<List<Product>> fetchVariations(int productId) async {
    final res = await _api.get(
      '/products?type=variation&parent=$productId&per_page=50',
    );
    final List data = jsonDecode(res.body);
    return data.map((e) => Product.fromJson(e)).toList();
  }
}
