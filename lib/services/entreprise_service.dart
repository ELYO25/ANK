import 'package:shared_preferences/shared_preferences.dart';

/// Identifiants fiscaux de l'entreprise (NIF / STAT), propres à chaque
/// gestion commerciale, imprimés sur la facture si l'option est cochée.
class EntrepriseService {
  static const _cleNif  = 'entreprise_nif';
  static const _cleStat = 'entreprise_stat';

  static Future<({String nif, String stat})> charger() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      nif:  prefs.getString(_cleNif)  ?? '',
      stat: prefs.getString(_cleStat) ?? '',
    );
  }

  static Future<void> sauvegarder({
    required String nif,
    required String stat,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cleNif,  nif.trim());
    await prefs.setString(_cleStat, stat.trim());
  }
}
