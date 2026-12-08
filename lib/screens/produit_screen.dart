import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/api_client.dart';
import '../services/catalogue_api.dart';
import '../services/panier_api.dart';
import 'panier_screen.dart';

/// Fiche d'un vin (partie de Ben) : galerie, prix (barré si promo), stock,
/// descriptions et bouton « Ajouter au panier ».
class ProduitScreen extends StatefulWidget {
  const ProduitScreen({super.key, required this.product});

  final Product product;

  @override
  State<ProduitScreen> createState() => _ProduitScreenState();
}

class _ProduitScreenState extends State<ProduitScreen> {
  int _imageAffichee = 0;
  bool _ajoutEnCours = false;

  Future<void> _ajouterAuPanier(int id) async {
    setState(() => _ajoutEnCours = true);
    try {
      final panier = await PanierApi().ajouter(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ajouté au panier (${panier.nbArticles} bouteille(s))'),
          action: SnackBarAction(
            label: 'Voir le panier',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PanierScreen()),
            ),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      // ex. produit épuisé : la boutique répond 400 avec un message, on l'affiche tel quel
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _ajoutEnCours = false);
    }
  }

  Future<void> _choisirFormat() async {
    setState(() => _ajoutEnCours = true);
    try {
      final variantes = await CatalogueApi().fetchVariations(widget.product.id);
      if (!mounted) return;
      setState(() => _ajoutEnCours = false);
      final choix = await showDialog<Product>(
        context: context,
        builder: (dialogue) => SimpleDialog(
          title: const Text('Choisir un format'),
          children: variantes.isEmpty
              ? [
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Aucun format disponible.'),
                  ),
                ]
              : [
                  for (final variante in variantes)
                    SimpleDialogOption(
                      onPressed: variante.inStock
                          ? () => Navigator.pop(dialogue, variante)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          '${variante.variation} — '
                          '${variante.inStock ? variante.priceLabel : 'Épuisé'}',
                        ),
                      ),
                    ),
                ],
        ),
      );
      if (!mounted || choix == null) return;
      await _ajouterAuPanier(choix.id);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _ajoutEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final couleurs = Theme.of(context).colorScheme;
    final textes = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(p.name),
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _galerie(p),
          const SizedBox(height: 16),
          Text(
            p.name,
            style: textes.headlineSmall?.copyWith(color: couleurs.primary),
          ),
          const SizedBox(height: 8),
          _prix(p),
          const SizedBox(height: 8),
          Text(
            p.inStock ? 'En stock' : 'Rupture de stock',
            style: TextStyle(
              color: p.inStock ? Colors.green.shade800 : Colors.red.shade800,
            ),
          ),
          if (p.sku.isNotEmpty) Text('Réf. ${p.sku}', style: textes.bodySmall),
          const SizedBox(height: 16),
          if (p.shortDescription.isNotEmpty)
            Text(p.shortDescription, style: textes.titleMedium),
          if (p.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(p.description),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _boutonAjout(p),
        ),
      ),
    );
  }

  /// Image principale qu'on fait glisser, et une vignette par image en dessous.
  Widget _galerie(Product p) {
    if (p.images.isEmpty) {
      return const SizedBox(
        height: 250,
        child: Icon(Icons.wine_bar, size: 120),
      );
    }
    return Column(
      children: [
        SizedBox(
          height: 300,
          child: PageView(
            onPageChanged: (i) => setState(() => _imageAffichee = i),
            children: [
              for (final url in p.images)
                Image.network(url, fit: BoxFit.contain),
            ],
          ),
        ),
        if (p.images.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < p.images.length; i++)
                Container(
                  margin: const EdgeInsets.all(4),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _imageAffichee
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey.shade400,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  /// Prix en doré ; en promo, l'ancien prix est barré à côté.
  Widget _prix(Product p) {
    final dore = Theme.of(context).colorScheme.secondary;
    return Row(
      children: [
        if (p.onSale) ...[
          Text(
            p.regularPriceLabel,
            style: const TextStyle(
              decoration: TextDecoration.lineThrough,
              color: Colors.grey,
              fontSize: 18,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Text(
          p.priceLabel,
          style: TextStyle(
            color: dore,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _boutonAjout(Product p) {
    if (p.hasOptions) {
      return FilledButton(
        onPressed: p.inStock && !_ajoutEnCours ? _choisirFormat : null,
        child: Text(p.inStock ? 'Choisir le format' : 'Rupture de stock'),
      );
    }
    return FilledButton.icon(
      icon: _ajoutEnCours
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.add_shopping_cart),
      label: Text(p.inStock ? 'Ajouter au panier' : 'Rupture de stock'),
      onPressed: p.inStock && !_ajoutEnCours
          ? () => _ajouterAuPanier(p.id)
          : null,
    );
  }
}
