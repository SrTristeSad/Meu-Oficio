import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/app/app_controller.dart';
import 'package:meu_oficio/app/design.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:meu_oficio/screens/shell.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    ffi.sqfliteFfiInit();
    databaseFactory = ffi.databaseFactoryFfiNoIsolate;
  });

  late Directory folder;
  late Database db;
  late AppController controller;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('oficio_responsive_');
    db = await const AppDatabase().open(
        pathOverride: '${folder.path}/responsive.sqlite');
    controller = AppController(ManagementRepository(db));
    await controller.repository.setSetting('owner_onboarded', 'yes');
    await controller.refresh();
  });

  tearDown(() async {
    controller.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  for (final width in <double>[320, 390, 480]) {
    testWidgets('abas sem erro de layout com largura $width', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        theme: OfDesign.theme(Brightness.light),
        home: AppShell(controller: controller, onToggleTheme: () {}),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.account_balance_wallet_outlined));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Evolução financeira'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.work_outline));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
}
