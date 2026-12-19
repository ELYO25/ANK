import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ank/services/panier_service.dart';

void main() {
  test('conserve le nom de la personne qui a passé la commande', () async {
    SharedPreferences.setMockInitialValues({});
    await PanierService.sauvegarder(
      numFacture: 1,
      lignes: [
        {'article_id': 1, 'controle': true},
        {'article_id': 2, 'controle': false},
      ],
      clientId: null,
      clientNom: '',
      remise: 0,
      modePaiement: 'especes',
      commandePar: 'Aina',
    );
    expect((await PanierService.charger())?['commandePar'], 'Aina');
    final lignes = (await PanierService.charger())!['lignes'] as List;
    expect(lignes[0]['controle'], isTrue);
    expect(lignes[1]['controle'], isFalse);
  });
}
