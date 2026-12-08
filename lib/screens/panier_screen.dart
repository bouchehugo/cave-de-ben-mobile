import 'package:flutter/material.dart';

import 'commande_screen.dart';

/// Écran du panier (partie de Ben).
///
/// À faire : lignes du panier (nom, quantité, prix), boutons + / - / supprimer, total,
/// message « Plus que X € pour la livraison offerte » (seuilLivraisonOfferte dans config.dart).
class PanierScreen extends StatelessWidget {
  const PanierScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panier')),
      body: const Center(child: Text('Votre panier est vide')),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CommandeScreen()),
          ),
          child: const Text('Commander'),
        ),
      ),
    );
  }
}
