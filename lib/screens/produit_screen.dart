import 'package:flutter/material.dart';

import '../models/product.dart';

/// Fiche d'un vin (partie de Ben).
///
/// Version de base : nom, image et prix.
/// À faire : galerie, prix barré si en promotion, « Rupture de stock », descriptions,
/// bouton « Ajouter au panier » (désactivé si épuisé, choix du format pour le coffret).
class ProduitScreen extends StatelessWidget {
  const ProduitScreen({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(product.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (product.imageUrl != null) Image.network(product.imageUrl!),
          const SizedBox(height: 16),
          Text(product.priceLabel, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(product.shortDescription),
        ],
      ),
    );
  }
}
