import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  const AppDatabase();

  Future<Database> open() async {
    final directory = await getDatabasesPath();
    return openDatabase(
      p.join(directory, 'meu_oficio.sqlite'),
      version: 1,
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
      },
      // New schemas must have explicit, tested migrations.
      onUpgrade: (db, previous, next) async {
        throw StateError(
          'Migracao de banco ainda nao implementada: $previous -> $next',
        );
      },
    );
  }
}
