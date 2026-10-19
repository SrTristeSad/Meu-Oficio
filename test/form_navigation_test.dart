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
    // Widget tests run in FakeAsync. sqflite's worker isolate cannot make
    // progress while pumpAndSettle advances the simulated clock, leaving
    // the form's CircularProgressIndicator spinning indefinitely.
    // The sqflite_common_ffi widget-testing guide recommends NoIsolate.
    databaseFactory = ffi.databaseFactoryFfiNoIsolate;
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
    await controller.repository.setSetting('owner_onboarded', 'yes');
    await controller.refresh();
  });

  tearDown(() async {
    controller.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  // Do not wait for every frame to settle: cursor blinking and progress
  // indicators can schedule frames indefinitely in widget tests.
  Future<void> advance(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  /// Let the local SQLite operation finish on the real async event loop,
  /// then assert that the controller (and therefore the UI) actually updated.
  Future<void> waitForWrite(
    WidgetTester tester,
    bool Function() complete,
    String operation,
  ) async {
    await tester.runAsync(() async {
      for (var i = 0; i < 100 && !complete(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await advance(tester);
    expect(complete(), isTrue,
        reason: 'O $operation não terminou em até 2 segundos.');
  }

  Future<void> showInput(
      WidgetTester tester, Finder target) async {
    // Cadastro usa ListView: os campos fora da área visível podem ainda
    // não existir na árvore de elementos do Flutter.
    await tester.scrollUntilVisible(
      target,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await advance(tester);
    expect(target, findsOneWidget);
  }

  Future<void> closeKeyboard(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await advance(tester);
  }

  testWidgets('cria cliente, fecha formulário e alterna aba',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AppShell(controller: controller, onToggleTheme: () {}),
    ));

    await tester.tap(find.text('Clientes').last);
    await advance(tester);
    await tester.tap(find.byKey(const ValueKey('client_create')));
    await advance(tester);

    expect(find.text('Novo cliente'), findsOneWidget);
    final name = find.byKey(const ValueKey('client_name_input'));
    await showInput(tester, name);
    await tester.enterText(name, 'Maria');
    await closeKeyboard(tester);

    expect(tester.widget<TextFormField>(name).controller!.text, 'Maria');
    await tester.tap(find.byKey(const ValueKey('client_submit')));
    await waitForWrite(tester, () => controller.clients.length == 1,
        'cadastro do cliente');

    expect(controller.clients, hasLength(1));
    expect(controller.clients.single.name, 'Maria');
    expect(find.text('Novo cliente'), findsNothing,
        reason: 'O formulário deve fechar depois de salvar.');
    expect(find.text('Maria'), findsOneWidget);

    await tester.tap(find.text('Serviços').last);
    await advance(tester);
    expect(tester.takeException(), isNull);

    // Unmount before disposing controller and SQLite in tearDown.
    await tester.pumpWidget(const SizedBox.shrink());
    await advance(tester);
  });

  testWidgets('cria serviço com nome e valor e retorna à listagem',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AppShell(controller: controller, onToggleTheme: () {}),
    ));

    await tester.tap(find.text('Serviços').last);
    await advance(tester);
    await tester.tap(find.text('Pedidos').last);
    await advance(tester);
    await tester.tap(find.byKey(const ValueKey('service_create')));
    await advance(tester);

    expect(find.text('Novo pedido'), findsOneWidget);

    final serviceName = find.byKey(const ValueKey('service_name_input'));
    await showInput(tester, serviceName);
    await tester.enterText(serviceName, 'Trocar lâmpada');
    await closeKeyboard(tester);
    expect(tester.widget<TextFormField>(serviceName).controller!.text,
        'Trocar lâmpada');

    final price = find.byKey(const ValueKey('service_price_input'));
    await showInput(tester, price);
    await tester.enterText(price, '80,00');
    await closeKeyboard(tester);

    expect(tester.widget<TextFormField>(price).controller!.text, '80,00');

    await tester.tap(find.byKey(const ValueKey('service_submit')));
    await waitForWrite(tester, () => controller.jobs.length == 1,
        'cadastro do pedido');

    expect(controller.jobs, hasLength(1));
    expect(controller.jobs.single.title, 'Trocar lâmpada');
    expect(controller.jobs.single.iconEmoji, '🔧');
    expect(controller.jobs.single.priceCents, 8000);
    expect(find.text('Novo pedido'), findsNothing,
        reason: 'O formulário deve fechar depois de salvar.');
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await advance(tester);
  });
}
