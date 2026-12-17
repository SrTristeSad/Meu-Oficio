import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/core/backup/backup_service.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:meu_oficio/data/models.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    ffi.sqfliteFfiInit();
    sqflite.databaseFactory = ffi.databaseFactoryFfi;
  });

  late Directory tempDir;
  late String databasePath;
  late sqflite.Database database;
  late ManagementRepository repository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meu_oficio_db_');
    databasePath = '${tempDir.path}/tested.sqlite';
    database = await const AppDatabase().open(pathOverride: databasePath);
    repository = ManagementRepository(database);
  });

  tearDown(() async {
    await database.close();
    await tempDir.delete(recursive: true);
  });

  test('catálogo reutilizável preserva preço e materiais de cada pedido', () async {
    final maria = await repository.addClient(name: 'Maria');
    final joao = await repository.addClient(name: 'João');
    await repository.saveServiceTemplate(
      title: 'Instalação de chuveiro', priceCents: 15000,
      category: 'Elétrica', iconEmoji: '🚿',
      notes: 'Instalação comum', materials: '',
      materialItems: const [
        JobMaterial(name: 'Resistência', quantityMilli: 1000,
          unitPriceCents: 4500, payer: 'provider'),
      ],
    );
    final template = (await repository.serviceTemplates()).single;
    expect(template.materialItems, hasLength(1));
    final orderMaria = await repository.addJob(
      title: template.title, priceCents: template.priceCents,
      clientId: maria, templateId: template.id,
      category: template.category,
      materialItems: [
        for (final item in template.materialItems)
          JobMaterial(name: item.name, quantityMilli: item.quantityMilli,
              unitPriceCents: item.unitPriceCents, payer: item.payer),
      ],
    );
    final orderJoao = await repository.addJob(
      title: template.title, priceCents: 12000,
      clientId: joao, templateId: template.id,
      category: template.category,
      materialItems: const [
        JobMaterial(name: 'Resistência', quantityMilli: 1000,
          unitPriceCents: 4500, payer: 'client'),
      ],
    );
    await repository.saveServiceTemplate(
      id: template.id, title: 'Instalação especial',
      priceCents: 20000, category: 'Elétrica',
      iconEmoji: '🚿', notes: '', materials: '',
      materialItems: const [],
    );
    final jobs = await repository.jobs();
    final forMaria = jobs.singleWhere((j) => j.id == orderMaria);
    final forJoao = jobs.singleWhere((j) => j.id == orderJoao);
    expect(forMaria.priceCents, 15000);
    expect(forJoao.priceCents, 12000);
    expect(forMaria.providerMaterialsCents, 4500);
    expect(forJoao.providerMaterialsCents, 0);
    expect(forJoao.clientMaterialsCents, 4500);
    expect(forMaria.clientName, 'Maria');
    expect(forJoao.clientName, 'João');
    expect((await repository.serviceTemplates()).single.priceCents, 20000);
    final saved = await BackupService(database).snapshot();
    await BackupService(database).restore(saved);
    expect(await repository.jobs(), hasLength(2));
    expect((await repository.serviceTemplates()).single.title, 'Instalação especial');
  });

    test('registro parcial, estorno e restrições de saldo', () async {
    final clientId = await repository.addClient(name: 'Carlos');
    final serviceId = await repository.addJob(
      title: 'Manutenção',
      priceCents: 15000,
      clientId: clientId,
    );

    final paymentId = await repository.registerJobPayment(
      jobId: serviceId,
      amountCents: 6000,
    );
    expect((await repository.jobs()).single.paidCents, 6000);
    expect((await repository.jobs()).single.outstandingCents, 9000);

    await expectLater(
      repository.registerJobPayment(jobId: serviceId, amountCents: 9001),
      throwsStateError,
    );
    await expectLater(
      repository.updateJob(
        id: serviceId,
        title: 'Manutenção',
        priceCents: 4000,
        clientId: clientId,
        notes: '',
      ),
      throwsStateError,
    );
    await expectLater(
      repository.updateJobStatus(serviceId, 'cancelled'),
      throwsStateError,
    );
    expect((await repository.jobs()).single.status, 'open');

    await repository.voidEntry(paymentId, 'Pagamento digitado errado');
    expect((await repository.jobs()).single.paidCents, 0);
    expect((await repository.jobs()).single.outstandingCents, 15000);
    final payment = (await repository.entries()).single;
    expect(payment.isVoid, isTrue);
    expect(payment.voidReason, 'Pagamento digitado errado');

    await repository.updateJobStatus(serviceId, 'cancelled');
    expect((await repository.jobs()).single.status, 'cancelled');

    final log = await database.query('audit_events');
    expect(log.where((event) => event['action'] == 'void'), hasLength(1));
  });

  test('edições preservam IDs e geram auditoria', () async {
    final id = await repository.addClient(name: 'Cliente inicial');
    await repository.updateClient(
      id: id, name: 'Cliente atualizado', phone: '11999999999', notes: 'Observações',
    );
    expect((await repository.clients()).single.name, 'Cliente atualizado');
    final log = await database.query('audit_events');
    expect(log.single['record_id'], id);
    expect(log.single['record_type'], 'client');
  });

  test('restauração válida substitui tudo e preserva pagamentos', () async {
    final clientId = await repository.addClient(name: 'Original');
    final serviceId = await repository.addJob(
        title: 'Serviço', priceCents: 10000, clientId: clientId);
    await repository.registerJobPayment(
        jobId: serviceId, amountCents: 4000);

    final backup = BackupService(database);
    final snapshot = await backup.snapshot();

    await repository.addClient(name: 'Apagar na restauração');
    await backup.restore(snapshot);

    expect((await repository.clients()), hasLength(1));
    expect((await repository.jobs()).single.paidCents, 4000);
    expect((await repository.jobs()).single.outstandingCents, 6000);
  });

  test('erro no meio da restauração não apaga banco anterior', () async {
    await repository.addClient(name: 'Registro importante');
    final original = await BackupService(database).snapshot();
    final broken = Map<String, Object?>.from(original);
    final tables = Map<String, Object?>.from(original['tables'] as Map);
    final clients = (tables['clients'] as List)
        .map((item) => Map<String, Object?>.from(item as Map))
        .toList();
    clients.first['invalid_column'] = 1;
    tables['clients'] = clients;
    broken['tables'] = tables;

    await expectLater(
      BackupService(database).restore(broken),
      throwsA(isA<Exception>()),
    );

    expect((await repository.clients()).single.name, 'Registro importante');
  });


  test('cliente pode salvar foto e avatar sem perder os dados', () async {
    final id = await repository.addClient(
      name: 'Maria', phone: '71999990000',
      email: 'maria@example.com', address: 'Rua das Flores',
      clientType: 'business', businessName: 'Ateliê Maria',
      avatarEmoji: '🎨', photoBase64: 'AQIDBA==',
    );
    final found = (await repository.clients()).single;
    expect(found.id, id);
    expect(found.avatarEmoji, '🎨');
    expect(found.photoBase64, 'AQIDBA==');
    expect(found.businessName, 'Ateliê Maria');

    final snapshot = await BackupService(database).snapshot();
    expect(snapshot['schema'], 5);
    await repository.updateClient(
      id: id, name: 'Maria 2', phone: '',
      notes: '', email: '', address: '', clientType: 'person',
      businessName: '', document: '',
      avatarEmoji: '👩', photoBase64: '',
    );
    await BackupService(database).restore(snapshot);
    expect((await repository.clients()).single.photoBase64, 'AQIDBA==');
  });

  test('serviço com ícone, data, local e materiais', () async {
    final id = await repository.addJob(
      title: 'Troca de chuveiro',
      priceCents: 18000,
      iconEmoji: '🚿',
      category: 'Hidráulica',
      notes: 'Cliente relatou problema no aquecimento',
      materials: 'Resistência nova',
      location: 'Rua A, 123',
      scheduledAt: 1792440000000,
    );
    final job = (await repository.jobs()).single;
    expect(job.id, id);
    expect(job.iconEmoji, '🚿');
    expect(job.category, 'Hidráulica');
    expect(job.materials, 'Resistência nova');
    expect(job.location, 'Rua A, 123');
    expect(job.scheduledAt, 1792440000000);
  });

  test('schema 2 do backup antigo restaura com defaults no banco v4', () async {
    const old = <String, Object?>{
      'schema': 2,
      'created_at': '2026-10-19T00:00:00Z',
      'tables': <String, Object?>{
        'clients': <Map<String, Object?>>[
          {
            'id': 1, 'name': 'Cliente antigo', 'phone': '111',
            'notes': '', 'created_at': 123,
          },
        ],
        'jobs': <Map<String, Object?>>[
          {
            'id': 1, 'client_id': 1, 'title': 'Serviço antigo',
            'price_cents': 1000, 'notes': '', 'status': 'open',
            'created_at': 124,
          },
        ],
        'finance_entries': <Map<String, Object?>>[],
        'audit_events': <Map<String, Object?>>[],
      },
    };
    await BackupService(database).restore(old);
    expect((await repository.clients()).single.avatarEmoji, '👤');
    expect((await repository.jobs()).single.iconEmoji, '🔧');
  });


  test('migração v2→v4 preserva cadastros e informações financeiras', () async {
    await database.close();
    await ffi.databaseFactoryFfi.deleteDatabase(databasePath);
    final old = await ffi.databaseFactoryFfi.openDatabase(databasePath);
    await old.execute('''
      CREATE TABLE clients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL, phone TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL
      )
    ''');
    await old.execute('''
      CREATE TABLE jobs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_id INTEGER REFERENCES clients(id),
        title TEXT NOT NULL, price_cents INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'open',
        notes TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL
      )
    ''');
    await old.execute('''
      CREATE TABLE finance_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        job_id INTEGER REFERENCES jobs(id),
        type TEXT NOT NULL, amount_cents INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL,
        is_void INTEGER NOT NULL DEFAULT 0,
        void_reason TEXT NOT NULL DEFAULT '', voided_at INTEGER
      )
    ''');
    await old.execute('''
      CREATE TABLE audit_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        action TEXT NOT NULL, record_type TEXT NOT NULL,
        record_id INTEGER NOT NULL, details TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await old.insert('clients', {
      'id': 1, 'name': 'Cliente na v2', 'phone': '7199999',
      'notes': '', 'created_at': 300,
    });
    await old.insert('jobs', {
      'id': 1, 'client_id': 1, 'title': 'Manutenção anterior',
      'price_cents': 9500, 'status': 'open',
      'notes': '', 'created_at': 301,
    });
    await old.insert('finance_entries', {
      'id': 2, 'job_id': 1, 'type': 'income',
      'amount_cents': 4000, 'note': '', 'created_at': 302,
    });
    await old.setVersion(2);
    await old.close();

    database = await const AppDatabase().open(pathOverride: databasePath);
    repository = ManagementRepository(database);

    expect(await database.getVersion(), 5);
    final client = (await repository.clients()).single;
    expect(client.name, 'Cliente na v2');
    expect(client.avatarEmoji, '👤');
    expect(client.phone, '7199999');
    final job = (await repository.jobs()).single;
    expect(job.title, 'Manutenção anterior');
    expect(job.iconEmoji, '🔧');
    expect(job.paidCents, 4000);
    expect(job.outstandingCents, 5500);
  });


  test('materiais por pagador calculam lucro e saída prevista sem caixa', () async {
    final jobId = await repository.addJob(
      title: 'Reparo de chuveiro', priceCents: 20000,
      materialItems: const [
        JobMaterial(name: 'Resistência', quantityMilli: 1000,
          unitPriceCents: 4800, payer: 'provider'),
        JobMaterial(name: 'Fio', quantityMilli: 2500,
          unitPriceCents: 1200, payer: 'provider'),
        JobMaterial(name: 'Parafuso', quantityMilli: 3000,
          unitPriceCents: 500, payer: 'client'),
      ],
    );
    var job = (await repository.jobs()).single;
    expect(job.id, jobId);
    expect(job.materialItems, hasLength(3));
    expect(job.providerMaterialsCents, 7800);
    expect(job.clientMaterialsCents, 1500);
    expect(job.estimatedNetCents, 12200);
    expect(job.unrecordedProviderCostsCents, 7800);
    expect(await repository.entries(), isEmpty);

    final outflow = await repository.recordProviderMaterialOutflow(jobId);
    expect(outflow, 7800);
    final outgoing = (await repository.entries()).single;
    expect(outgoing.type, 'expense');
    expect(outgoing.amountCents, 7800);
    expect(outgoing.jobId, jobId);
    job = (await repository.jobs()).single;
    expect(job.unrecordedProviderCostsCents, 0);

    await expectLater(
      repository.recordProviderMaterialOutflow(jobId), throwsStateError);
    expect(await repository.entries(), hasLength(1));

    await expectLater(repository.updateJob(
      id: jobId, title: 'Reparo', priceCents: 20000,
      clientId: null, notes: '',
      materialItems: const <JobMaterial>[],
    ), throwsStateError);

    await repository.voidEntry(outgoing.id, 'Despesa cadastrada por engano');
    job = (await repository.jobs()).single;
    expect(job.unrecordedProviderCostsCents, 7800);
    final total = await repository.recordProviderMaterialOutflow(jobId);
    expect(total, 7800);
    expect((await repository.entries()).where((entry) =>
        !entry.isVoid && entry.type == 'expense'), hasLength(1));
  });

  test('rejeita material ligado a receita e preserva a base atual', () async {
    final service = BackupService(database);
    final job = await repository.addJob(
      title: 'Reparo', priceCents: 500,
      materialItems: const [
        JobMaterial(name: 'Porca', quantityMilli: 1000,
            unitPriceCents: 100, payer: 'provider'),
      ],
    );
    final payment = await repository.registerJobPayment(
        jobId: job, amountCents: 250);
    final backup = await service.snapshot();
    final tables = backup['tables'] as Map;
    final material = Map<String, Object?>.from(
        (tables['job_materials'] as List).single as Map);
    material['expense_entry_id'] = payment;
    tables['job_materials'] = [material];
    await repository.addClient(name: 'Após backup');
    await expectLater(service.restore(backup), throwsFormatException);
    expect((await repository.clients()).single.name, 'Após backup');
  });

  test('restaura 30 comprovantes grandes sem importar permissões', () async {
    final service = BackupService(database);
    final job = await repository.addJob(title: 'Teste', priceCents: 500);
    final content = base64Encode(Uint8List(1250000)
      ..setAll(0, ascii.encode('%PDF-1.7')));
    for (var i = 0; i < 30; i++) {
      await repository.addProof(jobId: job, filename: 'doc$i.pdf',
          mimeType: 'application/pdf', base64Content: content);
    }
    await repository.setSetting('plugin.v1.agenda', '{"enabled":true}');
    await repository.setSetting('plugin.package.v1.demo', 'package');
    const password = 'senha de teste longa';
    final bytes = await service.encryptCurrent(password);
    expect(bytes.length, greaterThan(16 * 1024 * 1024));
    expect(bytes.length, lessThan(BackupService.maxFileBytes));
    await database.delete('payment_proofs');
    await service.restore(await BackupService.decryptSnapshot(bytes, password));
    expect(await repository.getSetting('plugin.v1.agenda'), isEmpty);
    expect(await repository.getSetting('plugin.package.v1.demo'), 'package');
    final proofs = await repository.proofsForJob(job);
    expect(proofs, hasLength(30));
    expect(proofs.every((p) => p.contentBase64 == content), isTrue);
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('comprovantes e dados Pix continuam após backup e restore', () async {
    final id = await repository.addJob(
      title: 'Instalação', priceCents: 8500,
    );
    await repository.addProof(
      jobId: id, filename: 'comprovante.png',
      mimeType: 'image/png', base64Content: 'iVBORw0KGgoAAAANSUhEUg==',
    );
    await repository.setSetting('pix_key', 'cliente@example.com');
    await repository.setSetting('owner_avatar', 'portrait:5');

    final backup = await BackupService(database).snapshot();
    expect(backup['schema'], 5);
    expect((backup['tables'] as Map)['payment_proofs'], hasLength(1));

    await repository.deleteProof((await repository.proofsForJob(id)).single.id);
    await repository.setSetting('pix_key', 'outro@example.com');
    await BackupService(database).restore(backup);

    expect((await repository.proofsForJob(id)).single.fileName,
        'comprovante.png');
    expect(await repository.getSetting('pix_key'), 'cliente@example.com');
    expect(await repository.getSetting('owner_avatar'), 'portrait:5');
  });


  test('migração v3→v4 preserva clientes, fotos e serviços existentes', () async {
    await database.close();
    await ffi.databaseFactoryFfi.deleteDatabase(databasePath);
    final old = await ffi.databaseFactoryFfi.openDatabase(databasePath);
    await old.execute('''
      CREATE TABLE clients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL, phone TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL,
        email TEXT NOT NULL DEFAULT '', address TEXT NOT NULL DEFAULT '',
        client_type TEXT NOT NULL DEFAULT 'person',
        business_name TEXT NOT NULL DEFAULT '',
        document TEXT NOT NULL DEFAULT '',
        avatar_emoji TEXT NOT NULL DEFAULT '👤',
        photo_base64 TEXT NOT NULL DEFAULT ''
      )
    ''');
    await old.execute('''
      CREATE TABLE jobs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_id INTEGER REFERENCES clients(id),
        title TEXT NOT NULL, price_cents INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'open',
        notes TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL,
        icon_emoji TEXT NOT NULL DEFAULT '🔧',
        category TEXT NOT NULL DEFAULT '',
        materials TEXT NOT NULL DEFAULT '',
        location TEXT NOT NULL DEFAULT '',
        scheduled_at INTEGER
      )
    ''');
    await old.execute('''
      CREATE TABLE finance_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        job_id INTEGER REFERENCES jobs(id), type TEXT NOT NULL,
        amount_cents INTEGER NOT NULL, note TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL, is_void INTEGER NOT NULL DEFAULT 0,
        void_reason TEXT NOT NULL DEFAULT '', voided_at INTEGER
      )
    ''');
    await old.execute('''
      CREATE TABLE audit_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        action TEXT NOT NULL, record_type TEXT NOT NULL,
        record_id INTEGER NOT NULL, details TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await old.insert('clients', {
      'id': 4, 'name': 'Cliente com foto', 'phone': '',
      'notes': '', 'created_at': 123,
      'avatar_emoji': 'portrait:2', 'photo_base64': 'AQIDBA==',
    });
    await old.insert('jobs', {
      'id': 8, 'client_id': 4, 'title': 'Serviço antigo',
      'price_cents': 8000, 'status': 'open', 'notes': '',
      'created_at': 125, 'icon_emoji': '🔧',
      'materials': 'Material antigo anotado',
    });
    await old.setVersion(3);
    await old.close();

    database = await const AppDatabase().open(pathOverride: databasePath);
    repository = ManagementRepository(database);
    expect(await database.getVersion(), 5);
    final client = (await repository.clients()).single;
    expect(client.id, 4);
    expect(client.photoBase64, 'AQIDBA==');
    expect(client.avatarEmoji, 'portrait:2');
    final service = (await repository.jobs()).single;
    expect(service.title, 'Serviço antigo');
    expect(service.materials, 'Material antigo anotado');
    expect(service.materialItems, isEmpty);
    expect(await database.query('payment_proofs'), isEmpty);
  });

  test('migração real do esquema v1 preserva registros', () async {
    await database.close();
    // Replace the fresh v2 fixture with an actual older on-disk database.
    await ffi.databaseFactoryFfi.deleteDatabase(databasePath);
    final old = await ffi.databaseFactoryFfi.openDatabase(databasePath);
    await old.execute('''
      CREATE TABLE clients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL, phone TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL)
    ''');
    await old.execute('''
      CREATE TABLE jobs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_id INTEGER REFERENCES clients(id) ON DELETE SET NULL,
        title TEXT NOT NULL,
        price_cents INTEGER NOT NULL CHECK(price_cents >= 0),
        status TEXT NOT NULL DEFAULT 'open',
        notes TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL)
    ''');
    await old.execute('''
      CREATE TABLE finance_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        job_id INTEGER REFERENCES jobs(id) ON DELETE RESTRICT,
        type TEXT NOT NULL,
        amount_cents INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL)
    ''');
    await old.insert('clients', {
      'id': 1, 'name': 'Preservado', 'phone': '',
      'notes': '', 'created_at': 123,
    });
    await old.insert('finance_entries', {
      'id': 7, 'job_id': null, 'type': 'income',
      'amount_cents': 9900, 'note': '', 'created_at': 124,
    });
    await old.setVersion(1);
    await old.close();

    database = await const AppDatabase().open(pathOverride: databasePath);
    repository = ManagementRepository(database);
    expect(await database.getVersion(), 5);
    expect((await repository.clients()).single.name, 'Preservado');
    expect((await repository.entries()).single.amountCents, 9900);
    expect((await repository.entries()).single.isVoid, isFalse);
    final oldClient = (await repository.clients()).single;
    expect(oldClient.avatarEmoji, '👤');
    expect(oldClient.photoBase64, '');
    expect(oldClient.email, '');
    expect(oldClient.clientType, 'person');
    expect(await database.query('audit_events'), isEmpty);
  });
}
