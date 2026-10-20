import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/screens/common.dart';

void main() {
  testWidgets('botão de ajuda abre e fecha explicação ao toque',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: ContextHelpButton(
            key: ValueKey('help_test'),
            title: 'Ajuda do Pix',
            message: 'Um pedido selecionado preenche o saldo a receber.',
          ),
        ),
      ),
    ));

    expect(find.text('Um pedido selecionado preenche o saldo a receber.'),
        findsNothing);

    await tester.tap(find.byKey(const ValueKey('help_test')));
    await tester.pump();

    expect(find.text('Ajuda do Pix'), findsOneWidget);
    expect(find.text('Um pedido selecionado preenche o saldo a receber.'),
        findsOneWidget);

    await tester.tap(find.text('Fechar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Um pedido selecionado preenche o saldo a receber.'),
        findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ajuda continua acessível em 320 pixels', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            ContextHelpButton(
              key: ValueKey('compact_help'),
              title: 'Detalhes dos gastos',
              message: 'Materiais, outras despesas e saldo do período.',
            ),
          ],
        ),
      ),
    ));

    await tester.tap(find.byKey(const ValueKey('compact_help')));
    await tester.pump();
    expect(find.text('Materiais, outras despesas e saldo do período.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
