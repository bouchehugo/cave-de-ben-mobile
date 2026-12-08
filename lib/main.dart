import 'package:flutter/material.dart';

import 'screens/catalogue_screen.dart';

void main() => runApp(const CaveDeBenApp());

/// Couleurs de la charte de La Cave de Ben.
const bordeaux = Color(0xFF6B1E2E);
const creme = Color(0xFFF6F1E9);
const dore = Color(0xFFB08D57);

class CaveDeBenApp extends StatelessWidget {
  const CaveDeBenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'La Cave de Ben',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: bordeaux,
          primary: bordeaux,
          secondary: dore,
          surface: creme,
        ),
        scaffoldBackgroundColor: creme,
        appBarTheme: const AppBarTheme(backgroundColor: bordeaux, foregroundColor: Colors.white),
        // cartes blanches sur fond crème, comme les fiches du site (sans la teinte rose de Material 3)
        cardTheme: const CardThemeData(color: Colors.white, surfaceTintColor: Colors.transparent),
        chipTheme: const ChipThemeData(backgroundColor: Colors.white),
      ),
      home: const CatalogueScreen(),
    );
  }
}
