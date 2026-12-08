import '../models/panier.dart';
import 'api_client.dart';

/// Coordonnées envoyées à WooCommerce pour calculer la livraison et commander.
class AdresseClient {
  const AdresseClient({
    required this.prenom,
    required this.nom,
    required this.email,
    required this.telephone,
    required this.adresse,
    required this.codePostal,
    required this.ville,
  });

  final String prenom;
  final String nom;
  final String email;
  final String telephone;
  final String adresse;
  final String codePostal;
  final String ville;

  Map<String, String> toJson() => {
    'first_name': prenom,
    'last_name': nom,
    'email': email,
    'phone': telephone,
    'address_1': adresse,
    'postcode': codePostal,
    'city': ville,
    'country': 'FR',
  };
}

class Commande {
  const Commande({required this.numero, required this.statut});

  final int numero;
  final String statut;

  factory Commande.fromJson(Map<String, dynamic> json) => Commande(
    numero: json['order_id'] as int,
    statut: json['status'] as String,
  );
}

/// Le panier et la commande utilisent le même Cart-Token dans ApiClient.
class CommandeApi {
  final _api = ApiClient.instance;

  Future<Panier> calculerLivraison(AdresseClient client) async {
    final json = await _api.post('/cart/update-customer', {
      'billing_address': client.toJson(),
      'shipping_address': client.toJson(),
    });
    return Panier.fromJson(json as Map<String, dynamic>);
  }

  Future<Panier> choisirLivraison(ModeLivraison mode) async {
    final json = await _api.post('/cart/select-shipping-rate', {
      'package_id': mode.packageId,
      'rate_id': mode.id,
    });
    return Panier.fromJson(json as Map<String, dynamic>);
  }

  Future<Commande> passer(AdresseClient client, int totalCentimes) async {
    final json = await _api.post('/checkout', {
      'billing_address': client.toJson(),
      'shipping_address': client.toJson(),
      'payment_method': 'bacs',
      'expected_total': '$totalCentimes',
    });
    return Commande.fromJson(json as Map<String, dynamic>);
  }
}
