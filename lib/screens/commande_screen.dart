import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/api_client.dart';
import '../services/commande_api.dart';

class CommandeScreen extends StatefulWidget {
  const CommandeScreen({super.key});

  @override
  State<CommandeScreen> createState() => _CommandeScreenState();
}

class _CommandeScreenState extends State<CommandeScreen> {
  final _formulaire = GlobalKey<FormState>();
  final _prenom = TextEditingController();
  final _nom = TextEditingController();
  final _email = TextEditingController();
  final _telephone = TextEditingController();
  final _adresse = TextEditingController();
  final _codePostal = TextEditingController();
  final _ville = TextEditingController();
  final _api = CommandeApi();

  EtatCommande? _panier;
  String? _erreurChargement;
  bool _occupe = false;
  bool _totalCalcule = false;
  bool _majeurEtCgv = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _erreurChargement = null;
      _panier = null;
    });
    try {
      final panier = await _api.lire();
      if (mounted) setState(() => _panier = panier);
    } catch (erreur) {
      if (mounted) setState(() => _erreurChargement = '$erreur');
    }
  }

  @override
  void dispose() {
    for (final champ in [
      _prenom,
      _nom,
      _email,
      _telephone,
      _adresse,
      _codePostal,
      _ville,
    ]) {
      champ.dispose();
    }
    super.dispose();
  }

  AdresseClient get _client => AdresseClient(
    prenom: _prenom.text.trim(),
    nom: _nom.text.trim(),
    email: _email.text.trim(),
    telephone: _telephone.text.trim(),
    adresse: _adresse.text.trim(),
    codePostal: _codePostal.text.trim(),
    ville: _ville.text.trim(),
  );

  void _erreur(Object erreur) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$erreur')));
  }

  Future<void> _calculer() async {
    if (!(_formulaire.currentState?.validate() ?? false)) return;
    setState(() => _occupe = true);
    try {
      final panier = await _api.calculerLivraison(_client);
      if (!mounted) return;
      setState(() {
        _panier = panier;
        _totalCalcule = true;
      });
    } catch (erreur) {
      _erreur(erreur);
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  Future<void> _choisirLivraison(ModeLivraison mode) async {
    setState(() => _occupe = true);
    try {
      final panier = await _api.choisirLivraison(mode);
      if (!mounted) return;
      setState(() => _panier = panier);
    } catch (erreur) {
      _erreur(erreur);
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  Future<void> _confirmer() async {
    if (!_totalCalcule || !_majeurEtCgv) return;
    setState(() => _occupe = true);
    try {
      final total = _panier!.totalCentimes;
      final commande = await _api.passer(_client, total);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ConfirmationScreen(commande: commande, total: _panier!.total),
        ),
      );
    } on ApiException catch (erreur) {
      if (erreur.statusCode == 409) {
        try {
          final panier = await _api.lire();
          if (mounted) {
            setState(() {
              _panier = panier;
              _totalCalcule = false;
            });
          }
        } catch (_) {
          // La prochaine tentative recalculera le panier avec l'adresse.
        }
      }
      _erreur(erreur);
    } catch (erreur) {
      _erreur(erreur);
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final panier = _panier;
    return Scaffold(
      appBar: AppBar(title: const Text('Vos coordonnées')),
      body: _erreurChargement != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_erreurChargement!),
                  FilledButton(
                    onPressed: _charger,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            )
          : panier == null
          ? const Center(child: CircularProgressIndicator())
          : panier.estVide
          ? const Center(child: Text('Votre panier est vide'))
          : Form(
              key: _formulaire,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _champ(_prenom, 'Prénom'),
                  _champ(_nom, 'Nom'),
                  _champ(
                    _email,
                    'Adresse e-mail',
                    clavier: TextInputType.emailAddress,
                    validateur: (v) =>
                        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)
                        ? null
                        : 'Adresse e-mail invalide',
                  ),
                  _champ(
                    _telephone,
                    'Téléphone',
                    clavier: TextInputType.phone,
                    validateur: (v) =>
                        RegExp(r'^(?:0[1-9]\d{8}|\+33[1-9]\d{8})$')
                            .hasMatch(v.replaceAll(' ', ''))
                        ? null
                        : 'Numéro français invalide',
                  ),
                  _champ(_adresse, 'Adresse'),
                  _champ(
                    _codePostal,
                    'Code postal',
                    clavier: TextInputType.number,
                    validateur: (v) => RegExp(r'^\d{5}$').hasMatch(v)
                        ? null
                        : 'Cinq chiffres attendus',
                  ),
                  _champ(_ville, 'Ville'),
                  const SizedBox(height: 8),
                  Text(
                    _totalCalcule
                        ? 'Livraison : ${euros(panier.livraison)} — Total TTC : ${euros(panier.total)}'
                        : 'Total provisoire : ${euros(panier.total)}. Calculez la livraison avant de commander.',
                  ),
                  if (_totalCalcule) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Livraison',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (panier.livraisonNecessaire &&
                        panier.modesLivraison.isEmpty)
                      const Text(
                        'Aucun mode de livraison disponible pour cette adresse.',
                      ),
                    for (final mode in panier.modesLivraison)
                      ListTile(
                        leading: Icon(
                          mode.choisi
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                        ),
                        title: Text('${mode.nom} — ${euros(mode.prix)}'),
                        selected: mode.choisi,
                        onTap: _occupe || mode.choisi
                            ? null
                            : () => _choisirLivraison(mode),
                      ),
                    const SizedBox(height: 8),
                    const Text('Paiement : virement bancaire'),
                    if (!panier.moyensPaiement.contains('bacs'))
                      const Text(
                        'Le virement bancaire est indisponible sur cette boutique.',
                      ),
                  ],
                  CheckboxListTile(
                    value: _majeurEtCgv,
                    onChanged: (v) => setState(() => _majeurEtCgv = v ?? false),
                    title: const Text(
                      'J’accepte les CGV et je certifie avoir 18 ans ou plus.',
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
                  const Text(
                    'L’abus d’alcool est dangereux pour la santé, à consommer avec modération.',
                  ),
                ],
              ),
            ),
      bottomNavigationBar: panier == null || panier.estVide
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed:
                      _occupe ||
                          (_totalCalcule &&
                              (!_majeurEtCgv ||
                                  !panier.moyensPaiement.contains('bacs') ||
                                  (panier.livraisonNecessaire &&
                                      !panier.modesLivraison.any(
                                        (m) => m.choisi,
                                      ))))
                      ? null
                      : (_totalCalcule ? _confirmer : _calculer),
                  child: _occupe
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          _totalCalcule
                              ? 'Confirmer la commande ${euros(panier.total)}'
                              : 'Calculer le total',
                        ),
                ),
              ),
            ),
    );
  }

  Widget _champ(
    TextEditingController controleur,
    String libelle, {
    TextInputType? clavier,
    String? Function(String)? validateur,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextFormField(
        controller: controleur,
        keyboardType: clavier,
        onChanged: (_) {
          if (_totalCalcule) setState(() => _totalCalcule = false);
        },
        decoration: InputDecoration(
          labelText: libelle,
          border: const OutlineInputBorder(),
        ),
        validator: (valeur) {
          final texte = (valeur ?? '').trim();
          if (texte.isEmpty) return 'Champ à remplir';
          return validateur?.call(texte);
        },
      ),
    );
  }
}

class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen({
    super.key,
    required this.commande,
    required this.total,
  });

  final Commande commande;
  final double total;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_outline, size: 72),
              const SizedBox(height: 16),
              Text(
                'Commande n° ${commande.numero} enregistrée',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                '${euros(total)} TTC — en attente du virement bancaire.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                child: const Text('Retour à la boutique'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
