# La Cave de Ben - application mobile

Application Android (Flutter) de la boutique WooCommerce **La Cave de Ben**.
Groupe 8 : Hugo BOUCHE, Valentin SCHMITT, Ben TOURE.

La boutique elle-même (WordPress + WooCommerce, thème, sauvegarde, Docker) est dans un autre dépôt :
https://github.com/bouchehugo/boutique-cave-de-ben

L'application parle à la boutique uniquement par la **Store API** (`/wp-json/wc/store/v1`), sans aucune clé :
c'est la même API que le site. Le catalogue, les prix et le stock sont donc ceux de la boutique, et une commande
passée dans l'application est une vraie commande WooCommerce : elle apparaît dans l'admin et fait baisser le stock,
exactement comme une commande passée sur le site.

## Fonctionnalités

- Catalogue de la boutique avec photo, nom, prix, catégories et fiche produit.
- Choix du format des coffrets (3, 6 ou 12 bouteilles) et ajout au panier WooCommerce.
- Panier synchronisé avec le serveur : quantités, suppression, stock et total calculé par WooCommerce.
- Adresse de livraison, choix du mode de livraison, validation du total et commande avec paiement par virement bancaire.
- Confirmation affichant le numéro de commande, également visible dans l'administration WooCommerce.
- Messages et possibilité de réessayer si le serveur est indisponible ou si un produit est épuisé.
- Exercices du cours : fiche produit et filtre par catégorie.

## Lancer l'application

1. Démarrer la boutique :
   - avec Docker (dépôt de la boutique) : `docker compose up -d`, elle tourne sur http://localhost:8080. Effectuer la restauration indiquée par ce dépôt seulement si la base est vide ;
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

### Téléphone Android branché en USB

Activer le débogage USB et accepter l'autorisation sur le téléphone. Avec la boutique Docker démarrée sur le PC :

```powershell
adb devices
adb reverse tcp:8080 tcp:8080
flutter build apk --debug --dart-define=BASE_URL=http://127.0.0.1:8080
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Le fichier APK se trouve dans `build/app/outputs/flutter-apk/app-debug.apk`. L'application utilise la boutique locale du PC ; pour conserver la connexion, garder le câble USB et la redirection `adb reverse` actifs. Après un débranchement, relancer `adb reverse tcp:8080 tcp:8080`.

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
flutter analyze
npx newman run postman/boutique-store-api.postman_collection.json
```

La collection Postman couvre la découverte de l'API, le catalogue, les catégories, la recherche, le panier, la commande et la sécurité. Elle utilise `http://localhost:8080` par défaut. Son test de commande crée une vraie commande dans la boutique locale ; vérifier ensuite son numéro et son statut dans **WooCommerce > Commandes**. Les clés d'administration ne sont pas nécessaires pour la Store API et ne doivent pas être placées dans l'application.
