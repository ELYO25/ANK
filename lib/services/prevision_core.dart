import 'dart:math';
import 'random_forest.dart';

/// Moteur de prévision des ventes (Dart pur, sans Flutter).
///
/// Pour chaque article :
///  1. prévision de base = niveau récent × profil du jour de la semaine
///     × profil de la période du mois ;
///  2. une Random Forest, entraînée sur l'historique de TOUS les articles,
///     corrige cette base (tendance, saison de l'an dernier, régularité…) ;
///  3. la précision affichée est mesurée sur les 3 derniers mois, avec un
///     modèle qui ne les a jamais vus.
const horizon = 30;
const _fenetreNiveau = 56;
const _minJoursBase = 28;   // en dessous : simple moyenne
const _minJoursForet = 120; // en dessous : pas de correction par la forêt
const _minExemples = 150;
const _maxExemples = 20000;
const _reculsTest = [90, 60, 30];
const _seuilPic = 3.0;

DateTime _date(int epochJours) =>
    DateTime.utc(1970).add(Duration(days: epochJours));

double _moy(List<double> v, int from, int to) {
  from = max(0, from);
  if (to <= from) return 0;
  double s = 0;
  for (int i = from; i < to; i++) { s += v[i]; }
  return s / (to - from);
}

int _segment(int jourDuMois) => min(5, (jourDuMois - 1) ~/ 5);

/// Série « nettoyée » servant à estimer le niveau habituel : les pics
/// exceptionnels sont écrêtés, et les arrêts de vente (au moins 3 jours à zéro
/// pour un article vendu presque tous les jours) sont remplacés par le niveau
/// habituel. Chaque jour n'est corrigé qu'à partir des jours qui le précèdent.
List<double> _nettoyer(List<double> v) {
  final n = v.length;
  final c = List<double>.from(v);
  double sommeNz = 0; // somme (écrêtée) des jours vendus, 56 derniers jours
  int nz = 0, zeros = 0, suite = 0;
  for (int i = 0; i < n; i++) {
    final w = min(i, _fenetreNiveau);
    if (v[i] == 0) { suite++; } else { suite = 0; }
    if (w >= _minJoursBase) {
      final moyNz = nz > 0 ? sommeNz / nz : 0.0;
      if (nz >= 10 && v[i] > _seuilPic * moyNz) c[i] = _seuilPic * moyNz;
      if (suite >= 3 && zeros - (suite - 1) <= 0.15 * w) {
        final m = sommeNz / w;
        for (int k = i - suite + 1; k <= i; k++) { c[k] = m; }
      }
    }
    if (v[i] > 0) { sommeNz += c[i]; nz++; } else { zeros++; }
    if (i >= _fenetreNiveau) {
      final o = i - _fenetreNiveau;
      if (v[o] > 0) { sommeNz -= min(c[o], v[o]); nz--; } else { zeros--; }
    }
  }
  return c;
}

class _Base {
  final List<double> jours; // prévision de base des 30 prochains jours
  final double total;
  final List<double> x;     // variables d'entrée de la forêt
  _Base(this.jours, this.total, this.x);
}

