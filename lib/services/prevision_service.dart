import 'dart:math';
import 'package:flutter/foundation.dart';
import 'random_forest.dart';

class PrevisionResult {
  final double  prevJ;
  final double  prevSemaine;
  final double  prevMois;
  final double  moyenneJ;
  final String  tendance;
  final double? fiabilite;   // 0..1 — null si non mesurable
  final bool    parForet;    // false = simple moyenne (historique insuffisant)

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

const _minJours      = 90;  // historique minimum pour entraîner la forêt
const _minJoursVente = 15;
const _jourTest      = 28;
const _horizon       = 30;

Map<int, Map<String, Object?>> _calculerTout(Map<String, Object> args) {
  final series = args['series'] as Map<int, List<double>>;
  final debut  = args['debut']  as Map<int, int>;
  final out    = <int, Map<String, Object?>>{};
  series.forEach((id, vals) {
    out[id] = _previsionArticle(vals, debut[id]!);
  });
  return out;
}

DateTime _date(int epochJours) =>
    DateTime.utc(1970).add(Duration(days: epochJours));

double _moy(List<double> v, int from, int to) {
  from = max(0, from);
  if (to <= from) return 0;
  double s = 0;
  for (int i = from; i < to; i++) { s += v[i]; }
  return s / (to - from);
}

// Variables pour le jour idx, calculées uniquement avec les jours précédents
List<double> _features(List<double> v, int idx, int debut) {
  final d   = _date(debut + idx);
  final m90 = _moy(v, idx - 90, idx);
  final aPrecedente = idx >= 372 ? _moy(v, idx - 365 - 15, idx - 365 + 15) : m90;
  return [
    d.weekday.toDouble(),
    d.day.toDouble(),
    d.month.toDouble(),
    _moy(v, idx - 7, idx),
    _moy(v, idx - 30, idx),
    m90,
    aPrecedente,
    idx >= 1 ? v[idx - 1] : 0,
    idx >= 7 ? v[idx - 7] : 0,
  ];
}

RandomForestRegressor _entrainer(List<double> v, int debut, int fin) {
  final x = <List<double>>[], y = <double>[];
  for (int i = 30; i < fin; i++) {
    x.add(_features(v, i, debut));
    y.add(v[i]);
  }
  return RandomForestRegressor()..fit(x, y);
}

Map<String, Object?> _previsionArticle(List<double> v, int debut) {
  final n = v.length;
  final fenetre = min(30, n);
  final moyenne = _moy(v, n - fenetre, n);
  final joursVente = v.where((e) => e > 0).length;

  if (n < _minJours || joursVente < _minJoursVente) {
    return {
      'j': moyenne, 's': moyenne * 7, 'm': moyenne * 30, 'moy': moyenne,
      't': _tendanceSimple(v), 'f': null, 'rf': false,
    };
  }

  // Fiabilité : on teste sur les derniers jours, non vus à l'entraînement
  double? fiabilite;
  final test = n - _jourTest;
  if (test - 30 >= 60) {
    final rf = _entrainer(v, debut, test);
    double err = 0, tot = 0;
    for (int i = test; i < n; i++) {
      err += (rf.predict(_features(v, i, debut)) - v[i]).abs();
      tot += v[i];
    }
    if (tot > 0) fiabilite = (1 - err / tot).clamp(0.0, 1.0);
  }

  // Prévision récursive sur 30 jours avec le modèle entraîné sur tout
  final rf   = _entrainer(v, debut, n);
  final ext  = List<double>.from(v);
  for (int k = 0; k < _horizon; k++) {
    final p = rf.predict(_features(ext, ext.length, debut));
    ext.add(p < 0 ? 0 : p);
  }
  final futur = ext.sublist(n);
  final mois  = futur.fold<double>(0, (a, b) => a + b);
  final sem   = futur.take(7).fold<double>(0, (a, b) => a + b);

  final recent = _moy(v, n - 30, n) * 30;
  String t = 'stable';
  if (recent > 0 && mois > recent * 1.15) t = 'hausse';
  if (recent > 0 && mois < recent * 0.85) t = 'baisse';

  return {
    'j': futur.first, 's': sem, 'm': mois, 'moy': moyenne,
    't': t, 'f': fiabilite, 'rf': true,
  };
}

String _tendanceSimple(List<double> v) {
  final n = v.length;
  if (n < 14) return 'stable';
  final a = _moy(v, n - 14, n - 7), b = _moy(v, n - 7, n);
  if (b > a * 1.2) return 'hausse';
  if (b < a * 0.8) return 'baisse';
  return 'stable';
}
