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
    await expectLater(repo.addClient(
      name: 'Pessoa', document: '12345678909'),
      throwsArgumentError,
    );
    await expectLater(repo.addClient(
      name: 'Empresa', clientType: 'business',
      document: '00.000.000/E08G-11'),
      throwsArgumentError,
    );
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
}
