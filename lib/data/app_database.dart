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
      version: 5,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      // Index-only change, compatible with the existing v5 backup schema.
      onOpen: (db) async {
        await db.execute('CREATE INDEX IF NOT EXISTS idx_materials_expense ON job_materials(expense_entry_id)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_proofs_job_time ON payment_proofs(job_id, created_at DESC, id DESC)');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_finance_job_type ON finance_entries(job_id, type, is_void)');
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
        await _upgradeTo3(db);
        await _upgradeTo4(db);
        await _upgradeTo5(db);
      },
      onUpgrade: (db, previous, next) async {
        if (next != 5 || previous < 1 || previous > 4) {
          throw StateError('Migração não implementada: $previous -> $next');
        }
        if (previous < 2) await _upgradeTo2(db);
        if (previous < 3) await _upgradeTo3(db);
        if (previous < 4) await _upgradeTo4(db);
        await _upgradeTo5(db);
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

  /// All new fields have safe defaults so previous customer and service
  /// records remain usable after upgrading to database v3.
  static Future<void> _upgradeTo3(DatabaseExecutor db) async {
    const clientColumns = <String, String>{
      'email': "TEXT NOT NULL DEFAULT ''",
      'address': "TEXT NOT NULL DEFAULT ''",
      'client_type': "TEXT NOT NULL DEFAULT 'person'",
      'business_name': "TEXT NOT NULL DEFAULT ''",
      'document': "TEXT NOT NULL DEFAULT ''",
      'avatar_emoji': "TEXT NOT NULL DEFAULT '👤'",
      'photo_base64': "TEXT NOT NULL DEFAULT ''",
    };
    for (final entry in clientColumns.entries) {
      await db.execute('ALTER TABLE clients ADD COLUMN ${entry.key} ${entry.value}');
    }
    const jobColumns = <String, String>{
      'icon_emoji': "TEXT NOT NULL DEFAULT '🔧'",
      'category': "TEXT NOT NULL DEFAULT ''",
      'materials': "TEXT NOT NULL DEFAULT ''",
      'location': "TEXT NOT NULL DEFAULT ''",
      'scheduled_at': 'INTEGER',
    };
    for (final entry in jobColumns.entries) {
      await db.execute('ALTER TABLE jobs ADD COLUMN ${entry.key} ${entry.value}');
    }
  }

  /// New job materials, proofs and Pix settings. Nothing from v1-v3 is
  /// removed; the old free-text materials field stays available.
  static Future<void> _upgradeTo4(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE job_materials (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        job_id INTEGER NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
        name TEXT NOT NULL CHECK(length(trim(name)) > 0),
        quantity_milli INTEGER NOT NULL CHECK(quantity_milli > 0),
        unit_price_cents INTEGER NOT NULL CHECK(unit_price_cents >= 0),
        payer TEXT NOT NULL CHECK(payer IN ('client', 'provider')),
        expense_entry_id INTEGER REFERENCES finance_entries(id) ON DELETE SET NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_materials_job ON job_materials(job_id)',
    );
    await db.execute('''
      CREATE TABLE payment_proofs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        job_id INTEGER NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
        file_name TEXT NOT NULL,
        mime_type TEXT NOT NULL CHECK(mime_type IN ('image/jpeg', 'image/png', 'application/pdf')),
        content_base64 TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE app_settings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        setting_key TEXT NOT NULL UNIQUE,
        setting_value TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }
  /// Catalog entries remain independent from historical orders.
  static Future<void> _upgradeTo5(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE service_templates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        price_cents INTEGER NOT NULL CHECK(price_cents >= 0),
        notes TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'Geral',
        icon_emoji TEXT NOT NULL DEFAULT '🔧',
        materials TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE service_template_materials (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        template_id INTEGER NOT NULL REFERENCES service_templates(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        quantity_milli INTEGER NOT NULL CHECK(quantity_milli > 0),
        unit_price_cents INTEGER NOT NULL CHECK(unit_price_cents >= 0),
        payer TEXT NOT NULL CHECK(payer IN ('client', 'provider')),
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_template_materials ON service_template_materials(template_id)');
    await db.execute('ALTER TABLE jobs ADD COLUMN template_id INTEGER REFERENCES service_templates(id) ON DELETE SET NULL');
    await db.execute('CREATE INDEX idx_jobs_template ON jobs(template_id)');
  }
}
