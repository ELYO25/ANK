import 'package:flutter/foundation.dart';
import 'prevision_core.dart';

class PrevisionResult {
  final double  prevJ;
  final double  prevSemaine;
  final double  prevMois;
  final double  moyenneJ;
  final String  tendance;
  final double? fiabilite;   // 0..1 — null si non mesurable
  final bool    parForet;    // false = historique trop court pour la forêt

  const PrevisionResult({
    required this.prevJ,
    required this.prevSemaine,
    required this.prevMois,
    required this.moyenneJ,
    required this.tendance,
    required this.fiabilite,
    required this.parForet,
  });
}

/// [series] : articleId -> ventes journalières (zéros inclus), la dernière
/// valeur correspondant à aujourd'hui. [debutEpochJours] : jour du 1er élément
/// de chaque série, en jours depuis 1970 (UTC).
class PrevisionService {
  static Future<Map<int, PrevisionResult>> calculer(
    Map<int, List<double>> series,
    Map<int, int> debutEpochJours,
  ) async {
    final raw = await compute(_calculerTout, {
      'series': series,
      'debut':  debutEpochJours,
    });
    return raw.map((id, m) => MapEntry(
        id,
        PrevisionResult(
          prevJ:       m['j'] as double,
          prevSemaine: m['s'] as double,
          prevMois:    m['m'] as double,
          moyenneJ:    m['moy'] as double,
          tendance:    m['t'] as String,
          fiabilite:   m['f'] as double?,
          parForet:    m['rf'] as bool,
        )));
  }
}

Map<int, Map<String, Object?>> _calculerTout(Map<String, Object> args) =>
    calculerPrevisions(
      args['series'] as Map<int, List<double>>,
      args['debut'] as Map<int, int>,
      dernierJourPartiel: true,
    );
