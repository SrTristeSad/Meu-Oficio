import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Single point of access to persisted business data.
class ManagementRepository {
  ManagementRepository(this.db);

  final Database db;

  Future<List<ClientRecord>> clients() async {
    final rows = await db.query('clients', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(ClientRecord.fromRow).toList(growable: false);
  }

  Future<List<JobRecord>> jobs() async {
    final rows = await db.rawQuery('''
      SELECT j.*, c.name AS client_name,
        COALESCE((SELECT SUM(e.amount_cents) FROM finance_entries e
          WHERE e.job_id = j.id AND e.type = 'income'), 0) AS paid_cents
      FROM jobs j
      LEFT JOIN clients c ON c.id = j.client_id
      ORDER BY j.created_at DESC
    ''');
    return rows.map(JobRecord.fromRow).toList(growable: false);
  }

  Future<List<FinanceEntry>> entries() async {
    final rows =
        await db.query('finance_entries', orderBy: 'created_at DESC, id DESC');
    return rows.map(FinanceEntry.fromRow).toList(growable: false);
  }

  Future<int> addClient({
    required String name,
    String phone = '',
    String notes = '',
  }) {
    if (name.trim().isEmpty) throw ArgumentError('Informe o nome do cliente.');
    return db.insert('clients', {
      'name': name.trim(),
      'phone': phone.trim(),
      'notes': notes.trim(),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<int> addJob({
    required String title,
    required int priceCents,
    int? clientId,
    String notes = '',
  }) {
    if (title.trim().isEmpty) throw ArgumentError('Informe o serviço.');
    if (priceCents < 0) throw ArgumentError('Valor inválido.');
    return db.insert('jobs', {
      'client_id': clientId,
      'title': title.trim(),
      'price_cents': priceCents,
      'notes': notes.trim(),
      'status': 'open',
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> updateJobStatus(int id, String status) async {
    if (!{'open', 'completed', 'cancelled'}.contains(status)) {
      throw ArgumentError('Situação inválida.');
    }
    await db.transaction((transaction) async {
      final job = await transaction.query(
        'jobs', columns: ['id'], where: 'id = ?', whereArgs: [id], limit: 1,
      );
      if (job.isEmpty) throw StateError('Serviço não encontrado.');
      if (status == 'cancelled') {
        final paid = await transaction.rawQuery(
          "SELECT COUNT(*) AS count FROM finance_entries "
          "WHERE job_id = ? AND type = 'income'", [id],
        );
        if ((paid.first['count'] as int) > 0) {
          throw StateError(
            'O serviço tem pagamentos. Revise os recebimentos antes de cancelar.',
          );
        }
      }
      await transaction.update('jobs', {'status': status},
          where: 'id = ?', whereArgs: [id]);
    });
  }

  /// Records money that was actually received or spent.
  /// Never treat a screenshot/comprovante as bank confirmation.
  Future<int> addEntry({
    required String type,
    required int amountCents,
    required String note,
  }) {
    if (type != 'income' && type != 'expense') {
      throw ArgumentError('Tipo de lançamento inválido.');
    }
    if (amountCents <= 0) throw ArgumentError('O valor deve ser positivo.');
    return db.insert('finance_entries', {
      'type': type,
      'amount_cents': amountCents,
      'note': note.trim(),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Payment recording is atomic, and cannot exceed the job's open amount.
  Future<int> registerJobPayment({
    required int jobId,
    required int amountCents,
  }) async {
    if (amountCents <= 0) throw ArgumentError('O valor deve ser positivo.');
    return db.transaction((transaction) async {
      final rows = await transaction.query(
        'jobs',
        columns: ['price_cents', 'status', 'title'],
        where: 'id = ?',
        whereArgs: [jobId],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Serviço não encontrado.');
      if (rows.first['status'] == 'cancelled') {
        throw StateError('Um serviço cancelado não pode receber pagamento.');
      }
      final paid = await transaction.rawQuery('''
        SELECT COALESCE(SUM(amount_cents), 0) AS amount
        FROM finance_entries WHERE job_id = ? AND type = 'income'
      ''', [jobId]);
      final balance =
          (rows.first['price_cents'] as int) - (paid.first['amount'] as int);
      if (amountCents > balance) {
        throw StateError('Pagamento maior do que o saldo em aberto.');
      }
      return transaction.insert('finance_entries', {
        'job_id': jobId,
        'type': 'income',
        'amount_cents': amountCents,
        'note': 'Pagamento: ${rows.first['title']}',
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    });
  }
}
