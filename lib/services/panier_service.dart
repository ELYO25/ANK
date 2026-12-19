import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class PanierService {
  static const _cle = 'panier_en_cours';

  /// Sauvegarde le panier en cours (articles, client, remise, mode de paiement).
  static Future<void> sauvegarder({
    required int numFacture,
    required List<Map<String, dynamic>> lignes,
    required int? clientId,
    required String clientNom,
    required double remise,
    required String modePaiement,
    bool avecNifstat = false,
    int? suiteDeId,
    double montantPrecedent = 0,
    String commandePar = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final donnees = {
      'numFacture': numFacture,
      'lignes': lignes,
      'clientId': clientId,
      'clientNom': clientNom,
      'remise': remise,
      'modePaiement': modePaiement,
      'avecNifstat': avecNifstat,
      'suiteDeId': suiteDeId,
      'montantPrecedent': montantPrecedent,
      'commandePar': commandePar,
      'timestamp': DateTime.now().toIso8601String(),
    };
    await prefs.setString(_cle, jsonEncode(donnees));
  }

  /// Récupère le panier sauvegardé, ou null s'il n'y en a pas.
  static Future<Map<String, dynamic>?> charger() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_cle);
    if (json == null) return null;
    try {
      return jsonDecode(json) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Efface le panier sauvegardé.
  static Future<void> effacer() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cle);
  }
}
