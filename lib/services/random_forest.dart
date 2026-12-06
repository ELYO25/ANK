import 'dart:math';

/// Random Forest de régression en Dart pur (aucune dépendance).
class RandomForestRegressor {
  final int nTrees;
  final int maxDepth;
  final int minLeaf;
  final int seed;
  final List<_Node> _trees = [];

  RandomForestRegressor({
    this.nTrees   = 40,
    this.maxDepth = 6,
    this.minLeaf  = 4,
    this.seed     = 42,
  });

  void fit(List<List<double>> x, List<double> y) {
    _trees.clear();
    final rnd = Random(seed);
    final n   = x.length;
    final nFeat = x.first.length;
    final mtry  = max(1, (nFeat * 0.6).round());
    for (int t = 0; t < nTrees; t++) {
      final idx = List<int>.generate(n, (_) => rnd.nextInt(n));
      _trees.add(_build(x, y, idx, 0, rnd, mtry, nFeat));
    }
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

  _Node _build(List<List<double>> x, List<double> y, List<int> idx, int depth,
      Random rnd, int mtry, int nFeat) {
    final mean = _mean(y, idx);
    if (depth >= maxDepth || idx.length < 2 * minLeaf) return _Node.leaf(mean);

    final parentSse = _sse(y, idx, mean);
    if (parentSse <= 1e-12) return _Node.leaf(mean);

    final feats = List<int>.generate(nFeat, (i) => i)..shuffle(rnd);
    int?    bestF;
    double  bestT = 0, bestSse = parentSse;

    for (final f in feats.take(mtry)) {
      final vals = idx.map((i) => x[i][f]).toSet().toList()..sort();
      if (vals.length < 2) continue;
      // Seuils candidats : milieux entre valeurs distinctes (max ~16)
      final step = max(1, (vals.length - 1) ~/ 16);
      for (int k = 0; k < vals.length - 1; k += step) {
        final thr = (vals[k] + vals[k + 1]) / 2;
        double sl = 0, sl2 = 0, sr = 0, sr2 = 0;
        int nl = 0, nr = 0;
        for (final i in idx) {
          final v = y[i];
          if (x[i][f] <= thr) { sl += v; sl2 += v * v; nl++; }
          else                { sr += v; sr2 += v * v; nr++; }
        }
        if (nl < minLeaf || nr < minLeaf) continue;
        final sse = (sl2 - sl * sl / nl) + (sr2 - sr * sr / nr);
        if (sse < bestSse) { bestSse = sse; bestF = f; bestT = thr; }
      }
    }
    if (bestF == null) return _Node.leaf(mean);

    final l = <int>[], r = <int>[];
    for (final i in idx) {
      (x[i][bestF] <= bestT ? l : r).add(i);
    }
    return _Node(
      feature: bestF, threshold: bestT,
      left:  _build(x, y, l, depth + 1, rnd, mtry, nFeat),
      right: _build(x, y, r, depth + 1, rnd, mtry, nFeat),
      value: mean,
    );
  }

  double _mean(List<double> y, List<int> idx) {
    double s = 0;
    for (final i in idx) { s += y[i]; }
    return s / idx.length;
  }

  double _sse(List<double> y, List<int> idx, double mean) {
    double s = 0;
    for (final i in idx) { s += (y[i] - mean) * (y[i] - mean); }
    return s;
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
