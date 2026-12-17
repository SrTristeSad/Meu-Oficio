import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/app/app_controller.dart';
import 'package:meu_oficio/core/backup/backup_service.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:meu_oficio/data/models.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

class CountingRepository extends ManagementRepository {
  CountingRepository(super.db);
  int clientReads = 0;
  int jobReads = 0;
  int entryReads = 0;
  int settingsReads = 0;
  int templateReads = 0;

  @override
  Future<List<ClientRecord>> clients({bool includePhotos = true}) {
    clientReads++;
    return super.clients(includePhotos: includePhotos);
  }
  @override
  Future<List<JobRecord>> jobs() {
    jobReads++;
    return super.jobs();
  }
  @override
  Future<List<FinanceEntry>> entries() {
    entryReads++;
    return super.entries();
  }
  @override
  Future<Map<String, String>> settingsSnapshot() {
    settingsReads++;
    return super.settingsSnapshot();
  }
  @override
  Future<List<ServiceTemplate>> serviceTemplates() {
    templateReads++;
    return super.serviceTemplates();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    ffi.sqfliteFfiInit();
    databaseFactory = ffi.databaseFactoryFfi;
  });
  late Database db;
  late CountingRepository repo;
  late AppController app;
  setUp(() async {
    db = await const AppDatabase().open(pathOverride: inMemoryDatabasePath);
    repo = CountingRepository(db);
    app = AppController(repo);
  });
  tearDown(() async {
    app.dispose();
    await db.close();
  });

  test('recarga seletiva preserva totais, nomes e evita consultas pesadas', () async {
    await app.refresh();
    await app.addClient('João', '', '');
    expect(repo.clientReads, 2);
    expect(repo.jobReads, 1);
    expect(repo.entryReads, 1);
    expect(repo.settingsReads, 1);
    expect(repo.templateReads, 1);
    final client = app.clients.single.id;
    await app.addJob('Reparo', 10000, client, '');
    await app.registerPayment(app.jobs.single.id, 3000);
    expect(app.receivables, 7000);
    expect(app.monthIncome, 3000);
    expect(repo.clientReads, 2);
    expect(repo.jobReads, 3);
    expect(repo.entryReads, 2);
    await app.updateClient(client, 'João atualizado', '', '');
    expect(app.jobs.single.clientName, 'João atualizado');
    expect(app.monthIncome, 3000);
    await app.updateOwnerProfile('Profissional', 'avatar');
    expect(repo.settingsReads, 2);
    expect(repo.templateReads, 1);
    expect(repo.jobReads, 4);
  });

  test('fotos e comprovantes carregados por demanda continuam no backup', () async {
    final image = base64Encode(Uint8List(120000));
    final client = await repo.addClient(name: 'Cliente', photoBase64: image);
    final job = await repo.addJob(title: 'Pedido', priceCents: 100, clientId: client);
    final proof = base64Encode(Uint8List(1250000)..setAll(0, ascii.encode('%PDF-1.7')));
    await repo.addProof(jobId: job, filename: 'doc.pdf',
        mimeType: 'application/pdf', base64Content: proof);
    await app.refresh();
    expect(app.clients.single.hasPhoto, isTrue);
    expect(app.clients.single.photoBase64, isEmpty);
    expect((await repo.clientById(client))!.photoBase64, image);
    final headers = await repo.proofsForJob(job, includeContent: false);
    expect(headers.single.contentBase64, isEmpty);
    expect((await repo.proofById(headers.single.id))!.contentBase64, proof);
    final snapshot = await BackupService(db).snapshot();
    final tables = snapshot['tables'] as Map;
    expect((tables['clients'] as List).single['photo_base64'], image);
    expect((tables['payment_proofs'] as List).single['content_base64'], proof);
  });

  test('5000 clientes e 10000 lançamentos mantêm saldo exato', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      var batch = txn.batch();
      for (var i = 0; i < 5000; i++) {
        batch.insert('clients', {'name': 'Cliente $i', 'created_at': now});
        if ((i + 1) % 500 == 0) {
          await batch.commit(noResult: true);
          batch = txn.batch();
        }
      }
      for (var i = 0; i < 10000; i++) {
        batch.insert('finance_entries', {
          'type': i.isEven ? 'income' : 'expense',
          'amount_cents': i.isEven ? 200 : 50, 'created_at': now,
        });
        if ((i + 1) % 500 == 0) {
          await batch.commit(noResult: true);
          batch = txn.batch();
        }
      }
    });
    await app.refresh();
    expect(app.clients, hasLength(5000));
    expect(app.entries, hasLength(10000));
    expect(app.monthResult, 750000);
    final indexes = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='index'");
    expect(indexes.map((r) => r['name']), containsAll([
      'idx_materials_expense', 'idx_proofs_job_time', 'idx_finance_job_type',
    ]));
  });
}
