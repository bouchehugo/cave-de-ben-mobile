import 'dart:convert';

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

/// Le total et les modes de livraison sont toujours lus dans la réponse du serveur.
class EtatCommande {
  const EtatCommande({
    required this.nombreArticles,
    required this.totalCentimes,
    required this.livraisonCentimes,
    required this.livraisonNecessaire,
    required this.modesLivraison,
    required this.moyensPaiement,
  });

  final int nombreArticles;
  final int totalCentimes;
  final int livraisonCentimes;
  final bool livraisonNecessaire;
  final List<ModeLivraison> modesLivraison;
  final List<String> moyensPaiement;

  bool get estVide => nombreArticles == 0;
  double get total => totalCentimes / 100;
  double get livraison => livraisonCentimes / 100;

  factory EtatCommande.fromJson(Map<String, dynamic> json) {
    final totaux = json['totals'] as Map<String, dynamic>;
    int montant(dynamic valeur) => int.tryParse('$valeur') ?? 0;
    return EtatCommande(
      nombreArticles: json['items_count'] as int? ?? 0,
      totalCentimes: montant(totaux['total_price']),
      livraisonCentimes:
          montant(totaux['total_shipping']) +
          montant(totaux['total_shipping_tax']),
      livraisonNecessaire: json['needs_shipping'] == true,
      modesLivraison: [
        for (final paquet in (json['shipping_rates'] as List? ?? []))
          for (final tarif in (paquet['shipping_rates'] as List? ?? []))
            ModeLivraison.fromJson(
              paquet['package_id'] as int,
              tarif as Map<String, dynamic>,
            ),
      ],
      moyensPaiement: List<String>.from(json['payment_methods'] ?? []),
    );
  }
}

class ModeLivraison {
  const ModeLivraison({
    required this.packageId,
    required this.id,
    required this.nom,
    required this.prixCentimes,
    required this.choisi,
  });

  final int packageId;
  final String id;
  final String nom;
  final int prixCentimes;
  final bool choisi;

  double get prix => prixCentimes / 100;

  factory ModeLivraison.fromJson(int packageId, Map<String, dynamic> json) =>
      ModeLivraison(
        packageId: packageId,
        id: json['rate_id'] as String,
        nom: (json['name'] as String? ?? '')
            .replaceAll(RegExp(r'<[^>]*>'), '')
            .trim(),
        prixCentimes:
            (int.tryParse('${json['price']}') ?? 0) +
            (int.tryParse('${json['taxes']}') ?? 0),
        choisi: json['selected'] == true,
      );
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

/// Même ApiClient et même Cart-Token que le panier de Ben.
class CommandeApi {
  final _api = ApiClient.instance;

  Future<EtatCommande> lire() async {
    final reponse = await _api.get('/cart');
    return EtatCommande.fromJson(
      jsonDecode(reponse.body) as Map<String, dynamic>,
    );
  }

  Future<EtatCommande> calculerLivraison(AdresseClient client) async {
    final json = await _api.post('/cart/update-customer', {
      'billing_address': client.toJson(),
      'shipping_address': client.toJson(),
    });
    return EtatCommande.fromJson(json as Map<String, dynamic>);
  }

  Future<EtatCommande> choisirLivraison(ModeLivraison mode) async {
    final json = await _api.post('/cart/select-shipping-rate', {
      'package_id': mode.packageId,
      'rate_id': mode.id,
    });
    return EtatCommande.fromJson(json as Map<String, dynamic>);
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
