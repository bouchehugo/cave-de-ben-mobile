import 'dart:math';

import '../services/api_client.dart';

/// Retire les balises HTML et décode les entités courantes renvoyées par WordPress.
String stripHtml(String s) => s
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&#8217;', '’')
    .replaceAll('&rsquo;', '’')
    .replaceAll('&laquo;', '«')
    .replaceAll('&raquo;', '»')
    .replaceAll('&#171;', '«')
    .replaceAll('&#187;', '»')
    .trim();

/// Formate un montant en euros à la française : 16,90 €
String euros(double montant) =>
    '${montant.toStringAsFixed(2).replaceAll('.', ',')} €';

/// Produit de la boutique, construit à partir du JSON de la Store API.
class Product {
  Product({
    required this.id,
    required this.name,
    required this.shortDescription,
    required this.description,
    required this.imageUrl,
    required this.images,
    required this.price,
    required this.regularPrice,
    required this.onSale,
    required this.inStock,
    required this.hasOptions,
    required this.categoryIds,
    required this.sku,
    required this.variation,
  });

  final int id;
  final String name;
  final String shortDescription;
  final String description;

  /// Image principale (null si le produit n'a pas d'image).
  final String? imageUrl;

  /// Toutes les images (principale + galerie).
  final List<String> images;

  /// Prix en euros TTC (la Store API les donne en centimes).
  final double price;
  final double regularPrice;
  final bool onSale;
  final bool inStock;

  /// Produit variable (ex. le coffret en 3, 6 ou 12 bouteilles) : il faut choisir une option.
  final bool hasOptions;
  final List<int> categoryIds;
  final String sku;
  final String variation;

  factory Product.fromJson(Map<String, dynamic> json) {
    final prices = json['prices'] as Map<String, dynamic>;
    final unit = prices['currency_minor_unit'] as int;
    double toEuros(String? v) =>
        v == null || v.isEmpty ? 0 : int.parse(v) / pow(10, unit);
    final images = (json['images'] as List? ?? [])
        .map((i) => ApiClient.corrigerUrl(i['src'] as String?))
        .whereType<String>()
        .toList();

    return Product(
      id: json['id'] as int,
      name: stripHtml(json['name'] ?? ''),
      shortDescription: stripHtml(json['short_description'] ?? ''),
      description: stripHtml(json['description'] ?? ''),
      imageUrl: images.isNotEmpty ? images.first : null,
      images: images,
      price: toEuros(prices['price']),
      regularPrice: toEuros(prices['regular_price']),
      onSale: json['on_sale'] ?? false,
      inStock: json['is_in_stock'] ?? true,
      hasOptions: json['has_options'] ?? false,
      categoryIds: (json['categories'] as List? ?? [])
          .map((c) => c['id'] as int)
          .toList(),
      sku: json['sku'] ?? '',
      variation: stripHtml(json['variation'] as String? ?? ''),
    );
  }

  String get priceLabel => euros(price);
  String get regularPriceLabel => euros(regularPrice);
}
