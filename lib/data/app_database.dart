import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  const AppDatabase();

  Future<String> _resolveDatabasePath(String? override) async {
    if (override != null) return override;
    final directory = await getDatabasesPath();
    return p.join(directory, 'meu_oficio.sqlite');
  }

  Future<Database> open({String? pathOverride}) async {
    final databasePath = await _resolveDatabasePath(pathOverride);
    return openDatabase(
      databasePath,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE clients (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE jobs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            client_id INTEGER REFERENCES clients(id) ON DELETE SET NULL,
            title TEXT NOT NULL,
            price_cents INTEGER NOT NULL CHECK(price_cents >= 0),
            status TEXT NOT NULL DEFAULT 'open'
              CHECK(status IN ('open', 'completed', 'cancelled')),
            notes TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE finance_entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            job_id INTEGER REFERENCES jobs(id) ON DELETE RESTRICT,
            type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
            amount_cents INTEGER NOT NULL CHECK(amount_cents > 0),
            note TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_jobs_client ON jobs(client_id)');
        await db.execute(
            'CREATE INDEX idx_finance_job ON finance_entries(job_id)');
        await db.execute(
            'CREATE INDEX idx_finance_time ON finance_entries(created_at)');
        await _upgradeTo2(db);
      },
      onUpgrade: (db, previous, next) async {
        if (previous == 1 && next == 2) {
          await _upgradeTo2(db);
          return;
        }
        throw StateError('Migração não implementada: $previous -> $next');
      },
    );
  }

  static Future<void> _upgradeTo2(DatabaseExecutor db) async {
    await db.execute(
      'ALTER TABLE finance_entries ADD COLUMN is_void INTEGER NOT NULL DEFAULT 0'
      ' CHECK(is_void IN (0,1))',
    );
    await db.execute(
      "ALTER TABLE finance_entries ADD COLUMN void_reason TEXT NOT NULL DEFAULT ''",
    );
    await db.execute(
      'ALTER TABLE finance_entries ADD COLUMN voided_at INTEGER',
    );
    await db.execute('''
      CREATE TABLE audit_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        action TEXT NOT NULL,
        record_type TEXT NOT NULL,
        record_id INTEGER NOT NULL,
        details TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_audit_events_created ON audit_events(created_at)',
    );
  }
}
