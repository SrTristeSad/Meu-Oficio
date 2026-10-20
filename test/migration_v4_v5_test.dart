import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    ffi.sqfliteFfiInit();
    sqflite.databaseFactory = ffi.databaseFactoryFfi;
  });

  test('migração v4→v5 mantém pedido, pagamento e material pagos', () async {
    final dir = await Directory.systemTemp.createTemp('oficio_migration_');
    final path = '${dir.path}/legacy.sqlite';
    final old = await ffi.databaseFactoryFfi.openDatabase(path);
    try {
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
        )''');
      await old.execute('''
        CREATE TABLE jobs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          client_id INTEGER REFERENCES clients(id) ON DELETE SET NULL,
          title TEXT NOT NULL, price_cents INTEGER NOT NULL,
          status TEXT NOT NULL DEFAULT 'open',
          notes TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL,
          icon_emoji TEXT NOT NULL DEFAULT '🔧',
          category TEXT NOT NULL DEFAULT '',
          materials TEXT NOT NULL DEFAULT '',
          location TEXT NOT NULL DEFAULT '',
          scheduled_at INTEGER
        )''');
      await old.execute('''
        CREATE TABLE finance_entries (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          job_id INTEGER REFERENCES jobs(id),
          type TEXT NOT NULL, amount_cents INTEGER NOT NULL,
          note TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL,
          is_void INTEGER NOT NULL DEFAULT 0,
          void_reason TEXT NOT NULL DEFAULT '', voided_at INTEGER
        )''');
      await old.execute('''
        CREATE TABLE job_materials (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          job_id INTEGER NOT NULL REFERENCES jobs(id),
          name TEXT NOT NULL,
          quantity_milli INTEGER NOT NULL,
          unit_price_cents INTEGER NOT NULL,
          payer TEXT NOT NULL,
          expense_entry_id INTEGER REFERENCES finance_entries(id),
          created_at INTEGER NOT NULL
        )''');
      await old.execute('''
        CREATE TABLE payment_proofs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          job_id INTEGER NOT NULL REFERENCES jobs(id),
          file_name TEXT NOT NULL,
          mime_type TEXT NOT NULL,
          content_base64 TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )''');
      await old.execute('''
        CREATE TABLE audit_events (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          action TEXT NOT NULL, record_type TEXT NOT NULL,
          record_id INTEGER NOT NULL, details TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )''');
      await old.execute('''
        CREATE TABLE app_settings (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          setting_key TEXT NOT NULL UNIQUE,
          setting_value TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )''');
      await old.insert('clients', {
        'id': 2, 'name': 'Maria', 'created_at': 100,
        'avatar_emoji': 'portrait:12',
      });
      await old.insert('jobs', {
        'id': 7, 'client_id': 2, 'title': 'Chuveiro',
        'price_cents': 18000, 'status': 'open', 'created_at': 101,
      });
      await old.insert('finance_entries', {
        'id': 9, 'job_id': 7, 'type': 'income',
        'amount_cents': 8000, 'created_at': 102,
      });
      await old.insert('job_materials', {
        'id': 3, 'job_id': 7, 'name': 'Resistência',
        'quantity_milli': 1000, 'unit_price_cents': 3500,
        'payer': 'provider', 'created_at': 103,
      });
      await old.insert('app_settings', {
        'id': 4, 'setting_key': 'owner_name',
        'setting_value': 'Profissional antigo', 'created_at': 104,
      });
      await old.setVersion(4);
    } finally {
      await old.close();
    }

    final migrated = await const AppDatabase().open(pathOverride: path);
    try {
      final repo = ManagementRepository(migrated);
      expect(await migrated.getVersion(), 5);
      expect((await repo.clients()).single.name, 'Maria');
      final job = (await repo.jobs()).single;
      expect(job.id, 7);
      expect(job.clientId, 2);
      expect(job.templateId, isNull);
      expect(job.priceCents, 18000);
      expect(job.paidCents, 8000);
      expect(job.outstandingCents, 10000);
      expect(job.materialItems.single.name, 'Resistência');
      expect(await repo.serviceTemplates(), isEmpty);
      expect(await repo.getSetting('owner_name'), 'Profissional antigo');
    } finally {
      await migrated.close();
      await dir.delete(recursive: true);
    }
  });
}
