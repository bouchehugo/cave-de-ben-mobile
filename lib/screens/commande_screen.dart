import 'package:flutter/material.dart';

import '../services/api_client.dart';

/// Passage de commande (partie de Valentin).
///
/// À faire : formulaire d'adresse (avec e-mail), choix de la livraison (shipping_rates),
/// envoi de la commande (POST /checkout, virement « bacs »), écran de confirmation avec le numéro.
class CommandeScreen extends StatefulWidget {
  const CommandeScreen({super.key});

  @override
  State<CommandeScreen> createState() => _CommandeScreenState();
}

class _CommandeScreenState extends State<CommandeScreen> {
  String? _info;

  /// Bouton de test : remplit le panier WooCommerce avec un Muscadet (id 19),
  /// pour travailler la commande sans attendre l'écran panier. À retirer à la fin.
  Future<void> _remplirPanierTest() async {
    try {
      final panier = await ApiClient.instance.post('/cart/add-item', {'id': 19, 'quantity': 2});
      setState(() => _info = '${panier['items_count']} article(s) dans le panier');
    } on ApiException catch (e) {
      setState(() => _info = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Commande')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton(
              onPressed: _remplirPanierTest,
              child: const Text('Test : ajouter 2 Muscadet au panier'),
            ),
            if (_info != null) Padding(padding: const EdgeInsets.all(12), child: Text(_info!)),
          ],
        ),
      ),
    );
  }
}
