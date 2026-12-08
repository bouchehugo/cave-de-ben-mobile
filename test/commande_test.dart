import 'package:cave_de_ben/models/panier.dart';
import 'package:cave_de_ben/models/product.dart';
import 'package:cave_de_ben/services/commande_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('le panier conserve le total serveur et les modes de livraison', () {
    final panier = Panier.fromJson({
      'items': [],
      'items_count': 0,
      'needs_shipping': true,
      'payment_methods': ['bacs'],
      'totals': {
        'currency_minor_unit': 2,
        'total_items': '1550',
        'total_items_tax': '0',
        'total_shipping': '790',
        'total_shipping_tax': '158',
        'total_price': '2498',
      },
      'shipping_rates': [
        {
          'package_id': 0,
          'shipping_rates': [
            {
              'rate_id': 'flat_rate:1',
              'name': 'Colissimo à domicile',
              'price': '790',
              'taxes': '158',
              'selected': true,
            },
            {
              'rate_id': 'flat_rate:2',
              'name': 'Point relais',
              'price': '490',
              'taxes': '98',
              'selected': false,
            },
          ],
        },
      ],
    });

    expect(panier.totalCentimes, 2498);
    expect(panier.total, 24.98);
    expect(panier.modesLivraison.map((m) => m.id), [
      'flat_rate:1',
      'flat_rate:2',
    ]);
    expect(panier.modesLivraison.first.choisi, isTrue);
    expect(panier.moyensPaiement, ['bacs']);
  });

  test('le coffret conserve le libellé et le prix de sa variante', () {
    final variante = Product.fromJson({
      'id': 23,
      'name': 'Coffret découverte de la cave',
      'variation': 'Format: 3 bouteilles',
      'prices': {
        'currency_minor_unit': 2,
        'price': '3900',
        'regular_price': '3900',
      },
      'is_in_stock': true,
      'images': [],
    });
    expect(variante.variation, 'Format: 3 bouteilles');
    expect(variante.priceLabel, '39,00 €');
  });

  test('la commande envoie une adresse française et lit le numéro reçu', () {
    const client = AdresseClient(
      prenom: 'Camille',
      nom: 'Martin',
      email: 'test@example.com',
      telephone: '0100000000',
      adresse: '8 rue Réaumur',
      codePostal: '75002',
      ville: 'Paris',
    );
    expect(client.toJson()['country'], 'FR');
    expect(client.toJson()['email'], 'test@example.com');
    final commande = Commande.fromJson({'order_id': 42, 'status': 'on-hold'});
    expect(commande.numero, 42);
    expect(commande.statut, 'on-hold');
  });
}
