import 'dart:convert';

import '../models/panier.dart';
import 'api_client.dart';

/// Panier enregistré dans WooCommerce (partie de Ben).
///
/// Toutes les requêtes passent par ApiClient.instance, qui renvoie le Cart-Token
/// à chaque appel : c'est lui qui permet à la boutique de retrouver notre panier.
/// Chaque réponse contient le panier complet et à jour, déjà calculé par la boutique.
/// En cas de refus (ex. produit épuisé -> 400), ApiClient lève une ApiException
/// dont le message est celui de la boutique : l'écran l'affiche tel quel.
class PanierApi {
  final _api = ApiClient.instance;

  /// GET /cart : lire le panier.
  Future<Panier> lire() async {
    final res = await _api.get('/cart');
    return Panier.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// POST /cart/add-item : ajouter un vin (réponse 201).
  Future<Panier> ajouter(int productId, {int quantite = 1}) async {
    if (_api.cartToken == null) await lire();
    final json = await _api.post('/cart/add-item', {
      'id': productId,
      'quantity': quantite,
    });
    return Panier.fromJson(json as Map<String, dynamic>);
  }

  /// POST /cart/update-item : changer la quantité d'une ligne.
  Future<Panier> changerQuantite(String key, int quantite) async {
    final json = await _api.post('/cart/update-item', {
      'key': key,
      'quantity': quantite,
    });
    return Panier.fromJson(json as Map<String, dynamic>);
  }

  /// POST /cart/remove-item : retirer une ligne.
  Future<Panier> retirer(String key) async {
    final json = await _api.post('/cart/remove-item', {'key': key});
    return Panier.fromJson(json as Map<String, dynamic>);
  }
}
