import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/app/app_controller.dart';
import 'package:meu_oficio/app/design.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:meu_oficio/screens/shell.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

void main() {
  final output = Platform.environment['OFICIO_CAPTURE_DIR'];
  setUpAll(() async {
    ffi.sqfliteFfiInit();
    databaseFactory = ffi.databaseFactoryFfiNoIsolate;
    if (output != null) {
      final sdk = Platform.environment['FLUTTER_ROOT'];
      if (sdk == null) throw StateError('Defina FLUTTER_ROOT para capturar.');
      final fonts = FontLoader('Roboto');
      for (final weight in ['Regular', 'Medium', 'Bold', 'Black']) {
        fonts.addFont(
          Future.value(
            ByteData.sublistView(
              File('$sdk/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf')
                  .readAsBytesSync(),
            ),
          ),
        );
      }
      await fonts.load();
      final icons = FontLoader('MaterialIcons');
      icons.addFont(
        Future.value(
          ByteData.sublistView(
            File(
              '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
            ).readAsBytesSync(),
          ),
        ),
      );
      await icons.load();
      Directory(output).createSync(recursive: true);
    }
  });
  late Directory folder;
  late Database db;
  late AppController controller;
  setUp(() async {
    folder = await Directory.systemTemp.createTemp('oficio_store_');
    db = await const AppDatabase().open(
      pathOverride: '${folder.path}/app.sqlite',
    );
    final repo = ManagementRepository(db);
    controller = AppController(repo);
    await repo.setSetting('owner_onboarded', 'yes');
    await repo.setSetting('owner_name', 'Marina');
    await repo.setSetting('owner_profession', 'Prestadora de serviços');
    final ana = await repo.addClient(name: 'Ana Martins');
    final bruno = await repo.addClient(name: 'Bruno Alves');
    final clara = await repo.addClient(name: 'Clara Ribeiro');
    final now = DateTime.now().millisecondsSinceEpoch;
    final completed = await repo.addJob(
      title: 'Montagem de prateleira',
      clientId: clara,
      priceCents: 25000,
      category: 'Montagem',
      scheduledAt: now,
    );
    await repo.registerJobPayment(jobId: completed, amountCents: 25000);
    await repo.updateJobStatus(completed, 'completed');
    final partial = await repo.addJob(
      title: 'Instalação de luminária',
      clientId: ana,
      priceCents: 48000,
      category: 'Instalação',
      scheduledAt: now,
    );
    await repo.registerJobPayment(jobId: partial, amountCents: 20000);
    await repo.addJob(
      title: 'Reparo de torneira',
      clientId: bruno,
      priceCents: 18000,
      category: 'Manutenção',
      scheduledAt: now,
    );
    await repo.addEntry(type: 'expense', amountCents: 8500, note: 'Materiais');
    await controller.refresh();
  });
  tearDown(() async {
    controller.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  testWidgets('prévia da ficha percorre as telas reais com dados fictícios', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 732));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final boundary = GlobalKey();
    final theme = OfDesign.theme(Brightness.light);
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: output == null
              ? theme
              : theme.copyWith(
                  textTheme: theme.textTheme.apply(fontFamily: 'Roboto'),
                  appBarTheme: theme.appBarTheme.copyWith(
                    titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
                      fontFamily: 'Roboto',
                    ),
                  ),
                  primaryTextTheme: theme.primaryTextTheme.apply(
                    fontFamily: 'Roboto',
                  ),
                ),
          home: AppShell(controller: controller, onToggleTheme: () {}),
        ),
      ),
    );
    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (output == null) return;
      await tester.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: 3);
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$output/$name.png')
              .writeAsBytesSync(data!.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    await capture('01-inicio');
    await tester.tap(find.byIcon(Icons.people_outline));
    await capture('02-clientes');
    expect(find.text('Ana Martins'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.work_outline));
    await capture('03-pedidos');
    expect(find.text('Reparo de torneira'), findsWidgets);
    await tester.tap(find.byIcon(Icons.account_balance_wallet_outlined));
    await capture('04-financas');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
