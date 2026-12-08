import 'package:flutter/material.dart';

import '../models/category.dart';
import '../models/product.dart';
import '../services/catalogue_api.dart';
import '../services/panier_api.dart';
import 'panier_screen.dart';
import 'produit_screen.dart';

/// Écran d'accueil : les vins de la cave, en grille, filtrables par catégorie et paginés.
class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({super.key});

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  final _api = CatalogueApi();

  List<Category> _categories = [];
  int? _categorieChoisie;
  String _recherche = '';
  final _champRecherche = TextEditingController();

  final List<Product> _produits = [];
  int _page = 0;
  int _totalPages = 1;
  int _total = 0;

  bool _chargement = false;
  String? _erreur;

  /// Nombre de bouteilles dans le panier WooCommerce, affiché sur l'icône du panier.
  int _nbBouteilles = 0;

  @override
  void initState() {
    super.initState();
    _chargerCategories();
    _recharger();
    _majPanier();
  }

  Future<void> _majPanier() async {
    try {
      final panier = await PanierApi().lire();
      if (mounted) setState(() => _nbBouteilles = panier.nbArticles);
    } catch (_) {
      // le badge est un plus : sans réponse de la boutique, on ne l'affiche pas
    }
  }

  /// Ouvre un écran puis, au retour, remet le badge du panier à jour.
  Future<void> _ouvrir(Widget ecran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ecran));
    _majPanier();
  }

  Future<void> _chargerCategories() async {
    try {
      final categories = await _api.fetchCategories();
      if (mounted) setState(() => _categories = categories);
    } catch (_) {
      // Sans catégories, le catalogue reste utilisable : on n'affiche simplement pas le filtre.
    }
  }

  /// Repart de la première page (au lancement, en tirant vers le bas ou en changeant de catégorie).
  Future<void> _recharger() async {
    setState(() {
      _produits.clear();
      _page = 0;
      _totalPages = 1;
      _erreur = null;
    });
    await _pageSuivante();
  }

  Future<void> _pageSuivante() async {
    if (_chargement || _page >= _totalPages) return;
    setState(() => _chargement = true);
    try {
      final resultat = await _api.fetchProducts(
        page: _page + 1,
        categoryId: _categorieChoisie,
        recherche: _recherche,
      );
      setState(() {
        _produits.addAll(resultat.produits);
        _page++;
        _totalPages = resultat.totalPages;
        _total = resultat.total;
        _erreur = null;
      });
    } catch (e) {
      setState(() => _erreur = '$e');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  void _choisirCategorie(int? id) {
    if (id == _categorieChoisie) return;
    _categorieChoisie = id;
    _recharger();
  }

  void _rechercher(String texte) {
    if (texte.trim() == _recherche) return;
    _recherche = texte.trim();
    _recharger();
  }

  @override
  void dispose() {
    _champRecherche.dispose();
    super.dispose();
  }

  Widget _barreRecherche() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: TextField(
        controller: _champRecherche,
        textInputAction: TextInputAction.search,
        onSubmitted: _rechercher,
        decoration: InputDecoration(
          hintText: 'Rechercher un vin (ex. Chablis, rosé...)',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _recherche.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Effacer',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _champRecherche.clear();
                    _rechercher('');
                  },
                ),
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('La Cave de Ben'),
        actions: [
          IconButton(
            tooltip: 'Panier',
            icon: Badge(
              isLabelVisible: _nbBouteilles > 0,
              label: Text('$_nbBouteilles'),
              backgroundColor: Theme.of(context).colorScheme.secondary,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            onPressed: () => _ouvrir(const PanierScreen()),
          ),
        ],
      ),
      body: Column(
        children: [
          _barreRecherche(),
          if (_categories.isNotEmpty) _filtreCategories(),
          Expanded(child: _contenu()),
        ],
      ),
    );
  }

  Widget _filtreCategories() {
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          _puce('Tous', null),
          for (final c in _categories) _puce(c.name, c.id),
        ],
      ),
    );
  }

  Widget _puce(String libelle, int? id) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(libelle),
        selected: _categorieChoisie == id,
        onSelected: (_) => _choisirCategorie(id),
      ),
    );
  }

  Widget _contenu() {
    // Premier chargement
    if (_produits.isEmpty && _chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    // Erreur sans aucun produit affiché (pas de réseau, boutique éteinte...)
    if (_produits.isEmpty && _erreur != null) {
      return _messageErreur();
    }
    if (_produits.isEmpty) {
      return RefreshIndicator(
        onRefresh: _recharger,
        child: ListView(children: const [
          SizedBox(height: 120),
          Center(child: Text('Aucun vin ne correspond pour le moment.')),
        ]),
      );
    }

    final resteDesPages = _page < _totalPages;
    return RefreshIndicator(
      onRefresh: _recharger,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            sliver: SliverToBoxAdapter(
              child: Text(
                '${_produits.length} vin(s) affiché(s) sur $_total',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(12),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.62,
              ),
              itemCount: _produits.length,
              itemBuilder: (context, i) => _CarteProduit(
                product: _produits[i],
                onTap: () => _ouvrir(ProduitScreen(product: _produits[i])),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
              child: Column(
                children: [
                  if (_erreur != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_erreur!, textAlign: TextAlign.center),
                    ),
                  if (resteDesPages)
                    _chargement
                        ? const CircularProgressIndicator()
                        : OutlinedButton(
                            onPressed: _pageSuivante,
                            child: Text('Voir plus de vins (page ${_page + 1} / $_totalPages)'),
                          ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageErreur() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 48),
            const SizedBox(height: 12),
            Text(_erreur!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _recharger, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }
}

/// Une carte de la grille : image, nom, prix (barré si promo) ou « Rupture de stock ».
class _CarteProduit extends StatelessWidget {
  const _CarteProduit({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  product.imageUrl == null
                      ? const Icon(Icons.wine_bar, size: 48)
                      : Image.network(
                          product.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(Icons.wine_bar, size: 48),
                        ),
                  if (product.onSale)
                    Positioned(top: 8, left: 8, child: _badge('Promo', theme.colorScheme.primary)),
                  if (!product.inStock)
                    Positioned(top: 8, right: 8, child: _badge('Épuisé', Colors.grey.shade700)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  _prix(theme),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _prix(ThemeData theme) {
    if (!product.inStock) {
      return Text('Rupture de stock', style: TextStyle(color: Colors.grey.shade700));
    }
    final prix = Text(
      product.hasOptions ? 'à partir de ${product.priceLabel}' : product.priceLabel,
      style: TextStyle(color: theme.colorScheme.secondary, fontWeight: FontWeight.bold),
    );
    if (!product.onSale) return prix;
    return Wrap(
      spacing: 6,
      children: [
        Text(
          product.regularPriceLabel,
          style: const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey),
        ),
        prix,
      ],
    );
  }

  Widget _badge(String texte, Color couleur) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: couleur, borderRadius: BorderRadius.circular(4)),
        child: Text(texte, style: const TextStyle(color: Colors.white, fontSize: 12)),
      );
}
