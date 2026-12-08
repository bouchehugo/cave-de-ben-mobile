import 'dart:math';

import '../config.dart';
import '../services/api_client.dart';
import 'product.dart';

/// Convertit un montant de la Store API (texte en centimes, ex. "1690") en euros (16.90).
double _enEuros(dynamic valeur, int decimales) {
  final texte = valeur?.toString() ?? '';
  if (texte.isEmpty) return 0;
  return int.parse(texte) / pow(10, decimales);
}

/// Une ligne du panier : un vin et sa quantité.
class LignePanier {
  LignePanier({
    required this.key,
    required this.productId,
    required this.nom,
    required this.quantite,
    required this.prixUnitaire,
    required this.totalLigne,
    required this.imageUrl,
  });

  /// Identifiant de la ligne dans WooCommerce : sert à changer la quantité ou à retirer la ligne.
  final String key;
  final int productId;
  final String nom;
  final int quantite;

  /// Prix d'une bouteille, en euros TTC.
  final double prixUnitaire;

  /// Prix de la ligne (quantité x prix), en euros TTC.
  final double totalLigne;
  final String? imageUrl;

  factory LignePanier.fromJson(Map<String, dynamic> json) {
    final prix = json['prices'] as Map<String, dynamic>;
    final totaux = json['totals'] as Map<String, dynamic>;
    final decimales = totaux['currency_minor_unit'] as int? ?? 2;
    final images = json['images'] as List? ?? [];

    return LignePanier(
      key: json['key'] as String,
      productId: json['id'] as int,
      nom: stripHtml(json['name'] ?? ''),
      quantite: json['quantity'] as int,
      prixUnitaire: _enEuros(
        prix['price'],
        prix['currency_minor_unit'] as int? ?? 2,
      ),
      // les totaux de ligne sont hors taxes : on ajoute la TVA pour afficher du TTC
      totalLigne:
          _enEuros(totaux['line_total'], decimales) +
          _enEuros(totaux['line_total_tax'], decimales),
      imageUrl: images.isEmpty
          ? null
          : ApiClient.corrigerUrl(images.first['thumbnail'] as String?),
    );
  }
}

/// Tarif proposé par WooCommerce pour un colis du panier.
class ModeLivraison {
  ModeLivraison({
    required this.packageId,
    required this.id,
    required this.nom,
    required this.prix,
    required this.choisi,
  });

  final int packageId;
  final String id;
  final String nom;
  final double prix;
  final bool choisi;

  factory ModeLivraison.fromJson(int packageId, Map<String, dynamic> json) {
    final decimales = json['currency_minor_unit'] as int? ?? 2;
    return ModeLivraison(
      packageId: packageId,
      id: json['rate_id'] as String,
      nom: stripHtml(json['name'] as String? ?? ''),
      prix:
          _enEuros(json['price'], decimales) +
          _enEuros(json['taxes'], decimales),
      choisi: json['selected'] == true,
    );
  }
}

/// Le panier tel que WooCommerce le renvoie (GET /cart, POST /cart/add-item, ...).
/// Tous les calculs (TVA, livraison, total) sont faits par la boutique : l'appli affiche.
class Panier {
  Panier({
    required this.lignes,
    required this.nbArticles,
    required this.totalArticles,
    required this.totalLivraison,
    required this.total,
    required this.totalCentimes,
    required this.modesLivraison,
    required this.moyensPaiement,
    required this.livraisonNecessaire,
  });

  /// Panier vide, en attendant la réponse de la boutique.
  Panier.vide()
    : lignes = const [],
      nbArticles = 0,
      totalArticles = 0,
      totalLivraison = 0,
      total = 0,
      totalCentimes = 0,
      modesLivraison = const [],
      moyensPaiement = const [],
      livraisonNecessaire = false;

  final List<LignePanier> lignes;

  /// Nombre de bouteilles (somme des quantités).
  final int nbArticles;

  /// Total des vins, en euros TTC (sans la livraison).
  final double totalArticles;

  /// Frais de livraison, en euros TTC.
  final double totalLivraison;

  /// Total à payer, en euros TTC.
  final double total;
  final int totalCentimes;
  final List<ModeLivraison> modesLivraison;
  final List<String> moyensPaiement;
  final bool livraisonNecessaire;

  bool get estVide => lignes.isEmpty;

  /// Ce qu'il manque pour la livraison offerte (0 si le seuil est atteint).
  double get restePourLivraisonOfferte =>
      max(0, seuilLivraisonOfferte - totalArticles);

  factory Panier.fromJson(Map<String, dynamic> json) {
    final totaux = json['totals'] as Map<String, dynamic>;
    final decimales = totaux['currency_minor_unit'] as int? ?? 2;
    double ttc(String cle) =>
        _enEuros(totaux[cle], decimales) +
        _enEuros(totaux['${cle}_tax'], decimales);

    return Panier(
      lignes: (json['items'] as List? ?? [])
          .map((ligne) => LignePanier.fromJson(ligne as Map<String, dynamic>))
          .toList(),
      nbArticles: json['items_count'] as int? ?? 0,
      totalArticles: ttc('total_items'),
      totalLivraison: ttc('total_shipping'),
      total: _enEuros(totaux['total_price'], decimales),
      totalCentimes: int.tryParse('${totaux['total_price'] ?? '0'}') ?? 0,
      modesLivraison: [
        for (final paquet in (json['shipping_rates'] as List? ?? []))
          for (final tarif in (paquet['shipping_rates'] as List? ?? []))
            ModeLivraison.fromJson(
              paquet['package_id'] as int,
              tarif as Map<String, dynamic>,
            ),
      ],
      moyensPaiement: List<String>.from(json['payment_methods'] ?? []),
      livraisonNecessaire: json['needs_shipping'] == true,
    );
  }
}
