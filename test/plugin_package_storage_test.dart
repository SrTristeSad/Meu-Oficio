import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/core/extensions/plugin_contract.dart';
import 'package:meu_oficio/core/extensions/plugin_manager.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    ffi.sqfliteFfiInit();
    databaseFactory = ffi.databaseFactoryFfiNoIsolate;
  });

  late Directory temp;
  late Database db;
  late ManagementRepository repository;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('oficio_plugin_');
    db = await const AppDatabase().open(
        pathOverride: '${temp.path}/plugins.sqlite');
    repository = ManagementRepository(db);
  });

  tearDown(() async {
    await db.close();
    await temp.delete(recursive: true);
  });

  String package({String id = 'exemplo.clientes'}) => jsonEncode({
    'schema': 1,
    'id': id,
    'name': 'Clientes',
    'version': '1.0.0',
    'view': 'customers',
    'permissions': ['readClients'],
  });

  test('importação exige autorização e persiste entre reinicializações', () async {
    final manager = PluginManager(repository);
    await manager.installPackage(package());
    expect(manager.isImported('exemplo.clientes'), isTrue);
    expect(manager.isActive('exemplo.clientes'), isFalse);
    await expectLater(manager.setEnabled('exemplo.clientes', true),
        throwsStateError);

    await manager.setEnabled('exemplo.clientes', true,
        grantedCapabilities: {PluginCapability.readClients});
    expect(manager.isActive('exemplo.clientes'), isTrue);
    final restarted = PluginManager(repository);
    await restarted.initialize();
    expect(restarted.isImported('exemplo.clientes'), isTrue);
    expect(restarted.isActive('exemplo.clientes'), isTrue);

    await restarted.revokeAfterRestore();
    expect(restarted.isImported('exemplo.clientes'), isTrue);
    expect(restarted.isActive('exemplo.clientes'), isFalse);
    await restarted.removePackage('exemplo.clientes');
    expect(restarted.isImported('exemplo.clientes'), isFalse);

    final fresh = PluginManager(repository);
    await fresh.initialize();
    expect(fresh.isImported('exemplo.clientes'), isFalse);
    manager.dispose();
    restarted.dispose();
    fresh.dispose();
  });

  test('pacote corrompido não impede a abertura dos plugins', () async {
    await repository.setSetting('plugin.package.v1.exemplo.corrompido', '{');
    final manager = PluginManager(repository);
    await manager.initialize();
    expect(manager.invalidPackages, 1);
    expect(manager.available.length, greaterThanOrEqualTo(2));
    manager.dispose();
  });

  test('preferências são recuperadas em uma leitura única', () async {
    await repository.setSettings({
      'owner_name': 'Ana',
      'document_brand': 'Ateliê Ana',
      'document_color': '205A9C',
    });
    final snapshot = await repository.settingsSnapshot();
    expect(snapshot['owner_name'], 'Ana');
    expect(snapshot['document_brand'], 'Ateliê Ana');
    expect(snapshot['document_color'], '205A9C');
  });
}
