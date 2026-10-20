import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/app/design.dart';

void main() {
  testWidgets('tema claro mantém estrutura e nome do aplicativo',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: OfDesign.theme(Brightness.light),
      home: const Scaffold(body: Center(child: Text('Meu Ofício'))),
    ));
    expect(find.text('Meu Ofício'), findsOneWidget);
  });

  testWidgets('tema escuro mantém legibilidade básica',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: OfDesign.theme(Brightness.dark),
      home: const Scaffold(body: Center(child: Text('Financeiro'))),
    ));
    expect(find.text('Financeiro'), findsOneWidget);
    final theme = Theme.of(tester.element(find.text('Financeiro')));
    expect(theme.brightness, Brightness.dark);
  });
}
