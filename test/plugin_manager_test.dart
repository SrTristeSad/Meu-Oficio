import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/core/extensions/plugin_contract.dart';
import 'package:meu_oficio/core/extensions/plugin_manager.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    ffi.sqfliteFfiInit();
    sqflite.databaseFactory = ffi.databaseFactoryFfiNoIsolate;
  });

  late Directory temp;
  late sqflite.Database db;
  late ManagementRepository repo;
  late PluginManager manager;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('oficio_plugins_');
    db = await const AppDatabase().open(
      pathOverride: '${temp.path}/plugins.sqlite');
    repo = ManagementRepository(db);
    manager = PluginManager(repo);
    await manager.initialize();
  });

  tearDown(() async {
    manager.dispose();
    await db.close();
    await temp.delete(recursive: true);
  });

  test('nenhum plugin vem ativado e o núcleo funciona sem eles', () async {
    expect(manager.available.length, 2);
    expect(manager.isActive('oficio.agenda'), isFalse);
    expect(manager.isActive('oficio.clientes'), isFalse);
    await repo.addClient(name: 'Maria');
    expect((await repo.clients()).single.name, 'Maria');
  });

  test('somente a permissão aprovada é salva e restaurada', () async {
    await expectLater(manager.setEnabled('oficio.agenda', true,
        grantedCapabilities: {}), throwsStateError);
    expect(manager.isActive('oficio.agenda'), isFalse);
    expect(await repo.getSetting('plugin.v1.oficio.agenda'), isEmpty);

    await manager.setEnabled('oficio.agenda', true,
        grantedCapabilities: {PluginCapability.readServices});
    expect(manager.isActive('oficio.agenda'), isTrue);
    expect(await repo.getSetting('plugin.v1.oficio.agenda'),
      contains('readServices'));
    expect(manager.registry.contextFor('oficio.agenda'), isNotNull);

    // Fresh instance simulates restarting the application process.
    final restarted = PluginManager(repo);
    try {
      await restarted.initialize();
      expect(restarted.isActive('oficio.agenda'), isTrue);
      expect(restarted.isActive('oficio.clientes'), isFalse);
    } finally {
      restarted.dispose();
    }
  });

  test('contextos ocultam telefones, documentos e valores financeiros', () async {
    await repo.addClient(name: 'Maria', phone: '71999990000',
        notes: 'Confidencial');
    await repo.addJob(title: 'Reforma', priceCents: 50000,
        notes: 'Anotação particular');
    await manager.setEnabled('oficio.clientes', true,
        grantedCapabilities: {PluginCapability.readClients});
    await manager.setEnabled('oficio.agenda', true,
        grantedCapabilities: {PluginCapability.readServices});
    final clients = await manager.registry.contextFor('oficio.clientes').readClients();
    final jobs = await manager.registry.contextFor('oficio.agenda').readServices();
    expect(clients.single.name, 'Maria');
    expect(clients.single.phone, isEmpty);
    expect(clients.single.notes, isEmpty);
    expect(clients.single.document, isEmpty);
    expect(clients.single.photoBase64, isEmpty);
    expect(jobs.single.title, 'Reforma');
    expect(jobs.single.priceCents, 0);
    expect(jobs.single.notes, isEmpty);
  });

  test('desativar revoga imediatamente contexto e persiste estado', () async {
    await repo.addClient(name: 'Maria');
    await manager.setEnabled('oficio.clientes', true,
        grantedCapabilities: {PluginCapability.readClients});
    final context = manager.registry.contextFor('oficio.clientes');
    expect((await context.readClients()).single.name, 'Maria');
    await expectLater(context.readServices(), throwsStateError);

    await manager.setEnabled('oficio.clientes', false);
    expect(manager.isActive('oficio.clientes'), isFalse);
    await expectLater(context.readClients(), throwsStateError);
    expect(await repo.getSetting('plugin.v1.oficio.clientes'),
      contains('"enabled":false'));
    final restarted = PluginManager(repo);
    try {
      await restarted.initialize();
      expect(restarted.isActive('oficio.clientes'), isFalse);
    } finally {
      restarted.dispose();
    }
  });

  test('backup restaurado exige autorizar novamente todos os plugins', () async {
    await manager.setEnabled('oficio.agenda', true,
        grantedCapabilities: {PluginCapability.readServices});
    final heldContext = manager.registry.contextFor('oficio.agenda');
    await manager.revokeAfterRestore();
    expect(manager.isActive('oficio.agenda'), isFalse);
    await expectLater(heldContext.readServices(), throwsStateError);
    final next = PluginManager(repo);
    try {
      await next.initialize();
      expect(next.isActive('oficio.agenda'), isFalse);
    } finally {
      next.dispose();
    }
  });

  test('chaves arbitrárias não entram na configuração SQLite', () async {
    await expectLater(repo.setSetting('plugin.v1../evil', 'yes'),
        throwsArgumentError);
    expect(await repo.getSetting('plugin.v1../evil'), isEmpty);
  });
}
