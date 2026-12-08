import '../services/api_client.dart';
import 'product.dart';

/// Catégorie de produits (Vins rouges, Vins blancs et rosés, Bulles et coffrets).
class Category {
  Category({
    required this.id,
    required this.name,
    required this.count,
    this.imageUrl,
  });

  final int id;
  final String name;
  final int count;
  final String? imageUrl;

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json['id'] as int,
    name: stripHtml(json['name'] ?? ''),
    count: json['count'] ?? 0,
    imageUrl: ApiClient.corrigerUrl(json['image']?['src'] as String?),
  );
}
