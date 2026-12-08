/// Passage de commande (partie de Valentin).
///
/// À faire, avec ApiClient.instance (même Cart-Token que le panier) :
/// - GET  /cart                       -> shipping_rates (modes de livraison) et payment_methods
/// - POST /cart/select-shipping-rate  -> { "package_id": 0, "rate_id": "flat_rate:2" }
/// - POST /checkout                   -> billing_address (avec email), shipping_address,
///                                       payment_method: "bacs" (virement)
///   Réponse : order_id et status ("on-hold" pour un virement).
/// Le serveur revalide tout : une adresse incomplète renvoie 400 avec un message à afficher.
class CommandeApi {}
