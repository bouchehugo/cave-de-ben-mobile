import 'package:cave_de_ben/models/product.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Product.fromJson convertit les centimes en euros et nettoie le HTML',
    () {
      final p = Product.fromJson({
        'id': 14,
        'name': 'Morgon &laquo; C&ocirc;te du Py &raquo; 2022',
        'short_description': '<p>Le cru du Beaujolais qui a du corps.</p>',
        'description': '',
        'sku': 'CDB-RG-005',
        'on_sale': true,
        'is_in_stock': true,
        'has_options': false,
        'categories': [
          {'id': 16},
        ],
        'images': [
          {
            'src':
                'http://localhost:8080/wp-content/uploads/2026/12/morgon.jpg',
          },
        ],
        'prices': {
          'price': '1690',
          'regular_price': '1990',
          'currency_minor_unit': 2,
        },
      });

      expect(p.price, 16.90);
      expect(p.regularPrice, 19.90);
      expect(p.priceLabel, '16,90 €');
      expect(p.shortDescription, 'Le cru du Beaujolais qui a du corps.');
      expect(p.imageUrl, contains('10.0.2.2:8080'));
      expect(p.categoryIds, [16]);
    },
  );
}
