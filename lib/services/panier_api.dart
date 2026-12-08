/// Panier enregistré dans WooCommerce (partie de Ben).
///
/// À faire, avec ApiClient.instance (le Cart-Token est géré automatiquement) :
/// - GET  /cart                   -> lire le panier (lignes, totaux en centimes)
/// - POST /cart/add-item          -> { "id": 19, "quantity": 1 }      (réponse 201)
/// - POST /cart/update-item       -> { "key": "...", "quantity": 3 }
/// - POST /cart/remove-item       -> { "key": "..." }
/// Un produit épuisé renvoie 400 avec un message : l'afficher tel quel (ApiException.message).
class PanierApi {}