/// Prévision de base à l'origine t : n'utilise que v[0..t).
_Base _base(List<double> v, int t, int debut) {
  final w = min(_fenetreNiveau, t);
  final niveau = _moy(v, t - w, t);

  final wf = List<double>.filled(7, 1.0);
  final sf = List<double>.filled(6, 1.0);
  if (niveau > 0) {
    // Jour de la semaine : 12 dernières semaines
    final a = max(0, t - 84);
    final mw = _moy(v, a, t);
    if (mw > 0) {
      final s = List<double>.filled(7, 0), c = List<double>.filled(7, 0);
      for (int i = a; i < t; i++) {
        final k = _date(debut + i).weekday - 1;
        s[k] += v[i]; c[k]++;
      }
      for (int k = 0; k < 7; k++) {
        wf[k] = (s[k] + 2 * mw) / (c[k] + 2) / mw;
      }
    }
    // Période du mois (par tranches de 5 jours) : 6 derniers mois
    final b = max(0, t - 180);
    final ms = _moy(v, b, t);
    if (ms > 0 && t - b >= 60) {
      final s = List<double>.filled(6, 0), c = List<double>.filled(6, 0);
      for (int i = b; i < t; i++) {
        final k = _segment(_date(debut + i).day);
        s[k] += v[i]; c[k]++;
      }
      for (int k = 0; k < 6; k++) {
        sf[k] = (s[k] + 10 * ms) / (c[k] + 10) / ms;
      }
    }
  }
  double norme = 0;
  for (int i = t - w; i < t; i++) {
    final d = _date(debut + i);
    norme += wf[d.weekday - 1] * sf[_segment(d.day)];
  }
  norme = w > 0 && norme > 0 ? norme / w : 1;

  final jours = List<double>.filled(horizon, 0);
  double total = 0;
  for (int h = 0; h < horizon; h++) {
    final d = _date(debut + t + h);
    jours[h] = niveau * wf[d.weekday - 1] * sf[_segment(d.day)] / norme;
    total += jours[h];
  }

  double r(double a) => niveau > 0 ? min(4.0, a / niveau) : 1.0;

  // Évolution observée à la même période l'an dernier
  double an = 1, aAn = 0;
  if (t >= 365 + _fenetreNiveau) {
    final avant = _moy(v, t - 365 - _fenetreNiveau, t - 365);
    final apres = _moy(v, t - 365, t - 365 + horizon);
    if (avant > 0) { an = (apres / avant).clamp(0.25, 4.0); aAn = 1; }
  }
  int zeros = 0;
  for (int i = t - w; i < t; i++) { if (v[i] == 0) zeros++; }
  int sansVente = 0;
  for (int i = t - 1; i >= 0 && v[i] == 0 && sansVente < 30; i--) { sansVente++; }
  double s1 = 0, s2 = 0;
  int ns = 0;
  for (int k = 0; k < 8 && t - 7 * (k + 1) >= 0; k++) {
    final sem = _moy(v, t - 7 * (k + 1), t - 7 * k) * 7;
    s1 += sem; s2 += sem * sem; ns++;
  }
  final cv = ns > 1 && s1 > 0
      ? sqrt(max(0, s2 / ns - (s1 / ns) * (s1 / ns))) / (s1 / ns)
      : 0.0;

  return _Base(jours, total, [
    r(_moy(v, t - 14, t)),
    r(_moy(v, t - 28, t)),
    r(_moy(v, t - 90, t)),
    r(_moy(v, t - 180, t)),
    an,
    aAn,
    w > 0 ? zeros / w : 0,
    sansVente.toDouble(),
    cv,
    log(niveau + 0.01),
    niveau > 0 ? total / (niveau * horizon) : 1,
    _date(debut + t + horizon ~/ 2).month.toDouble(),
  ]);
}

double _somme(List<double> v, int from, int to) {
  double s = 0;
  for (int i = from; i < to; i++) { s += v[i]; }
  return s;
}

