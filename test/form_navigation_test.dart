import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/app/app_controller.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:meu_oficio/screens/shell.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    ffi.sqfliteFfiInit();
    databaseFactory = ffi.databaseFactoryFfi;
  });

  late Directory folder;
  late AppController controller;
  late Database db;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('meu_oficio_forms_');
    db = await const AppDatabase().open(
      pathOverride: '${folder.path}/forms.sqlite',
    );
    controller = AppController(ManagementRepository(db));
    await controller.refresh();
  });

  tearDown(() async {
    controller.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  testWidgets('criar cliente, fechar página e abrir outra aba sem assert',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AppShell(
        controller: controller,
        onToggleTheme: () {},
      ),
    ));
    await tester.tap(find.text('Clientes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Novo').last);
    await tester.pumpAndSettle();

    expect(find.text('Novo cliente'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Maria');
    await tester.scrollUntilVisible(
      find.text('Cadastrar cliente'), 300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Cadastrar cliente'));
    await tester.pumpAndSettle();

    expect(controller.clients, hasLength(1));
    expect(controller.clients.first.name, 'Maria');
    await tester.tap(find.text('Serviços').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('criar serviço com nome, emoji e voltar à listagem',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AppShell(
        controller: controller,
        onToggleTheme: () {},
      ),
    ));
    await tester.tap(find.text('Serviços').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Novo').last);
    await tester.pumpAndSettle();

    expect(find.text('Novo serviço'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Trocar lâmpada');
    await tester.enterText(
      find.byType(TextFormField).at(2), '80,00');
    await tester.scrollUntilVisible(
      find.text('Cadastrar serviço'), 350,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Cadastrar serviço'));
    await tester.pumpAndSettle();

    expect(controller.jobs, hasLength(1));
    expect(controller.jobs.first.title, 'Trocar lâmpada');
    expect(controller.jobs.first.iconEmoji, '🔧');
    expect(controller.jobs.first.priceCents, 8000);
    expect(tester.takeException(), isNull);
  });
}
