/// Adresse de la boutique WooCommerce appelée par l'application.
///
/// Par défaut : la boutique restaurée dans Docker (http://localhost:8080 sur le PC),
/// que l'émulateur Android voit à l'adresse 10.0.2.2.
///
/// Pour viser une autre boutique (par exemple un site Local en mode localhost) :
///   flutter run --dart-define=BASE_URL=http://10.0.2.2:10005
const baseUrl = String.fromEnvironment(
  'BASE_URL',
  defaultValue: 'http://10.0.2.2:8080',
);

/// Seuil de la livraison offerte, le même que sur le site.
const seuilLivraisonOfferte = 80.0;