/// [series] : articleId -> ventes journalières (zéros inclus).
/// [debuts] : jour du 1er élément de chaque série (jours depuis 1970, UTC).
/// [dernierJourPartiel] : la dernière valeur est la journée en cours, encore
/// incomplète ; elle est complétée par la prévision du jour.
Map<int, Map<String, Object?>> calculerPrevisions(
  Map<int, List<double>> series,
  Map<int, int> debuts, {
  bool dernierJourPartiel = false,
}) {
  final brut = <int, List<double>>{}, net = <int, List<double>>{};
  series.forEach((id, s) {
    var v = s;
    final n = v.length;
    if (dernierJourPartiel && n > _minJoursBase) {
      final attendu = _base(_nettoyer(v.sublist(0, n - 1)), n - 1, debuts[id]!)
          .jours[0];
      if (attendu > v[n - 1]) v = List<double>.from(v)..[n - 1] = attendu;
    }
    brut[id] = v;
    net[id] = _nettoyer(v);
  });

  // 1. Exemples d'apprentissage, tous articles confondus
  int origines = 0;
  brut.forEach((id, v) {
    if (v.length >= _minJoursForet + horizon) {
      origines += (v.length - horizon - _minJoursForet) ~/ 7 + 1;
    }
  });
  final int pas = 7 * max(1, (origines / _maxExemples).ceil());
  final x = <List<double>>[], y = <double>[];
  final xPasse = <List<double>>[], yPasse = <double>[];
  brut.forEach((id, v) {
    final n = v.length;
    for (int t = n - horizon; t >= _minJoursForet; t -= pas) {
      final b = _base(net[id]!, t, debuts[id]!);
      if (b.total <= 0) continue;
      final cible = min(3.0, _somme(v, t, t + horizon) / b.total);
      x.add(b.x);
      y.add(cible);
      // Exemples entièrement antérieurs à la période de test
      if (t + horizon <= n - _reculsTest.first) {
        xPasse.add(b.x);
        yPasse.add(cible);
      }
    }
  });
  RandomForestRegressor? foret, foretTest;
  if (x.length >= _minExemples) {
    foret = RandomForestRegressor()..fit(x, y);
  }
  if (xPasse.length >= _minExemples) {
    foretTest = RandomForestRegressor()..fit(xPasse, yPasse);
  }

  // 2. Précision mesurée sur les 3 derniers mois (jamais vus par foretTest)
  final errArt = <int, double>{}, totArt = <int, double>{};
  double errGlobal = 0, totGlobal = 0;
  brut.forEach((id, v) {
    final n = v.length;
    double e = 0, tot = 0;
    for (final recul in _reculsTest) {
      final t = n - recul;
      if (t < _minJoursBase) continue;
      final b = _base(net[id]!, t, debuts[id]!);
      double p = b.total;
      if (foretTest != null && t >= _minJoursForet && p > 0) {
        p *= foretTest.predict(b.x);
      }
      final reel = _somme(v, t, t + horizon);
      e += (p - reel).abs();
      tot += reel;
    }
    if (tot > 0) {
      errArt[id] = e; totArt[id] = tot;
      errGlobal += e; totGlobal += tot;
    }
  });
  final fiabGlobale =
      totGlobal > 0 ? (1 - errGlobal / totGlobal).clamp(0.0, 1.0) : null;

  // 3. Prévision de chaque article
  final out = <int, Map<String, Object?>>{};
  brut.forEach((id, v) {
    final n = v.length;
    final moyenne = _moy(v, n - min(30, n), n);
    if (n < _minJoursBase) {
      out[id] = {
        'j': moyenne, 's': moyenne * 7, 'm': moyenne * 30, 'moy': moyenne,
        't': 'stable', 'f': null, 'rf': false,
      };
      return;
    }
    final b = _base(net[id]!, n, debuts[id]!);
    double ratio = 1;
    bool parForet = false;
    if (foret != null && n >= _minJoursForet && b.total > 0) {
      ratio = foret.predict(b.x);
      parForet = true;
    }
    final mois = b.total * ratio;
    final sem = _somme(b.jours, 0, 7) * ratio;

    double? fiab;
    if (totArt.containsKey(id) && fiabGlobale != null) {
      final propre = (1 - errArt[id]! / totArt[id]!).clamp(0.0, 1.0);
      // 3 mesures par article, c'est peu : on tempère avec la précision
      // moyenne constatée sur l'ensemble des articles.
      fiab = (propre + fiabGlobale) / 2;
    }

    final recent = moyenne * 30;
    String t = 'stable';
    if (recent > 0 && mois > recent * 1.15) t = 'hausse';
    if (recent > 0 && mois < recent * 0.85) t = 'baisse';
    out[id] = {
      'j': b.jours[0] * ratio, 's': sem, 'm': mois, 'moy': moyenne,
      't': t, 'f': fiab, 'rf': parForet,
    };
  });
  return out;
}
