import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/app/app_controller.dart';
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

  late Directory temp;
  late sqflite.Database db;
  late ManagementRepository repo;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('meu_oficio_audit_');
    db = await const AppDatabase().open(
      pathOverride: '${temp.path}/audit.sqlite');
    repo = ManagementRepository(db);
  });

  tearDown(() async {
    await db.close();
    await temp.delete(recursive: true);
  });

  test('gastos do cliente não reduzem preço e despesas não duplicam', () async {
    final clientId = await repo.addClient(name: 'Maria');
    final orderId = await repo.addJob(
      title: 'Instalação', clientId: clientId, priceCents: 20000,
      materialItems: const [
        JobMaterial(name: 'Peça comprada pelo prestador',
          quantityMilli: 1000, unitPriceCents: 5000, payer: 'provider'),
        JobMaterial(name: 'Peça comprada pelo cliente',
          quantityMilli: 1000, unitPriceCents: 2000, payer: 'client'),
      ],
    );

    expect((await repo.jobs()).single.priceCents, 20000);
    expect((await repo.jobs()).single.estimatedNetCents, 15000);
    expect(await repo.entries(), isEmpty);

    await repo.recordProviderMaterialOutflow(orderId);
    final extra = await repo.addEntry(
      type: 'expense', amountCents: 1000,
      note: 'Combustível', jobId: orderId);
    var job = (await repo.jobs()).single;
    expect(job.priceCents, 20000);
    expect(job.paidCents, 0);
    expect(job.providerMaterialsCents, 5000);
    expect(job.clientMaterialsCents, 2000);
    expect(job.extraExpensesCents, 1000);
    expect(job.estimatedNetCents, 14000);
    expect(await repo.entries(), hasLength(2));

    await repo.registerJobPayment(jobId: orderId, amountCents: 8000);
    job = (await repo.jobs()).single;
    expect(job.outstandingCents, 12000);

    await expectLater(repo.addEntry(
      type: 'income', amountCents: 1000,
      note: 'Recebimento incorreto', jobId: orderId),
      throwsArgumentError,
    );

    final encryptedBackup = await BackupService(db).snapshot();
    await BackupService(db).restore(encryptedBackup);
    job = (await repo.jobs()).single;
    expect(job.extraExpensesCents, 1000);
    expect(job.paidCents, 8000);

    await repo.voidEntry(extra, 'Combustível lançado em duplicidade');
    job = (await repo.jobs()).single;
    expect(job.extraExpensesCents, 0);
    expect(job.estimatedNetCents, 15000);
  });

  test('clientes pessoas não aceitam documento e empresas usam CNPJ', () async {
    expect(() => repo.addClient(
      name: 'Pessoa', document: '12345678909'), throwsArgumentError);
    expect(() => repo.addClient(
      name: 'Empresa', clientType: 'business',
      document: '00.000.000/E08G-11'), throwsArgumentError);
    await repo.addClient(name: 'Empresa', clientType: 'business',
        document: '00.000.000/E08G-12');
    expect((await repo.clients()).single.document, '00000000E08G12');
  });

  test('gravações múltiplas do perfil são atômicas', () async {
    await repo.setSettings({
      'owner_name': 'Prestador',
      'owner_cnpj': '04252011000110',
    });
    await expectLater(repo.setSettings({
      'owner_name': 'Não deve alterar',
      'unknown_setting': 'bloqueada',
    }), throwsArgumentError);
    expect(await repo.getSetting('owner_name'), 'Prestador');
    expect(await repo.getSetting('owner_cnpj'), '04252011000110');
  });

  Future<String> charge(int? job, int? amount) => repo.generatePix(
    key: 'loja@example.com', merchantName: 'Loja', city: 'Recife',
    jobId: job, amountCents: amount,
  );

  test('Pix livre aceita valor aberto e não cria receita', () async {
    expect(await charge(null, null), contains('br.gov.bcb.pix'));
    expect(await charge(null, 1234), contains('540512.34'));
    expect(await repo.entries(), isEmpty);
  });

  test('Pix vinculado respeita saldo atualizado, quitação e estorno', () async {
    final id = await repo.addJob(title: 'Reparo', priceCents: 10000);
    await repo.registerJobPayment(jobId: id, amountCents: 4000);
    await repo.updateJobStatus(id, 'completed');
    await expectLater(charge(id, null), throwsArgumentError);
    await expectLater(charge(id, 0), throwsArgumentError);
    await expectLater(charge(id, 6001), throwsStateError);
    expect(await repo.getSetting('pix_key'), isEmpty);
    expect(await charge(id, 2500), contains('540525.00'));
    expect(await charge(id, 6000), contains('540560.00'));
    expect((await repo.jobs()).single.outstandingCents, 6000);
    final receipt = await repo.registerJobPayment(jobId: id, amountCents: 6000);
    await expectLater(charge(id, 1), throwsStateError);
    await repo.voidEntry(receipt, 'Pagamento incorreto');
    expect(await charge(id, 6000), contains('540560.00'));
  });

  test('pedido cancelado ou ausente bloqueia gastos e Pix', () async {
    final job = await repo.addJob(title: 'Obra', priceCents: 1200);
    await repo.updateJobStatus(job, 'cancelled');
    for (final id in [job, job + 1]) {
      await expectLater(charge(id, 100), throwsStateError);
      await expectLater(repo.addEntry(
        jobId: id, type: 'expense', amountCents: 100, note: 'Taxi',
      ), throwsStateError);
    }
    expect(await repo.entries(), isEmpty);
    await repo.addEntry(type: 'expense', amountCents: 50, note: 'Geral');
    await repo.updateJobStatus(job, 'open');
    await repo.addEntry(jobId: job, type: 'expense', amountCents: 20, note: 'Taxi');
    expect(await repo.entries(), hasLength(2));
  });

  test('falha na gravação da cidade reverte chave e nome Pix', () async {
    await repo.setSettings({'pix_key': 'old@example.com', 'pix_name': 'Antes'});
    await db.execute("""
      CREATE TRIGGER deny_city BEFORE INSERT ON app_settings
      WHEN NEW.setting_key = 'pix_city'
      BEGIN SELECT RAISE(ABORT, 'teste'); END
    """);
    await expectLater(charge(null, 123), throwsA(isA<Exception>()));
    expect(await repo.getSetting('pix_key'), 'old@example.com');
    expect(await repo.getSetting('pix_name'), 'Antes');
  });

  test('comprovante renomeado é rejeitado sem alterar o caixa', () async {
    final job = await repo.addJob(title: 'Reparo', priceCents: 100);
    await expectLater(repo.addProof(jobId: job, filename: 'falso.pdf',
        mimeType: 'application/pdf', base64Content: 'iVBORw0KGgoAAAANSUhEUg=='),
        throwsArgumentError);
    expect(await repo.proofsForJob(job), isEmpty);
    expect(await repo.entries(), isEmpty);
  });

  test('saldo do período exclui lançamentos futuros e estornados', () async {
    final app = AppController(repo);
    addTearDown(app.dispose);
    await repo.addEntry(type: 'income', amountCents: 500, note: 'Hoje');
    final future = await repo.addEntry(
        type: 'income', amountCents: 900, note: 'Outro período');
    await db.update('finance_entries', {
      'created_at': DateTime(DateTime.now().year + 2).millisecondsSinceEpoch,
    }, where: 'id = ?', whereArgs: [future]);
    final voided = await repo.addEntry(
        type: 'expense', amountCents: 80, note: 'Erro');
    await repo.voidEntry(voided, 'Valor incorreto');
    await app.refresh();
    for (final period in ChartPeriod.values) {
      expect(app.amountFor(period, 'income'), 500);
      expect(app.amountFor(period, 'expense'), 0);
    }
    expect(app.monthResult, 500);
  });
}
