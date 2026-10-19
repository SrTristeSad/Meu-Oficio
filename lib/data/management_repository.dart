import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Single point of access to persisted business data.
class ManagementRepository {
  ManagementRepository(this.db);

  final Database db;


  static void _validateClient(
      String name, String email, String clientType, String photoBase64) {
    if (name.trim().isEmpty) throw ArgumentError('Informe o nome do cliente.');
    if (name.trim().length > 120) throw ArgumentError('Nome muito longo.');
    if (email.trim().isNotEmpty &&
        !RegExp(r'^[^@\\s]+@[^@\\s]+\\.[^@\\s]+
    final rows = await db.query('clients', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(ClientRecord.fromRow).toList(growable: false);
  }

  Future<List<JobRecord>> jobs() async {
    final rows = await db.rawQuery('''
      SELECT j.*, c.name AS client_name,
        COALESCE((SELECT SUM(e.amount_cents) FROM finance_entries e
          WHERE e.job_id = j.id AND e.type = 'income' AND e.is_void = 0), 0) AS paid_cents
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
    String email = '',
    String address = '',
    String clientType = 'person',
    String businessName = '',
    String document = '',
    String avatarEmoji = '👤',
    String photoBase64 = '',
  }) {
    _validateClient(name, email, clientType, photoBase64);
    return db.insert('clients', {
      'name': name.trim(),
      'phone': phone.trim(),
      'notes': notes.trim(),
      'email': email.trim(),
      'address': address.trim(),
      'client_type': clientType,
      'business_name': businessName.trim(),
      'document': document.trim(),
      'avatar_emoji': avatarEmoji,
      'photo_base64': photoBase64,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<int> addJob({
    required String title,
    required int priceCents,
    int? clientId,
    String notes = '',
    String iconEmoji = '🔧',
    String category = '',
    String materials = '',
    String location = '',
    int? scheduledAt,
  }) {
    _validateJob(title, priceCents, scheduledAt);
    return db.insert('jobs', {
      'client_id': clientId,
      'title': title.trim(),
      'price_cents': priceCents,
      'notes': notes.trim(),
      'icon_emoji': iconEmoji,
      'category': category.trim(),
      'materials': materials.trim(),
      'location': location.trim(),
      'scheduled_at': scheduledAt,
      'status': 'open',
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }


  Future<void> updateClient({
    required int id,
    required String name,
    required String phone,
    required String notes,
    String email = '',
    String address = '',
    String clientType = 'person',
    String businessName = '',
    String document = '',
    String avatarEmoji = '👤',
    String photoBase64 = '',
  }) async {
    _validateClient(name, email, clientType, photoBase64);
    await db.transaction((transaction) async {
      final existing = await transaction.query('clients',
          where: 'id = ?', whereArgs: [id], limit: 1);
      if (existing.isEmpty) throw StateError('Cliente não encontrado.');
      await transaction.update('clients', {
        'name': name.trim(),
        'phone': phone.trim(),
        'notes': notes.trim(),
        'email': email.trim(),
        'address': address.trim(),
        'client_type': clientType,
        'business_name': businessName.trim(),
        'document': document.trim(),
        'avatar_emoji': avatarEmoji,
        'photo_base64': photoBase64,
      }, where: 'id = ?', whereArgs: [id]);
      await _audit(transaction, 'update', 'client', id, existing.first);
    });
  }

  Future<void> updateJob({
    required int id,
    required String title,
    required int priceCents,
    required int? clientId,
    required String notes,
    String iconEmoji = '🔧',
    String category = '',
    String materials = '',
    String location = '',
    int? scheduledAt,
  }) async {
    _validateJob(title, priceCents, scheduledAt);
    await db.transaction((transaction) async {
      final previous = await transaction.query('jobs',
          where: 'id = ?', whereArgs: [id], limit: 1);
      if (previous.isEmpty) throw StateError('Serviço não encontrado.');
      final payments = await transaction.rawQuery('''
        SELECT COALESCE(SUM(amount_cents), 0) AS total
        FROM finance_entries
        WHERE job_id = ? AND type = 'income' AND is_void = 0
      ''', [id]);
      if (priceCents < (payments.first['total'] as int)) {
        throw StateError('O valor do serviço não pode ficar menor que o já recebido.');
      }
      if (previous.first['status'] == 'cancelled') {
        throw StateError('Reabra o serviço antes de editar.');
      }
      await transaction.update('jobs', {
        'title': title.trim(), 'price_cents': priceCents,
        'client_id': clientId, 'notes': notes.trim(),
        'icon_emoji': iconEmoji, 'category': category.trim(),
        'materials': materials.trim(), 'location': location.trim(),
        'scheduled_at': scheduledAt,
      }, where: 'id = ?', whereArgs: [id]);
      await _audit(transaction, 'update', 'job', id, previous.first);
    });
  }

  static Future<void> _audit(Transaction transaction, String action,
      String recordType, int recordId, Map<String, Object?> details) async {
    await transaction.insert('audit_events', {
      'action': action,
      'record_type': recordType,
      'record_id': recordId,
      'details': jsonEncode(details),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Correct mistakes without deleting financial history. A voided entry stays
  /// visible with its original amount and a mandatory reason.
  Future<void> voidEntry(int id, String reason) async {
    if (reason.trim().length < 5) {
      throw ArgumentError('Informe o motivo da correção (ao menos 5 caracteres).');
    }
    await db.transaction((transaction) async {
      final rows = await transaction.query('finance_entries',
          where: 'id = ?', whereArgs: [id], limit: 1);
      if (rows.isEmpty) throw StateError('Lançamento não encontrado.');
      if (rows.first['is_void'] == 1) {
        throw StateError('Este lançamento já foi estornado.');
      }
      await transaction.update('finance_entries', {
        'is_void': 1,
        'void_reason': reason.trim(),
        'voided_at': DateTime.now().millisecondsSinceEpoch,
      }, where: 'id = ?', whereArgs: [id]);
      await _audit(transaction, 'void', 'finance_entry', id, rows.first);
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
          "WHERE job_id = ? AND type = 'income' AND is_void = 0", [id],
        );
        if ((paid.first['count'] as int) > 0) {
          throw StateError(
            'O serviço tem pagamentos. Revise os recebimentos antes de cancelar.',
          );
        }
      }
      final previous = await transaction.query('jobs',
          where: 'id = ?', whereArgs: [id], limit: 1);
      if (previous.first['status'] == status) return;
      await transaction.update('jobs', {'status': status},
          where: 'id = ?', whereArgs: [id]);
      await _audit(transaction, 'status', 'job', id, previous.first);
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
        FROM finance_entries WHERE job_id = ? AND type = 'income' AND is_void = 0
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
).hasMatch(email.trim())) {
      throw ArgumentError('Informe um e-mail válido.');
    }
    if (!{'person', 'business'}.contains(clientType)) {
      throw ArgumentError('Tipo de cliente inválido.');
    }
    if (photoBase64.length > 400000) {
      throw ArgumentError('A foto do cliente é muito grande.');
    }
  }

  static void _validateJob(String title, int priceCents, int? scheduledAt) {
    if (title.trim().isEmpty) {
      throw ArgumentError('Informe o nome do serviço.');
    }
    if (title.trim().length > 120 || priceCents < 0) {
      throw ArgumentError('Nome ou valor do serviço inválido.');
    }
    if (scheduledAt != null && scheduledAt < 0) {
      throw ArgumentError('Data do serviço inválida.');
    }
  }

  Future<List<ClientRecord>> clients() async {
    final rows = await db.query('clients', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(ClientRecord.fromRow).toList(growable: false);
  }

  Future<List<JobRecord>> jobs() async {
    final rows = await db.rawQuery('''
      SELECT j.*, c.name AS client_name,
        COALESCE((SELECT SUM(e.amount_cents) FROM finance_entries e
          WHERE e.job_id = j.id AND e.type = 'income' AND e.is_void = 0), 0) AS paid_cents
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
    String email = '',
    String address = '',
    String clientType = 'person',
    String businessName = '',
    String document = '',
    String avatarEmoji = '👤',
    String photoBase64 = '',
  }) {
    _validateClient(name, email, clientType, photoBase64);
    return db.insert('clients', {
      'name': name.trim(),
      'phone': phone.trim(),
      'notes': notes.trim(),
      'email': email.trim(),
      'address': address.trim(),
      'client_type': clientType,
      'business_name': businessName.trim(),
      'document': document.trim(),
      'avatar_emoji': avatarEmoji,
      'photo_base64': photoBase64,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<int> addJob({
    required String title,
    required int priceCents,
    int? clientId,
    String notes = '',
    String iconEmoji = '🔧',
    String category = '',
    String materials = '',
    String location = '',
    int? scheduledAt,
  }) {
    _validateJob(title, priceCents, scheduledAt);
    return db.insert('jobs', {
      'client_id': clientId,
      'title': title.trim(),
      'price_cents': priceCents,
      'notes': notes.trim(),
      'icon_emoji': iconEmoji,
      'category': category.trim(),
      'materials': materials.trim(),
      'location': location.trim(),
      'scheduled_at': scheduledAt,
      'status': 'open',
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }


  Future<void> updateClient({
    required int id,
    required String name,
    required String phone,
    required String notes,
    String email = '',
    String address = '',
    String clientType = 'person',
    String businessName = '',
    String document = '',
    String avatarEmoji = '👤',
    String photoBase64 = '',
  }) async {
    _validateClient(name, email, clientType, photoBase64);
    await db.transaction((transaction) async {
      final existing = await transaction.query('clients',
          where: 'id = ?', whereArgs: [id], limit: 1);
      if (existing.isEmpty) throw StateError('Cliente não encontrado.');
      await transaction.update('clients', {
        'name': name.trim(),
        'phone': phone.trim(),
        'notes': notes.trim(),
        'email': email.trim(),
        'address': address.trim(),
        'client_type': clientType,
        'business_name': businessName.trim(),
        'document': document.trim(),
        'avatar_emoji': avatarEmoji,
        'photo_base64': photoBase64,
      }, where: 'id = ?', whereArgs: [id]);
      await _audit(transaction, 'update', 'client', id, existing.first);
    });
  }

  Future<void> updateJob({
    required int id,
    required String title,
    required int priceCents,
    required int? clientId,
    required String notes,
    String iconEmoji = '🔧',
    String category = '',
    String materials = '',
    String location = '',
    int? scheduledAt,
  }) async {
    _validateJob(title, priceCents, scheduledAt);
    await db.transaction((transaction) async {
      final previous = await transaction.query('jobs',
          where: 'id = ?', whereArgs: [id], limit: 1);
      if (previous.isEmpty) throw StateError('Serviço não encontrado.');
      final payments = await transaction.rawQuery('''
        SELECT COALESCE(SUM(amount_cents), 0) AS total
        FROM finance_entries
        WHERE job_id = ? AND type = 'income' AND is_void = 0
      ''', [id]);
      if (priceCents < (payments.first['total'] as int)) {
        throw StateError('O valor do serviço não pode ficar menor que o já recebido.');
      }
      if (previous.first['status'] == 'cancelled') {
        throw StateError('Reabra o serviço antes de editar.');
      }
      await transaction.update('jobs', {
        'title': title.trim(), 'price_cents': priceCents,
        'client_id': clientId, 'notes': notes.trim(),
        'icon_emoji': iconEmoji, 'category': category.trim(),
        'materials': materials.trim(), 'location': location.trim(),
        'scheduled_at': scheduledAt,
      }, where: 'id = ?', whereArgs: [id]);
      await _audit(transaction, 'update', 'job', id, previous.first);
    });
  }

  static Future<void> _audit(Transaction transaction, String action,
      String recordType, int recordId, Map<String, Object?> details) async {
    await transaction.insert('audit_events', {
      'action': action,
      'record_type': recordType,
      'record_id': recordId,
      'details': jsonEncode(details),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Correct mistakes without deleting financial history. A voided entry stays
  /// visible with its original amount and a mandatory reason.
  Future<void> voidEntry(int id, String reason) async {
    if (reason.trim().length < 5) {
      throw ArgumentError('Informe o motivo da correção (ao menos 5 caracteres).');
    }
    await db.transaction((transaction) async {
      final rows = await transaction.query('finance_entries',
          where: 'id = ?', whereArgs: [id], limit: 1);
      if (rows.isEmpty) throw StateError('Lançamento não encontrado.');
      if (rows.first['is_void'] == 1) {
        throw StateError('Este lançamento já foi estornado.');
      }
      await transaction.update('finance_entries', {
        'is_void': 1,
        'void_reason': reason.trim(),
        'voided_at': DateTime.now().millisecondsSinceEpoch,
      }, where: 'id = ?', whereArgs: [id]);
      await _audit(transaction, 'void', 'finance_entry', id, rows.first);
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
          "WHERE job_id = ? AND type = 'income' AND is_void = 0", [id],
        );
        if ((paid.first['count'] as int) > 0) {
          throw StateError(
            'O serviço tem pagamentos. Revise os recebimentos antes de cancelar.',
          );
        }
      }
      final previous = await transaction.query('jobs',
          where: 'id = ?', whereArgs: [id], limit: 1);
      if (previous.first['status'] == status) return;
      await transaction.update('jobs', {'status': status},
          where: 'id = ?', whereArgs: [id]);
      await _audit(transaction, 'status', 'job', id, previous.first);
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
        FROM finance_entries WHERE job_id = ? AND type = 'income' AND is_void = 0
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
