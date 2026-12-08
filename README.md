# La Cave de Ben - application mobile

Application Android (Flutter) de la boutique WooCommerce **La Cave de Ben**.
Groupe 8 : Hugo BOUCHE, Valentin SCHMITT, Ben TOURE.

La boutique elle-même (WordPress + WooCommerce, thème, sauvegarde, Docker) est dans un autre dépôt :
https://github.com/bouchehugo/boutique-cave-de-ben

L'application parle à la boutique uniquement par la **Store API** (`/wp-json/wc/store/v1`), sans aucune clé :
c'est la même API que le site. Le catalogue, les prix et le stock sont donc ceux de la boutique, et une commande
passée dans l'application est une vraie commande WooCommerce : elle apparaît dans l'admin et fait baisser le stock,
exactement comme une commande passée sur le site.

## Lancer l'application

1. Démarrer la boutique :
   - avec Docker (dépôt de la boutique) : `docker compose up -d` puis `bash scripts/restauration.sh`, elle tourne sur http://localhost:8080 ;
   - ou avec Local, en mode localhost (Preferences > Advanced > Router mode : localhost), elle tourne sur http://localhost:100xx.
2. Démarrer un émulateur Android (Android Studio > Device Manager).
3. Lancer l'application :

```
flutter pub get
flutter run
```

Par défaut l'application appelle `http://10.0.2.2:8080` (le Docker : pour l'émulateur, `10.0.2.2` est le PC).
Pour une autre boutique :

```
flutter run --dart-define=BASE_URL=http://10.0.2.2:10005
```

## Organisation du code

```
lib/
  config.dart               adresse de la boutique
  main.dart                 thème aux couleurs de la cave
  models/                   Product, Category (traduction du JSON de l'API)
  services/
    api_client.dart         appels HTTP, Cart-Token, erreurs (un seul endroit connaît l'API)
    catalogue_api.dart      produits et catégories
    panier_api.dart         panier WooCommerce
    commande_api.dart       livraison et commande
  screens/                  catalogue, fiche produit, panier, commande
test/                       tests du modèle
```

Les écrans n'appellent jamais HTTP directement : ils passent par les services.

## Tests

```
flutter test
```
