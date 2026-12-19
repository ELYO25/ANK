import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ank/services/panier_service.dart';

void main() {
  test('conserve le nom de la personne qui a passé la commande', () async {
    SharedPreferences.setMockInitialValues({});
    await PanierService.sauvegarder(
      numFacture: 1,
      lignes: [],
      clientId: null,
      clientNom: '',
      remise: 0,
      modePaiement: 'especes',
      commandePar: 'Aina',
    );
    expect((await PanierService.charger())?['commandePar'], 'Aina');
  });
}
