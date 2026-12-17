import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/app/app_controller.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:meu_oficio/screens/shell.dart';
import 'package:meu_oficio/screens/pix_page.dart';
import 'package:meu_oficio/screens/finance_entry_page.dart';
import 'package:meu_oficio/screens/client_form_page.dart';
import 'package:meu_oficio/screens/service_form_page.dart';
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

  /// Wait until refresh() has completed, rather than the intermediate
  /// assignment to controller.clients/jobs. The forms close only after the
  /// whole refresh returns, so observing the list size alone races Navigator.pop.
  Future<void> submitAndWaitForClose(
    WidgetTester tester, {
    required Finder button,
    required Finder form,
    required bool Function() saved,
    required String operation,
  }) async {
    await tester.tap(button);
    // SQLite uses real I/O, while the serialized refresh queue schedules
    // microtasks in the widget test clock. Advance both until the route closes.
    final deadline = Stopwatch()..start();
    while (deadline.elapsed < const Duration(seconds: 8)) {
      await tester.runAsync(() => Future<void>.delayed(
          const Duration(milliseconds: 20)));
      await advance(tester);
      if (saved() && form.evaluate().isEmpty) break;
    }
    expect(saved(), isTrue,
        reason: 'O $operation não foi persistido no SQLite.');
    expect(form, findsNothing,
        reason: 'O formulário deve fechar depois de concluir $operation.');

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

    expect(find.byType(ClientFormPage), findsOneWidget);
    final name = find.byKey(const ValueKey('client_name_input'));
    await showInput(tester, name);
    await tester.enterText(name, 'Maria');
    await closeKeyboard(tester);

    expect(tester.widget<TextFormField>(name).controller!.text, 'Maria');
    await submitAndWaitForClose(
      tester,
      button: find.byKey(const ValueKey('client_submit')),
      form: find.byType(ClientFormPage),
      saved: () => controller.clients.length == 1,
      operation: 'cadastro do cliente',
    );

    expect(controller.clients, hasLength(1));
    expect(controller.clients.single.name, 'Maria');
    expect(find.byType(ClientFormPage), findsNothing,
        reason: 'O formulário do cliente deve fechar depois de salvar.');
    expect(find.text('Maria'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.work_outline));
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

    await tester.tap(find.byIcon(Icons.work_outline));
    await advance(tester);
    await tester.tap(find.byKey(const ValueKey('service_create')));
    await advance(tester);

    expect(find.byType(ServiceFormPage), findsOneWidget);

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

    await submitAndWaitForClose(
      tester,
      button: find.byKey(const ValueKey('service_submit')),
      form: find.byType(ServiceFormPage),
      saved: () => controller.jobs.length == 1,
      operation: 'cadastro do pedido',
    );

    expect(controller.jobs, hasLength(1));
    expect(controller.jobs.single.title, 'Trocar lâmpada');
    expect(controller.jobs.single.iconEmoji, '🔧');
    expect(controller.jobs.single.priceCents, 8000);
    expect(find.byType(ServiceFormPage), findsNothing,
        reason: 'O formulário do pedido deve fechar depois de salvar.');
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await advance(tester);
  });

  testWidgets('Pix lista apenas saldos abertos e gastos excluem cancelados',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(380, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = controller.repository;
    final id = await tester.runAsync(() async {
      final open = await repo.addJob(title: 'Pendente', priceCents: 9000);
      await repo.registerJobPayment(jobId: open, amountCents: 2000);
      final paid = await repo.addJob(title: 'Quitado', priceCents: 100);
      await repo.registerJobPayment(jobId: paid, amountCents: 100);
      final cancelled = await repo.addJob(title: 'Cancelado', priceCents: 100);
      await repo.updateJobStatus(cancelled, 'cancelled');
      await controller.refresh();
      return open;
    });
    expect(id, isNotNull);
    await tester.pumpWidget(MaterialApp(
      home: PixPage(controller: controller, initialJobId: id)));
    await advance(tester);
    expect(find.text('70,00'), findsOneWidget);
    expect(find.textContaining('Saldo em aberto'), findsOneWidget);
    expect(find.textContaining('Quitado', skipOffstage: false), findsNothing);
    expect(find.textContaining('Cancelado', skipOffstage: false), findsNothing);
    await tester.pumpWidget(MaterialApp(
      home: FinanceEntryPage(controller: controller, initialJobId: id)));
    await advance(tester);
    expect(find.textContaining('Quitado', skipOffstage: false), findsWidgets);
    expect(find.textContaining('Cancelado', skipOffstage: false), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('atalhos abrem a lista correta mesmo após buscar no catálogo',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1550));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(() async {
      final repo = controller.repository;
      final today = await repo.addJob(title: 'Visita quitada', priceCents: 5000,
          scheduledAt: DateTime.now().millisecondsSinceEpoch);
      await repo.registerJobPayment(jobId: today, amountCents: 5000);
      await repo.addJob(title: 'Portão pendente', priceCents: 9000,
          notes: 'Detalhe do portão');
      final cancelled = await repo.addJob(title: 'Cancelado', priceCents: 5000,
          scheduledAt: DateTime.now().millisecondsSinceEpoch);
      await repo.updateJobStatus(cancelled, 'cancelled');
      await controller.refresh();
    });
    await tester.pumpWidget(MaterialApp(
        home: AppShell(controller: controller, onToggleTheme: () {})));
    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    Future<void> home() => tap(find.byIcon(Icons.home_outlined));

    await tap(find.text('Ver pedidos →'));
    expect(find.text('Pedidos (3)'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('order_search')), 'inexistente');
    await tester.pumpAndSettle();
    expect(find.text('Nenhum pedido encontrado'), findsOneWidget);
    await tap(find.text('Catálogo'));
    expect(find.text('Serviços que você oferece'), findsOneWidget);
    await home();
    await tap(find.textContaining('previsto(s) para hoje'));
    expect(find.text('Visita quitada'), findsOneWidget);
    expect(find.text('Pedidos (1)'), findsOneWidget);
    expect(find.text('Portão pendente'), findsNothing);
    await home();
    await tap(find.textContaining('com pagamento pendente'));
    expect(find.text('Pedidos (1)'), findsOneWidget);
    expect(find.text('Portão pendente'), findsOneWidget);
    expect(find.text('Visita quitada'), findsNothing);
    await home();
    await tap(find.text('Portão pendente'));
    expect(find.text('Detalhe do portão'), findsOneWidget);
    expect(find.text('Receber'), findsOneWidget);
    await tap(find.text('Ver todos os pedidos'));
    expect(find.text('Pedidos (3)'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('cadastros compactos mantêm dados opcionais em 320 pixels',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: ClientFormPage(controller: controller)));
    expect(find.byKey(const ValueKey('client_name_input')), findsOneWidget);
    expect(find.text('Foto do cliente'), findsNothing);
    await tester.tap(find.text('Mais informações (opcional)'));
    await tester.pumpAndSettle();
    expect(find.text('Foto do cliente'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(home: ServiceFormPage(controller: controller)));
    expect(find.byKey(const ValueKey('service_price_input')), findsOneWidget);
    expect(find.text('Trocar ícone'), findsNothing);
    expect(find.text('Adicionar peça'), findsNothing);
    final details = find.byKey(const ValueKey('order_details'));
    await tester.ensureVisible(details);
    await tester.tap(find.text('Detalhes do pedido'));
    await tester.pumpAndSettle();
    final description = find.widgetWithText(TextFormField, 'Descrição do trabalho');
    await showInput(tester, description);
    await tester.enterText(description, 'Sem perder a anotação');
    await closeKeyboard(tester);
    await tester.ensureVisible(find.text('Detalhes do pedido'));
    await tester.tap(find.text('Detalhes do pedido'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Peças e materiais'));
    await tester.tap(find.text('Peças e materiais'));
    await tester.pumpAndSettle();
    expect(find.text('Adicionar peça'), findsOneWidget);
    await tester.ensureVisible(find.text('Detalhes do pedido'));
    await tester.tap(find.text('Detalhes do pedido'));
    await tester.pumpAndSettle();
    await showInput(tester, description);
    expect(tester.widget<TextFormField>(description).controller!.text,
        'Sem perder a anotação');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pedido avulso criado no catálogo volta para a lista em 320 px',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: AppShell(controller: controller, onToggleTheme: () {})));
    await tester.tap(find.byIcon(Icons.work_outline));
    await advance(tester);
    await tester.tap(find.text('Catálogo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar pedido avulso'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('service_name_input')), 'Pintura');
    await tester.enterText(find.byKey(const ValueKey('service_price_input')), '250,00');
    await closeKeyboard(tester);
    await submitAndWaitForClose(tester,
      button: find.byKey(const ValueKey('service_submit')),
      form: find.byType(ServiceFormPage),
      saved: () => controller.jobs.length == 1,
      operation: 'pedido avulso');
    expect(find.text('Pintura'), findsOneWidget);
    expect(find.text('Pedidos (1)'), findsOneWidget);
    await tester.ensureVisible(find.text('Receber'));
    await tester.tap(find.text('Receber'));
    await tester.pumpAndSettle();
    expect(find.text('Registrar pagamento'), findsOneWidget);
    await showInput(tester, find.text('Confirmar recebimento'));
    expect(controller.jobs.single.paidCents, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('paginação de clientes e pedidos mantém busca em todos os registros',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(() async {
      final repo = controller.repository;
      for (var i = 0; i < 45; i++) {
        await repo.addClient(name: 'Cliente ${i.toString().padLeft(2, '0')}');
        await repo.addJob(title: 'Pedido ${i.toString().padLeft(2, '0')}',
            priceCents: 1000);
      }
      await controller.refresh();
    });
    await tester.pumpWidget(MaterialApp(
        home: AppShell(controller: controller, onToggleTheme: () {})));
    await tester.tap(find.byIcon(Icons.people_outline));
    await tester.pumpAndSettle();
    expect(find.text('Página 1 de 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Próxima página'));
    await tester.pumpAndSettle();
    expect(find.text('Página 2 de 2'), findsOneWidget);
    expect(find.text('Cliente 40'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Cliente 00');
    await tester.pumpAndSettle();
    expect(find.text('Cliente 00'), findsWidgets);
    expect(find.text('Página 2 de 2'), findsNothing);
    await tester.tap(find.byIcon(Icons.work_outline));
    await tester.pumpAndSettle();
    expect(find.text('Página 1 de 2'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('order_search')), 'Pedido 00');
    await tester.pumpAndSettle();
    expect(find.text('Pedidos (1)'), findsOneWidget);
    expect(find.text('Pedido 00'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
