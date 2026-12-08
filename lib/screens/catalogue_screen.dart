import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/catalogue_api.dart';
import 'panier_screen.dart';
import 'produit_screen.dart';

/// Écran d'accueil : la liste des vins (partie de Hugo).
///
/// Version de base : une simple liste, avec chargement et erreur.
/// À faire : grille 2 colonnes, filtre par catégorie, pagination, actualisation en tirant vers le bas.
class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({super.key});

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  late Future<List<Product>> _produits = CatalogueApi().fetchProducts();

  void _recharger() => setState(() => _produits = CatalogueApi().fetchProducts());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('La Cave de Ben'),
        actions: [
          IconButton(
            tooltip: 'Panier',
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PanierScreen()),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Product>>(
        future: _produits,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${snap.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _recharger, child: const Text('Réessayer')),
                  ],
                ),
              ),
            );
          }
          final produits = snap.data!;
          return ListView.builder(
            itemCount: produits.length,
            itemBuilder: (context, i) {
              final p = produits[i];
              return ListTile(
                leading: p.imageUrl == null
                    ? const Icon(Icons.wine_bar)
                    : Image.network(p.imageUrl!, width: 56, height: 56, fit: BoxFit.cover),
                title: Text(p.name),
                subtitle: Text(p.inStock ? p.priceLabel : 'Rupture de stock'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ProduitScreen(product: p)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
