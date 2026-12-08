# La Cave de Ben — application mobile

Application Flutter Android du groupe 8 (Hugo BOUCHE, Valentin SCHMITT et Ben TOURE). Elle utilise la **Store API WooCommerce** de [la boutique La Cave de Ben](https://github.com/bouchehugo/boutique-cave-de-ben) pour afficher les vins, gérer le panier et enregistrer les commandes. Les prix, les frais de livraison et le total sont calculés par la boutique ; aucune clé d'administration n'est intégrée à l'application.

## Fonctionnalités

| Écran | Fonction |
| --- | --- |
| Catalogue | Photos, noms, prix, catégories, recherche et nombre de bouteilles dans le panier |
| Fiche produit | Description, galerie, prix et état du stock |
| Panier | Ajout, retrait, changement de quantité et total renvoyé par WooCommerce |
| Commande | Adresse vérifiée, calcul et choix de livraison, total serveur, virement bancaire (`bacs`) |
| Confirmation | Numéro de commande et retour à l'accueil |

Une boutique inaccessible ou un produit épuisé déclenche un message d'erreur. L'écran de commande demande d'accepter les CGV et d'attester avoir au moins 18 ans.

## Démarrer la boutique et l'application

Dans le dépôt de la boutique, démarrer les services Docker :

```powershell
cd ../boutique-cave-de-ben
docker compose up -d
```

La boutique est alors disponible sur `http://localhost:8080`. La restauration décrite dans le dépôt de la boutique ne sert que si la base est vide : ne pas la relancer à chaque démarrage. Revenir ensuite dans le dossier `cave-de-ben-mobile` pour les commandes Flutter.

Pour un **émulateur Android** (depuis le dossier de cette application) :

```powershell
flutter pub get
flutter run
```

L'adresse par défaut est `http://10.0.2.2:8080`, car l'émulateur utilise `10.0.2.2` pour joindre le PC. Pour une autre adresse :

```powershell
flutter run --dart-define=BASE_URL=http://10.0.2.2:10005
```

Pour un **téléphone Android branché en USB**, activer le débogage USB et accepter l'autorisation sur le téléphone, puis lancer :

```powershell
adb devices
adb reverse tcp:8080 tcp:8080
flutter run --dart-define=BASE_URL=http://127.0.0.1:8080
```

Pour créer et installer un APK de démonstration :

```powershell
flutter build apk --debug --dart-define=BASE_URL=http://127.0.0.1:8080
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

L'application sur téléphone a besoin de la boutique Docker démarrée et de `adb reverse` actif. Après un débranchement, relancer la redirection USB. Une boutique distante en HTTPS peut aussi être indiquée avec `BASE_URL`.

## Vérification de la commande

1. Ajouter une bouteille au panier depuis le catalogue, puis ouvrir **Panier > Commander**.
2. Saisir prénom, nom, adresse, code postal, ville, e-mail et téléphone. Appuyer sur **Calculer le total**.
3. Choisir un mode de livraison. Vérifier le total TTC calculé par WooCommerce, accepter les CGV et confirmer le virement bancaire.
4. Relever le numéro de l'écran de confirmation. Le retrouver dans **WooCommerce > Commandes** et vérifier la baisse du stock du produit dans **Produits**.

Le bouton provisoire « Test : ajouter 2 Muscadet au panier » a été retiré : le parcours utilise le panier réel. Les commandes de test sont de vraies commandes dans la boutique locale. Lors de la vérification sur téléphone, la commande n° 67 a été enregistrée pour un Muscadet à 15,78 € TTC ; son stock WooCommerce est passé de 40 à 39.

## Captures

| Catalogue | Fiche produit | Panier |
| --- | --- | --- |
| ![Catalogue](captures/catalogue.png) | ![Fiche produit](captures/fiche-produit.png) | ![Panier](captures/panier.png) |

| Commande | Confirmation |
| --- | --- |
| ![Formulaire de commande](captures/commande.png) | ![Confirmation](captures/confirmation.png) |

La capture de **WooCommerce > Commandes** sera ajoutée avec la session d'administration du site. La commande n° 67 et la baisse du stock ont déjà été contrôlées dans la base WooCommerce.

## Vérifications techniques

```powershell
flutter analyze
flutter test
```

Le client HTTP commun (`lib/services/api_client.dart`) transmet le même `Cart-Token` au catalogue, au panier et à la commande. `lib/services/commande_api.dart` lit `GET /cart`, calcule l'adresse avec `POST /cart/update-customer`, sélectionne la livraison avec `POST /cart/select-shipping-rate`, puis envoie `POST /checkout` avec `payment_method: bacs`. Le serveur revalide le stock, l'adresse et le total avant d'enregistrer la commande.
