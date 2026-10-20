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

  testWidgets('catálogo explica permissões e permite cancelar ativação',
      (tester) async {
    final dir = await Directory.systemTemp.createTemp('oficio_hub_');
    final db = await const AppDatabase().open(
        pathOverride: '${dir.path}/plugins.sqlite');
    final controller = AppController(ManagementRepository(db));
    await controller.refresh();
    await controller.plugins.initialize();
    try {
      await tester.pumpWidget(MaterialApp(
          home: PluginsPage(controller: controller)));
      await tester.pump();
      expect(find.text('Agenda de serviços'), findsOneWidget);
      expect(find.text('Resumo de clientes'), findsOneWidget);
      expect(controller.plugins.isActive('oficio.agenda'), isFalse);

      await tester.tap(find.text('Ativar grátis').first);
      await tester.pump();
      expect(find.text('Consultar pedidos e agendamentos'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pump();
      expect(controller.plugins.isActive('oficio.agenda'), isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      controller.dispose();
      await db.close();
      await dir.delete(recursive: true);
    }
  });
}
