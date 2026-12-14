import 'package:flutter_test/flutter_test.dart';
import 'package:ank/services/recherche_service.dart';

void main() {
  test('matches partial client names without case sensitivity', () {
    expect(RechercheService.correspond(['Rakoto Rabe'], 'RAKOTO'), isTrue);
  });

  test('matches article references', () {
    expect(RechercheService.correspond(['Lait'], 'ref-42'), isFalse);
    expect(RechercheService.correspond(['Lait', 'REF-42'], 'ref-42'), isTrue);
  });

  test('an empty search keeps all records visible', () {
    expect(RechercheService.correspond(['Client'], '  '), isTrue);
    expect(RechercheService.correspond([null], 'CLIENT'), isFalse);
  });
}
