import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';

/// Erreur renvoyée par la boutique, avec un message lisible par le client.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Client commun à toute l'application : un seul endroit connaît l'adresse
/// de la Store API et garde le jeton du panier (Cart-Token).
///
/// Aucune clé d'API ici : la Store API est publique, c'est elle qu'utilise le site.
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  static const store = '$baseUrl/wp-json/wc/store/v1';

  /// Jeton du panier, remis par la boutique au premier appel et renvoyé ensuite.
  String? cartToken;

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'Cart-Token': ?cartToken,
  };

  /// GET sur la Store API. Renvoie la réponse brute (utile pour lire les en-têtes).
  Future<http.Response> get(String chemin) async {
    final res = await _envoyer(
      () => http.get(Uri.parse('$store$chemin'), headers: _headers),
    );
    return res;
  }

  /// POST JSON sur la Store API. Renvoie le corps décodé.
  Future<dynamic> post(String chemin, Map<String, dynamic> corps) async {
    final res = await _envoyer(
      () => http.post(
        Uri.parse('$store$chemin'),
        headers: _headers,
        body: jsonEncode(corps),
      ),
    );
    return jsonDecode(res.body);
  }

  Future<http.Response> _envoyer(
    Future<http.Response> Function() requete,
  ) async {
    final http.Response res;
    try {
      res = await requete().timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException(
        'Impossible de joindre la boutique. Vérifiez la connexion.',
      );
    }
    cartToken = res.headers['cart-token'] ?? cartToken;
    if (res.statusCode >= 400) {
      throw ApiException(_messageErreur(res), statusCode: res.statusCode);
    }
    return res;
  }

  /// Les erreurs de la Store API ont la forme { code, message, data: { status } }.
  String _messageErreur(http.Response res) {
    try {
      final corps = jsonDecode(res.body);
      if (corps is Map && corps['message'] is String) {
        return _sansHtml(corps['message']);
      }
    } catch (_) {}
    return 'Erreur ${res.statusCode}';
  }

  /// Les URL d'images renvoyées par WordPress pointent sur l'adresse du site
  /// (localhost, xxx.local). L'émulateur ne les connaît pas : on les fait passer
  /// par la même adresse que l'API.
  static String? corrigerUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    final image = Uri.parse(url);
    final hote = image.host;
    if (hote == 'localhost' || hote == '127.0.0.1' || hote.endsWith('.local')) {
      final base = Uri.parse(baseUrl);
      return image
          .replace(scheme: base.scheme, host: base.host, port: base.port)
          .toString();
    }
    return url;
  }

  static String _sansHtml(String s) =>
      s.replaceAll(RegExp(r'<[^>]*>'), '').trim();
}
