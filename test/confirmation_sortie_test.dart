import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ank/widgets/confirmation_sortie.dart';

void main() {
  final appelsSysteme = <MethodCall>[];

  setUp(() {
    appelsSysteme.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (appel) async {
      appelsSysteme.add(appel);
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('le retour demande confirmation avant de quitter', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: ConfirmationSortie(child: Scaffold(body: Text('Accueil'))),
    ));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Quitter l’application ?'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Accueil'), findsOneWidget);
    expect(appelsSysteme.where((appel) => appel.method == 'SystemNavigator.pop'),
        isEmpty);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitter'));
    await tester.pumpAndSettle();
    expect(appelsSysteme.where((appel) => appel.method == 'SystemNavigator.pop'),
        hasLength(1));
  });

  testWidgets('le retour ferme une page secondaire sans quitter', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigator,
      home: const ConfirmationSortie(child: Scaffold(body: Text('Accueil'))),
    ));
    navigator.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => const ConfirmationSortie(
        child: Scaffold(body: Text('Page secondaire')),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Quitter l’application ?'), findsNothing);
  });

  testWidgets('une page remplacée à la racine est également protégée', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigator,
      home: const ConfirmationSortie(child: Scaffold(body: Text('Accueil'))),
    ));
    navigator.currentState!.pushReplacement(MaterialPageRoute<void>(
      builder: (_) => const ConfirmationSortie(
        child: Scaffold(body: Text('Vente')),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Quitter l’application ?'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Vente'), findsOneWidget);
  });

  testWidgets('le retour ferme le menu avant de proposer de quitter', (tester) async {
    final scaffold = GlobalKey<ScaffoldState>();
    await tester.pumpWidget(MaterialApp(
      home: ConfirmationSortie(
        child: Scaffold(
          key: scaffold,
          drawer: const Drawer(child: Text('Menu')),
          body: const Text('Accueil'),
        ),
      ),
    ));
    scaffold.currentState!.openDrawer();
    await tester.pumpAndSettle();
    expect(find.text('Menu'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(scaffold.currentState!.isDrawerOpen, isFalse);
    expect(find.text('Quitter l’application ?'), findsNothing);
  });
}
