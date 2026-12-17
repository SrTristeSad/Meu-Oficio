import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/app/app_controller.dart';
import 'package:meu_oficio/app/design.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:meu_oficio/screens/clients_page.dart';
import 'package:meu_oficio/screens/common.dart';
import 'package:meu_oficio/screens/finance_page.dart';
import 'package:meu_oficio/screens/home_page.dart';
import 'package:meu_oficio/screens/more_page.dart';
import 'package:meu_oficio/screens/services_page.dart';
import 'package:meu_oficio/screens/service_form_page.dart';
import 'package:meu_oficio/screens/material_editor_page.dart';
import 'package:meu_oficio/screens/shell.dart';
import 'package:meu_oficio/data/models.dart';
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
    folder = await Directory.systemTemp.createTemp('oficio_accessibility_');
    db = await const AppDatabase().open(
      pathOverride: '${folder.path}/app.sqlite',
    );
    controller = AppController(ManagementRepository(db));
    final repo = controller.repository;
    final client = await repo.addClient(
      name: 'Cliente com nome muito comprido',
      businessName: 'Empresa com nome extenso',
      phone: '75999999999',
    );
    await repo.addJob(
      title: 'Instalação e manutenção de equipamentos',
      clientId: client,
      priceCents: 99999999,
      scheduledAt: DateTime.now().millisecondsSinceEpoch,
      materialItems: const [
        JobMaterial(
          name: 'Material de exemplo',
          quantityMilli: 1000,
          unitPriceCents: 1234567,
          payer: 'provider',
        ),
      ],
    );
    await repo.addEntry(
      type: 'income',
      amountCents: 89999999,
      note: 'Receita de teste com uma descrição longa',
    );
    await repo.addEntry(
      type: 'expense',
      amountCents: 12345678,
      note: 'Despesa de teste',
    );
    await repo.setSetting('owner_onboarded', 'yes');
    await controller.refresh();
  });

  tearDown(() async {
    controller.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  Future<void> mount(
    WidgetTester tester,
    Widget page, {
    Brightness brightness = Brightness.dark,
    double scale = 2,
    bool wrap = true,
  }) async {
    await tester.binding.setSurfaceSize(const Size(320, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: OfDesign.theme(brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: wrap ? Scaffold(body: page) : page,
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);
  }

  Future<void> scrollPage(WidgetTester tester, {int count = 5}) async {
    for (var i = 0; i < count; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -450));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  }

  testWidgets('início e dados reais cabem em 320dp e texto dobrado', (
    tester,
  ) async {
    await mount(
      tester,
      HomePage(
        controller: controller,
        navigateTo: (_) {},
        openOrders: (_, {jobId}) {},
      ),
    );
    await scrollPage(tester);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('financeiro com valores longos e gráfico acessível', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    // Dispose explicitly before the widget test checks for leaked handles.
    try {
      await mount(tester, FinancePage(controller: controller));
      await tester.scrollUntilVisible(
        find.text('Evolução financeira'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp('receitas .*despesas ')),
        findsWidgets,
      );
      await scrollPage(tester);
      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('clientes têm busca rotulada e botão para limpar', (
    tester,
  ) async {
    await mount(tester, ClientsPage(controller: controller));
    final field = find.byType(TextField);
    await tester.enterText(field, 'inexistente');
    await tester.pumpAndSettle();
    expect(find.text('Ninguém encontrado'), findsOneWidget);
    await tester.tap(find.byTooltip('Limpar busca'));
    await tester.pumpAndSettle();
    expect(find.text('Cliente com nome muito comprido'), findsOneWidget);
    await scrollPage(tester);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pedidos expandidos e menu Mais suportam texto ampliado', (
    tester,
  ) async {
    await mount(
      tester,
      ServicesPage(
        controller: controller,
        initialJobId: controller.jobs.first.id,
      ),
    );
    await scrollPage(tester);
    await mount(tester, MorePage(controller: controller));
    await tester.scrollUntilVisible(
      find.text('Plugins gratuitos'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Plugins gratuitos'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('formulário de pedido e material legíveis com texto ampliado', (
    tester,
  ) async {
    await mount(
      tester,
      ServiceFormPage(controller: controller, existing: controller.jobs.first),
      wrap: false,
    );
    await tester.scrollUntilVisible(
      find.text('Peças e materiais'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Peças e materiais').hitTestable());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byTooltip('Remover material'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byTooltip('Remover material'), findsOneWidget);
    await scrollPage(tester);
    await mount(tester, const MaterialEditorPage(), wrap: false);
    await scrollPage(tester);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('barra de navegação permanece utilizável com texto ampliado', (
    tester,
  ) async {
    await mount(
      tester,
      AppShell(controller: controller, onToggleTheme: () {}),
      wrap: false,
    );
    for (final icon in [
      Icons.people_outline,
      Icons.work_outline,
      Icons.account_balance_wallet_outlined,
      Icons.grid_view_outlined,
    ]) {
      await tester.tap(find.byIcon(icon).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('mensagens de plataforma não mostram dados técnicos privados', () {
    expect(
      friendlyError(
        PlatformException(
          code: 'PUBLIC_PDF_ERROR',
          message: '/storage/private/contato.pdf',
        ),
      ),
      isNot(contains('/storage')),
    );
    expect(
      friendlyError(PlatformException(code: 'PERMISSION_DENIED')),
      contains('Permita'),
    );
    expect(
      friendlyError(const FormatException('Backup inválido.')),
      'Backup inválido.',
    );
    expect(
      friendlyError(const FormatException('Unexpected character', 'private')),
      isNot(contains('private')),
    );
  });
}
