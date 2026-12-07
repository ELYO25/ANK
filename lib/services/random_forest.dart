import 'dart:math';
import 'dart:typed_data';

/// Random Forest de régression en Dart pur (aucune dépendance).
/// Les variables sont découpées en classes (histogrammes) une seule fois,
/// ce qui rend l'entraînement rapide même sur des milliers d'exemples.
class RandomForestRegressor {
  final int nTrees;
  final int maxDepth;
  final int minLeaf;
  final int maxBins;
  final double mtryFrac;
  final int seed;
  final List<_Node> _trees = [];

  RandomForestRegressor({
    this.nTrees   = 60,
    this.maxDepth = 7,
    this.minLeaf  = 15,
    this.maxBins  = 32,
    this.mtryFrac = 0.5,
    this.seed     = 42,
  });

  late List<Float64List> _edges;
  late List<Uint8List> _bins;
  late Float64List _y;

  void fit(List<List<double>> x, List<double> y) {
    _trees.clear();
    final n = x.length;
    if (n == 0) return;
    final nFeat = x.first.length;
    final rnd = Random(seed);
    _y = Float64List.fromList(y);

    _edges = [];
    _bins = [];
    final pas = max(1, n ~/ 4000);
    for (int f = 0; f < nFeat; f++) {
      final ech = <double>[];
      for (int i = 0; i < n; i += pas) { ech.add(x[i][f]); }
      ech.sort();
      final e = <double>[];
      for (int b = 1; b < maxBins; b++) {
        final q = ech[(b * ech.length) ~/ maxBins];
        if (e.isEmpty || q > e.last) e.add(q);
      }
      // La dernière classe (> dernier seuil) doit pouvoir exister
      if (e.isNotEmpty && e.last >= ech.last) e.removeLast();
      final edges = Float64List.fromList(e);
      final col = Uint8List(n);
      for (int i = 0; i < n; i++) {
        final v = x[i][f];
        int lo = 0, hi = edges.length;
        while (lo < hi) {
          final mid = (lo + hi) >> 1;
          if (v <= edges[mid]) { hi = mid; } else { lo = mid + 1; }
        }
        col[i] = lo;
      }
      _edges.add(edges);
      _bins.add(col);
    }

    final mtry = max(1, (nFeat * mtryFrac).round());
    final feats = List<int>.generate(nFeat, (i) => i);
    for (int t = 0; t < nTrees; t++) {
      final idx = Int32List(n);
      for (int i = 0; i < n; i++) { idx[i] = rnd.nextInt(n); }
      _trees.add(_build(idx, 0, n, 0, rnd, mtry, feats));
    }
    _bins = [];
  }

  double predict(List<double> row) {
    if (_trees.isEmpty) return 0;
    double s = 0;
    for (final t in _trees) {
      var node = t;
      while (node.left != null) {
        node = row[node.feature] <= node.threshold ? node.left! : node.right!;
      }
      s += node.value;
    }
    return s / _trees.length;
  }

  final Float64List _hs = Float64List(256);
  final Int32List _hc = Int32List(256);

  // Construit le nœud sur idx[from, to) ; idx est réordonné sur place
  _Node _build(Int32List idx, int from, int to, int depth, Random rnd,
      int mtry, List<int> feats) {
    final n = to - from;
    double sum = 0;
    for (int k = from; k < to; k++) { sum += _y[idx[k]]; }
    final mean = sum / n;
    if (depth >= maxDepth || n < 2 * minLeaf) return _Node.leaf(mean);

    feats.shuffle(rnd);
    int bestF = -1, bestB = 0;
    double bestGain = sum * sum / n + 1e-9;

    for (int m = 0; m < mtry; m++) {
      final f = feats[m];
      final nb = _edges[f].length + 1;
      if (nb < 2) continue;
      final col = _bins[f];
      for (int b = 0; b < nb; b++) { _hs[b] = 0; _hc[b] = 0; }
      for (int k = from; k < to; k++) {
        final i = idx[k];
        final b = col[i];
        _hs[b] += _y[i];
        _hc[b]++;
      }
      double sl = 0;
      int nl = 0;
      for (int b = 0; b < nb - 1; b++) {
        sl += _hs[b];
        nl += _hc[b];
        final nr = n - nl;
        if (nl < minLeaf || nr < minLeaf) continue;
        final sr = sum - sl;
        final gain = sl * sl / nl + sr * sr / nr;
        if (gain > bestGain) { bestGain = gain; bestF = f; bestB = b; }
      }
    }
    if (bestF < 0) return _Node.leaf(mean);

    final col = _bins[bestF];
    int i = from, j = to - 1;
    while (i <= j) {
      if (col[idx[i]] <= bestB) {
        i++;
      } else {
        final tmp = idx[i]; idx[i] = idx[j]; idx[j] = tmp;
        j--;
      }
    }
    return _Node(
      feature: bestF,
      threshold: _edges[bestF][bestB],
      left: _build(idx, from, i, depth + 1, rnd, mtry, feats),
      right: _build(idx, i, to, depth + 1, rnd, mtry, feats),
      value: mean,
    );
  }
}

class _Node {
  final int     feature;
  final double  threshold;
  final _Node?  left;
  final _Node?  right;
  final double  value;

  _Node({
    required this.feature,
    required this.threshold,
    required this.left,
    required this.right,
    required this.value,
  });

  _Node.leaf(this.value)
      : feature = -1, threshold = 0, left = null, right = null;
}
