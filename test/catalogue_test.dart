import 'package:cave_de_ben/models/category.dart';
import 'package:cave_de_ben/models/product.dart';
import 'package:cave_de_ben/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Category.fromJson', () {
    test('lit le nom, le nombre de produits et corrige l\'image', () {
      final c = Category.fromJson({
        'id': 17,
        'name': 'Bulles et coffrets',
        'count': 3,
        'image': {'src': 'http://boutique.local/wp-content/uploads/2026/12/coffret.jpg'},
      });
      expect(c.id, 17);
      expect(c.name, 'Bulles et coffrets');
      expect(c.count, 3);
      expect(c.imageUrl, 'http://10.0.2.2:8080/wp-content/uploads/2026/12/coffret.jpg');
    });

    test('accepte une catégorie sans image', () {
      final c = Category.fromJson({'id': 1, 'name': 'Divers', 'count': 0, 'image': null});
      expect(c.imageUrl, isNull);
    });
  });

  group('ApiClient.corrigerUrl', () {
    test('remplace localhost et les adresses .local par l\'adresse de l\'API', () {
      expect(
        ApiClient.corrigerUrl('http://localhost:10010/wp-content/uploads/a.jpg'),
        'http://10.0.2.2:8080/wp-content/uploads/a.jpg',
      );
      expect(
        ApiClient.corrigerUrl('http://boutique.local/wp-content/uploads/a.jpg'),
        'http://10.0.2.2:8080/wp-content/uploads/a.jpg',
      );
    });

    test('laisse une vraie adresse publique telle quelle', () {
      const url = 'https://images.exemple.fr/vin.jpg';
      expect(ApiClient.corrigerUrl(url), url);
      expect(ApiClient.corrigerUrl(null), isNull);
      expect(ApiClient.corrigerUrl(''), isNull);
    });
  });

  test('un produit épuisé et sans image est bien lu', () {
    final p = Product.fromJson({
      'id': 13,
      'name': 'Saint-Chinian',
      'on_sale': false,
      'is_in_stock': false,
      'images': [],
      'prices': {'price': '1450', 'regular_price': '1450', 'currency_minor_unit': 2},
    });
    expect(p.inStock, isFalse);
    expect(p.imageUrl, isNull);
    expect(p.priceLabel, '14,50 €');
  });

  test('euros() formate à la française', () {
    expect(euros(85.4), '85,40 €');
    expect(euros(0), '0,00 €');
  });
}
