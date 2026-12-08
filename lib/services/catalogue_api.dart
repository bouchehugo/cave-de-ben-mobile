import 'dart:convert';

import '../models/product.dart';
import 'api_client.dart';

/// Lecture du catalogue (partie de Hugo).
///
/// Version de base : la première page de produits.
/// À faire : catégories, filtre par catégorie, pagination (en-têtes X-WP-Total / X-WP-TotalPages).
class CatalogueApi {
  final _api = ApiClient.instance;

  Future<List<Product>> fetchProducts({int page = 1, int perPage = 20}) async {
    final res = await _api.get('/products?per_page=$perPage&page=$page');
    final List data = jsonDecode(res.body);
    return data.map((e) => Product.fromJson(e)).toList();
  }
}
