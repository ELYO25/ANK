import 'package:flutter_test/flutter_test.dart';
import 'package:ank/services/prevision_core.dart';

void main() {
  const debut = 20000;

  test('ventes constantes : le mois vaut 30 fois la vente du jour', () {
    final court = calculerPrevisions({1: List.filled(60, 2.0)}, {1: debut});
    expect(court[1]!['m'] as double, closeTo(60, 1e-6));
    expect(court[1]!['rf'], false);

    // Assez d'exemples (5 articles sur 500 jours) pour entraîner la forêt
    final long = calculerPrevisions(
      {for (int i = 1; i <= 5; i++) i: List.filled(500, 2.0)},
      {for (int i = 1; i <= 5; i++) i: debut},
    );
    expect(long[1]!['m'] as double, closeTo(60, 0.5));
    expect(long[1]!['rf'], true);
  });

  test('historique vide, très court ou sans vente', () {
    expect(calculerPrevisions({}, {}), isEmpty);
    final r = calculerPrevisions(
      {1: [3.0], 2: List.filled(400, 0.0)},
      {1: debut, 2: debut},
    );
    expect(r[1]!['m'], 90.0);
    expect(r[1]!['f'], isNull);
    expect(r[2]!['m'], 0.0);
  });

  test('la journée en cours incomplète ne fait pas chuter la prévision', () {
    final serie = [...List.filled(200, 4.0), 0.0];
    final r = calculerPrevisions({1: serie}, {1: debut},
        dernierJourPartiel: true);
    expect(r[1]!['m'] as double, closeTo(120, 1.0));
    expect(serie.last, 0.0);
  });
}
