import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ank/main.dart';

void main() {
  testWidgets('ANK app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AnkApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}