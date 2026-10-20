import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/app/app_controller.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:meu_oficio/screens/plugins_page.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    ffi.sqfliteFfiInit();
    sqflite.databaseFactory = ffi.databaseFactoryFfiNoIsolate;
  });

  late Directory dir;
  late sqflite.Database db;
  late AppController controller;

  // I/O do SQLite fora do relógio simulado de testWidgets.
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('oficio_hub_');
    db = await const AppDatabase().open(
        pathOverride: '${dir.path}/plugins.sqlite');
    controller = AppController(ManagementRepository(db));
    await controller.refresh();
    await controller.plugins.initialize();
  });

  tearDown(() async {
    controller.dispose();
    await db.close();
    await dir.delete(recursive: true);
  });

  testWidgets('catálogo explica permissões e permite cancelar ativação',
      (tester) async {
    // The manager is fully initialized during setUp, before fake-async
    // widget frames. The catalogue must render without a loading spinner.
    expect(controller.plugins.ready, isTrue);
    expect(
      controller.plugins.available.map((manifest) => manifest.displayName),
      contains('Agenda de serviços'),
    );
    await tester.pumpWidget(MaterialApp(
        home: PluginsPage(controller: controller)));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Agenda de serviços'), findsOneWidget);
    expect(find.text('Resumo de clientes'), findsOneWidget);
    expect(controller.plugins.isActive('oficio.agenda'), isFalse);

    // A interface atual mostra "Ativar", e não "Ativar grátis".
    await tester.tap(find.text('Ativar').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Consultar títulos, clientes e datas dos pedidos'),
        findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(controller.plugins.isActive('oficio.agenda'), isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
