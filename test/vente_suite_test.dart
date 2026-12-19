import 'package:flutter_test/flutter_test.dart';
import 'package:ank/models/vente.dart';

void main() {
  test('une facture sans suite conserve son montant', () {
    final vente = Vente.fromMap({'id': 2146, 'total': 100000});
    expect(vente.suiteDeId, isNull);
    expect(vente.totalCumule, 100000);
    expect(vente.commandePar, isNull);
  });

  test('le nom de la personne ayant passé la commande est conservé', () {
    final vente = Vente.fromMap({
      'id': 2146,
      'total': 100000,
      'commande_par': 'Aina',
    });
    expect(vente.commandePar, 'Aina');
  });

  test('une suite conserve le montant précédent et le nouveau séparément', () {
    final vente = Vente.fromMap({
      'id': 2147,
      'suite_de_id': 2146,
      'montant_precedent': 100000,
      'total': 25000,
      'mode_paiement': 'credit',
      'statut': 'credit',
    });
    expect(vente.suiteDeId, 2146);
    expect(vente.total, 25000);
    expect(vente.totalCumule, 125000);
    expect(vente.resteAPayer, 25000);
  });

  test('une nouvelle suite cumule les montants des suites précédentes', () {
    final vente = Vente.fromMap({
      'id': 2148,
      'suite_de_id': 2147,
      'montant_precedent': 125000,
      'total': 10000,
    });
    expect(vente.totalCumule, 135000);
  });

  test('le contrôle est relu pour chaque ligne, y compris les anciennes', () {
    final ancienne = LigneVente.fromMap({'vente_id': 1, 'article_id': 1});
    final controlee = LigneVente.fromMap({
      'vente_id': 1,
      'article_id': 2,
      'controle': 1,
    });
    expect(ancienne.controle, isFalse);
    expect(controlee.controle, isTrue);
  });
}
