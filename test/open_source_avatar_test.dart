import 'package:dicebear_core/dicebear_core.dart';
import 'package:dicebear_styles/open_peeps.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/screens/avatar_widgets.dart';
import 'package:meu_oficio/screens/open_source_avatar.dart';

void main() {
  test('Open Peeps gera SVGs distintos totalmente offline', () {
    final style = Style.parse(openPeeps);
    final first = Avatar(style, {'seed': 'avatar-001', 'size': 128}).svg;
    final second = Avatar(style, {'seed': 'avatar-002', 'size': 128}).svg;
    expect(first, contains('<svg'));
    expect(second, contains('<svg'));
    expect(first, isNot(second));
  });

  testWidgets('identificadores antigos e novos mostram silhueta sem foto',
      (tester) async {
    // O formato do dado foi preservado para backups antigos, mas a versão
    // 0.4 usa uma silhueta neutra quando não há foto pessoal.
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Row(children: [
        CustomerAvatar(name: 'Novo', emoji: 'dice:peeps:4',
            photoBase64: '', radius: 25),
        CustomerAvatar(name: 'Antigo', emoji: 'portrait:4',
            photoBase64: '', radius: 25),
      ])),
    ));
    await tester.pump();
    expect(find.byIcon(Icons.person), findsNWidgets(2));
    expect(find.byType(OpenPeepsAvatar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('foto inválida não impede a abertura do cadastro',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: CustomerAvatar(
        name: 'Cliente', emoji: 'portrait:4',
        photoBase64: 'base64-invalido!', radius: 25,
      )),
    ));
    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
