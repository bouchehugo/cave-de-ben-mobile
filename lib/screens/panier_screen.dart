import 'package:flutter/material.dart';

import '../models/panier.dart';
import '../models/product.dart';
import '../services/api_client.dart';
import '../services/panier_api.dart';
import 'commande_screen.dart';

/// Écran du panier (partie de Ben).
///
/// Le panier est enregistré dans WooCommerce : à chaque action (+, -, supprimer),
/// on envoie la demande à la boutique et on affiche le panier qu'elle renvoie.
class PanierScreen extends StatefulWidget {
  const PanierScreen({super.key});

  @override
  State<PanierScreen> createState() => _PanierScreenState();
}

class _PanierScreenState extends State<PanierScreen> {
  final _api = PanierApi();
  Panier? _panier;
  String? _erreur;
  bool _enCours = false;

  @override
  void initState() {
    super.initState();
    _executer(_api.lire);
  }

  /// Lance une action sur le panier, puis affiche le résultat ou l'erreur de la boutique.
  Future<void> _executer(Future<Panier> Function() action) async {
    setState(() => _enCours = true);
    try {
      final panier = await action();
      if (!mounted) return;
      setState(() {
        _panier = panier;
        _erreur = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (_panier == null) {
        setState(() => _erreur = e.message);
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  void _diminuer(LignePanier ligne) {
    if (ligne.quantite > 1) {
      _executer(() => _api.changerQuantite(ligne.key, ligne.quantite - 1));
    } else {
      _executer(() => _api.retirer(ligne.key));
    }
  }

  Future<void> _commander() async {
    final panier = _panier;
    if (panier == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CommandeScreen(panierInitial: panier)),
    );
    if (!mounted) return;
    // au retour, le panier a peut-être été vidé par la commande
    await _executer(_api.lire);
  }

  @override
  Widget build(BuildContext context) {
    final panier = _panier;

    return Scaffold(
      appBar: AppBar(title: const Text('Panier')),
      body: Column(
        children: [
          if (_enCours) const LinearProgressIndicator(),
          Expanded(child: _contenu(panier)),
        ],
      ),
      bottomNavigationBar: panier == null || panier.estVide
          ? null
          : _recapitulatif(panier),
    );
  }

  Widget _contenu(Panier? panier) {
    if (_erreur != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_erreur!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _executer(_api.lire),
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }
    if (panier == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (panier.estVide) {
      return const Center(child: Text('Votre panier est vide'));
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _messageLivraison(panier),
        const SizedBox(height: 8),
        for (final ligne in panier.lignes) _ligne(ligne),
      ],
    );
  }

  /// « Plus que X € pour la livraison offerte », ou « Livraison offerte ! ».
  Widget _messageLivraison(Panier panier) {
    final reste = panier.restePourLivraisonOfferte;
    final couleurs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: couleurs.secondary, width: 4)),
      ),
      child: Text(
        reste > 0
            ? 'Plus que ${euros(reste)} pour la livraison offerte'
            : 'Livraison offerte !',
        style: TextStyle(color: couleurs.primary, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _ligne(LignePanier ligne) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            ligne.imageUrl == null
                ? const Icon(Icons.wine_bar, size: 48)
                : Image.network(
                    ligne.imageUrl!,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                  ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ligne.nom,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${euros(ligne.prixUnitaire)} x ${ligne.quantite} = ${euros(ligne.totalLigne)}',
                  ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Diminuer',
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: _enCours ? null : () => _diminuer(ligne),
                      ),
                      Text('${ligne.quantite}'),
                      IconButton(
                        tooltip: 'Augmenter',
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: _enCours
                            ? null
                            : () => _executer(
                                () => _api.changerQuantite(
                                  ligne.key,
                                  ligne.quantite + 1,
                                ),
                              ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Supprimer',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: _enCours
                            ? null
                            : () => _executer(() => _api.retirer(ligne.key)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Totaux calculés par WooCommerce, et le bouton « Commander » (écran de Valentin).
  Widget _recapitulatif(Panier panier) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ligneTotal(
              'Vins (${panier.nbArticles})',
              euros(panier.totalArticles),
            ),
            _ligneTotal('Livraison', euros(panier.totalLivraison)),
            _ligneTotal('Total TTC', euros(panier.total), gras: true),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _enCours ? null : _commander,
                child: const Text('Commander'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ligneTotal(String libelle, String montant, {bool gras = false}) {
    final style = TextStyle(
      fontWeight: gras ? FontWeight.bold : FontWeight.normal,
      fontSize: gras ? 18 : 14,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(libelle, style: style),
        Text(montant, style: style),
      ],
    );
  }
}
