import 'dart:math';
import '../models/company.dart';


Map<String, dynamic> runKMeansCompute(Map<String, dynamic> params) {
  final rawX = params['X'] as List;
  final X = rawX.map<List<double>>((row) => (row as List).cast<double>()).toList();
  final k = params['k'] as int;

  // Запуск алгоритму
  final result = _algorithm(X, k);

  return {
    'labels': result.labels,
    'centers': result.centers,
    'inertia': result.inertia,
  };
}

class _KMeansResult {
  final List<int> labels;
  final List<List<double>> centers;
  final double inertia;
  _KMeansResult(this.labels, this.centers, this.inertia);
}

_KMeansResult _algorithm(List<List<double>> X, int k) {
  if (X.isEmpty) return _KMeansResult([], [], 0.0);
  final n = X.length;
  final dim = X[0].length;
  final rnd = Random();


  List<List<double>> centers = [];
  for(int i=0; i<k; i++) centers.add(List.from(X[rnd.nextInt(n)]));

  List<int> labels = List.filled(n, -1);
  double inertia = 0.0;

  for (int iter = 0; iter < 100; iter++) {
    bool changed = false;
    // 1. Assign
    for (int i = 0; i < n; i++) {
      double minDist = double.infinity;
      int best = 0;
      for (int c = 0; c < k; c++) {
        double dist = 0.0;
        for (int j = 0; j < dim; j++) dist += pow(X[i][j] - centers[c][j], 2);
        if (dist < minDist) { minDist = dist; best = c; }
      }
      if (labels[i] != best) { labels[i] = best; changed = true; }
    }
    // 2. Update
    if (!changed) break;
    final counts = List.filled(k, 0);
    final sums = List.generate(k, (_) => List.filled(dim, 0.0));

    for (int i=0; i<n; i++) {
      int c = labels[i];
      counts[c]++;
      for(int j=0; j<dim; j++) sums[c][j] = sums[c][j] + X[i][j];
    }

    for (int c=0; c<k; c++) {
      if (counts[c] > 0) {
        for(int j=0; j<dim; j++) centers[c][j] = sums[c][j] / counts[c];
      } else {
        centers[c] = List.from(X[rnd.nextInt(n)]);
      }
    }
  }

  // Calc inertia
  inertia = 0.0;
  for(int i=0; i<n; i++) {
    for(int j=0; j<dim; j++) inertia += pow(X[i][j] - centers[labels[i]][j], 2);
  }

  return _KMeansResult(labels, centers, inertia);
}


List<List<double>> normalizeData(List<Company> companies) {
  if (companies.isEmpty) return [];
  final X = companies.map((c) => c.features()).toList();
  final dim = X[0].length;
  final mins = List.filled(dim, double.infinity);
  final maxs = List.filled(dim, -double.infinity);

  for (var row in X) {
    for (int i = 0; i < dim; i++) {
      if (row[i] < mins[i]) mins[i] = row[i];
      if (row[i] > maxs[i]) maxs[i] = row[i];
    }
  }

  return X.map((row) {
    return List.generate(dim, (i) {
      double div = maxs[i] - mins[i];
      if (div.abs() < 1e-9) div = 1.0;
      return (row[i] - mins[i]) / div;
    });
  }).toList();
}