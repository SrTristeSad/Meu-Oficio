import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'models.dart';
import '../core/utils/cnpj.dart';

/// Centralized persistence and validation. Extension modules do not
/// access the SQLite database directly.
class ManagementRepository {
  ManagementRepository(this.db);

  final Database db;

  static void _validateClient(
      String name, String email, String clientType, String photoBase64, String document) {
    if (name.trim().isEmpty) throw ArgumentError('Informe o nome do cliente.');
    if (name.trim().length > 120) throw ArgumentError('Nome muito longo.');
    final trimmedEmail = email.trim();
    if (trimmedEmail.isNotEmpty &&
        (!trimmedEmail.contains('@') ||
        !trimmedEmail.split('@').last.contains('.'))) {
      throw ArgumentError('Informe um e-mail válido.');
    }
    if (!{'person', 'business'}.contains(clientType)) {
      throw ArgumentError('Tipo de cliente inválido.');
    }
    if (photoBase64.length > 400000) {
      throw ArgumentError('A foto do cliente é muito grande.');
    }
    if (clientType == 'person' && document.trim().isNotEmpty) {
      throw ArgumentError('O cadastro pessoal não solicita documento.');
    }
    if (clientType == 'business' && document.trim().isNotEmpty &&
        !Cnpj.isValid(document)) {
      throw ArgumentError('Informe um CNPJ válido.');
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
    final materials = await db.query('job_materials',
        orderBy: 'id ASC');
    final byJob = <int, List<JobMaterial>>{};
    for (final row in materials) {
      (byJob[row['job_id'] as int] ??= []).add(
          JobMaterial.fromRow(row));
    }
    final rows = await db.rawQuery('''
      SELECT j.*, c.name AS client_name,
        COALESCE((SELECT SUM(e.amount_cents) FROM finance_entries e
          WHERE e.job_id = j.id AND e.type = 'income' AND e.is_void = 0), 0) AS paid_cents,
        COALESCE((SELECT SUM(e.amount_cents) FROM finance_entries e
          WHERE e.job_id = j.id AND e.type = 'expense' AND e.is_void = 0
          AND NOT EXISTS (SELECT 1 FROM job_materials m
            WHERE m.expense_entry_id = e.id)), 0) AS extra_expenses_cents
      FROM jobs j
      LEFT JOIN clients c ON c.id = j.client_id
      ORDER BY j.created_at DESC
    ''');
    return rows.map((row) => JobRecord.fromRow(
      row, List.unmodifiable(byJob[row['id'] as int] ?? const <JobMaterial>[]),
    )).toList(growable: false);
  }


  Future<List<ServiceTemplate>> serviceTemplates() async {
    final rows = await db.query('service_templates',
        orderBy: 'title COLLATE NOCASE ASC');
    final materialRows = await db.query('service_template_materials', orderBy: 'id ASC');
    final byTemplate = <int, List<JobMaterial>>{};
    for (final row in materialRows) {
      (byTemplate[row['template_id'] as int] ??= []).add(JobMaterial.fromRow(row));
    }
    return rows.map((row) => ServiceTemplate.fromRow(row,
      List.unmodifiable(byTemplate[row['id'] as int] ?? const <JobMaterial>[]),
    )).toList(growable: false);
  }

  Future<void> saveServiceTemplate({
    int? id, required String title, required int priceCents,
    required String notes, required String category,
    required String iconEmoji, required String materials,
    required List<JobMaterial> materialItems,
  }) async {
    _validateJob(title, priceCents, null);
    _validateMaterials(materialItems);
    await db.transaction((txn) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final record = <String, Object?>{
        'title': title.trim(), 'price_cents': priceCents,
        'notes': notes.trim(), 'category': category.trim(),
        'icon_emoji': iconEmoji, 'materials': materials.trim(),
      };
      int templateId;
      if (id == null) {
        templateId = await txn.insert('service_templates', {
          ...record, 'created_at': now,
        });
      } else {
        final count = await txn.update('service_templates', record,
            where: 'id = ?', whereArgs: [id]);
        if (count == 0) throw StateError('Serviço do catálogo não encontrado.');
        templateId = id;
        await txn.delete('service_template_materials',
            where: 'template_id = ?', whereArgs: [id]);
      }
      for (final item in materialItems) {
        await txn.insert('service_template_materials', {
          'template_id': templateId, 'name': item.name.trim(),
          'quantity_milli': item.quantityMilli,
          'unit_price_cents': item.unitPriceCents,
          'payer': item.payer, 'created_at': now,
        });
      }
    });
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
    _validateClient(name, email, clientType, photoBase64, document);
    return db.insert('clients', {
      'name': name.trim(),
      'phone': phone.trim(),
      'notes': notes.trim(),
      'email': email.trim(),
      'address': address.trim(),
      'client_type': clientType,
      'business_name': businessName.trim(),
      'document': clientType == 'business' ? Cnpj.normalize(document) : '',
      'avatar_emoji': avatarEmoji,
      'photo_base64': photoBase64,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<int> addJob({
    required String title,
    required int priceCents,
    int? clientId,
    int? templateId,
    String notes = '',
    String iconEmoji = '🔧',
    String category = '',
    String materials = '',
    String location = '',
    int? scheduledAt,
    List<JobMaterial> materialItems = const [],
  }) async {
    _validateJob(title, priceCents, scheduledAt);
    _validateMaterials(materialItems);
    return db.transaction((txn) async {
      final id = await txn.insert('jobs', {
      'client_id': clientId,
      'template_id': templateId,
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
      await _replaceMaterials(txn, id, materialItems);
      return id;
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
    _validateClient(name, email, clientType, photoBase64, document);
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
        'document': clientType == 'business' ? Cnpj.normalize(document) : '',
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
    List<JobMaterial>? materialItems,
  }) async {
    _validateJob(title, priceCents, scheduledAt);
    if (materialItems != null) _validateMaterials(materialItems);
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
      if (materialItems != null) {
        await _replaceMaterials(transaction, id, materialItems);
      }
      await _audit(transaction, 'update', 'job', id, previous.first);
    });
  }

  static Future<void> _audit(Transaction transaction, String action,
      String recordType, int recordId, Map<String, Object?> details) async {
    await transaction.insert('audit_events', {
      'action': action,
      'record_type': recordType,
      'record_id': recordId,
      'details': jsonEncode(Map<String, Object?>.from(details)..remove('photo_base64')),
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
      await transaction.update('job_materials', {'expense_entry_id': null},
          where: 'expense_entry_id = ?', whereArgs: [id]);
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
    int? jobId,
  }) async {
    if (jobId != null && type != 'expense') {
      throw ArgumentError('Para receber de um cliente, use o botão Receber do pedido.');
    }
    if (jobId != null) {
      final existing = await db.query('jobs', columns: ['id'],
          where: 'id = ?', whereArgs: [jobId], limit: 1);
      if (existing.isEmpty) throw StateError('Pedido não encontrado.');
    }
    if (type != 'income' && type != 'expense') {
      throw ArgumentError('Tipo de lançamento inválido.');
    }
    if (amountCents <= 0) throw ArgumentError('O valor deve ser positivo.');
    return db.insert('finance_entries', {
      'job_id': jobId,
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

  static void _validateMaterials(List<JobMaterial> items) {
    if (items.length > 150) {
      throw ArgumentError('Um serviço aceita até 150 itens.');
    }
    for (final item in items) {
      if (item.name.trim().isEmpty || item.name.length > 100 ||
          item.quantityMilli <= 0 || item.quantityMilli > 100000000 ||
          item.unitPriceCents < 0 || item.unitPriceCents > 1000000000 ||
          !{'client', 'provider'}.contains(item.payer)) {
        throw ArgumentError('Peça, quantidade, custo ou pagador inválido.');
      }
    }
  }

  /// Purchased material rows cannot be changed or removed silently.
  /// Deleting unpurchased rows and reinserting their new order happens in
  /// one transaction with the job edit.
  static Future<void> _replaceMaterials(
      Transaction txn, int jobId, List<JobMaterial> items) async {
    final previous = await txn.query('job_materials',
        where: 'job_id = ?', whereArgs: [jobId]);
    final locked = previous
        .where((e) => e['expense_entry_id'] != null).toList();
    final retained = <int>{};
    for (final item in items) {
      if (item.id == null) continue;
      final found = previous.where((e) => e['id'] == item.id);
      if (found.isEmpty) {
        throw StateError('A lista mudou. Abra novamente o serviço.');
      }
      final old = found.first;
      if (old['expense_entry_id'] != null) {
        if (old['name'] != item.name.trim() ||
            old['quantity_milli'] != item.quantityMilli ||
            old['unit_price_cents'] != item.unitPriceCents ||
            old['payer'] != item.payer) {
          throw StateError('Estorne a despesa antes de alterar uma peça já paga.');
        }
        retained.add(item.id!);
      }
    }
    for (final row in locked) {
      if (!retained.contains(row['id'])) {
        throw StateError('Estorne a despesa antes de retirar uma peça já paga.');
      }
    }
    await txn.delete('job_materials',
        where: 'job_id = ? AND expense_entry_id IS NULL', whereArgs: [jobId]);
    for (final item in items) {
      if (item.id != null && retained.contains(item.id)) continue;
      final row = item.toRow(jobId)..remove('expense_entry_id');
      await txn.insert('job_materials', row);
    }
  }

  /// Logs cash outflow only on explicit user confirmation; projected cost
  /// is never silently counted as money spent. Idempotent for paid items.
  Future<int> recordProviderMaterialOutflow(int jobId) async {
    return db.transaction((txn) async {
      final job = await txn.query('jobs',
          where: 'id = ?', whereArgs: [jobId], limit: 1);
      if (job.isEmpty) throw StateError('Serviço não encontrado.');
      if (job.single['status'] == 'cancelled') {
        throw StateError('Reabra o serviço antes de registrar a compra.');
      }
      final rows = await txn.query('job_materials',
        where: "job_id = ? AND payer = 'provider' AND expense_entry_id IS NULL",
        whereArgs: [jobId],
      );
      final total = rows.fold<int>(0, (sum, row) =>
        sum + ((row['quantity_milli'] as int) *
            (row['unit_price_cents'] as int) + 500) ~/ 1000);
      if (total <= 0) {
        throw StateError('Não há peças pagas pelo prestador pendentes.');
      }
      final expenseId = await txn.insert('finance_entries', {
        'job_id': jobId, 'type': 'expense',
        'amount_cents': total,
        'note': 'Peças do serviço: ${job.single['title']}',
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      for (final row in rows) {
        await txn.update('job_materials',
          {'expense_entry_id': expenseId},
          where: 'id = ? AND expense_entry_id IS NULL',
          whereArgs: [row['id']],
        );
      }
      await _audit(txn, 'materials_outflow', 'job', jobId,
          {'expense_id': expenseId, 'total_cents': total});
      return total;
    });
  }

  /// Read profile and document settings in one SQLite query.
  /// Each caller receives an independent immutable snapshot.
  Future<Map<String, String>> settingsSnapshot() async {
    final rows = await db.query('app_settings',
        columns: ['setting_key', 'setting_value'],
        where: "setting_key NOT LIKE 'plugin.%'");
    return Map<String, String>.unmodifiable({
      for (final row in rows)
        row['setting_key'] as String: row['setting_value'] as String,
    });
  }

  /// Loads plugin package records without exposing the database to plugins.
  Future<Map<String, String>> pluginPackages() async {
    final rows = await db.query('app_settings',
        columns: ['setting_key', 'setting_value'],
        where: 'setting_key LIKE ?', whereArgs: ['plugin.package.v1.%']);
    return Map<String, String>.unmodifiable({
      for (final row in rows)
        row['setting_key'] as String: row['setting_value'] as String,
    });
  }

  Future<String> getSetting(String key) async {
    final rows = await db.query('app_settings', columns: ['setting_value'],
      where: 'setting_key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? '' : rows.first['setting_value'] as String;
  }

  static const _allowedSettings = <String>{
    'pix_key', 'pix_name', 'pix_city', 'owner_avatar', 'owner_name',
    'owner_profession', 'owner_business', 'owner_cnpj', 'owner_phone',
    'owner_city', 'owner_photo_base64', 'owner_onboarded', 'custom_categories',
     'document_brand', 'document_footer', 'document_color',
  };

  Future<void> setSetting(String key, String value) =>
      setSettings(<String, String>{key: value});

  /// Profile fields are persisted together; a failed write rolls all of them back.
  /// All settings are written atomically, including plugin grants.
  Future<void> setSettings(Map<String, String> values) async {
    final pluginKey = RegExp(r'^plugin\.v1\.[a-z0-9_.-]{1,80}$');
    final packageKey = RegExp(r'^plugin\.package\.v1\.[a-z0-9_.-]{1,80}$');
    if (values.keys.any((key) =>
        !_allowedSettings.contains(key) && !pluginKey.hasMatch(key) &&
        !packageKey.hasMatch(key))) {
      throw ArgumentError('Configuração inválida.');
    }
    await db.transaction((txn) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final setting in values.entries) {
        await txn.insert('app_settings', {
          'setting_key': setting.key,
          'setting_value': setting.value.trim(),
          'created_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<PaymentProof>> proofsForJob(int jobId) async {
    final rows = await db.query('payment_proofs', where: 'job_id = ?',
        whereArgs: [jobId], orderBy: 'created_at DESC');
    return rows.map(PaymentProof.fromRow).toList(growable: false);
  }

  Future<void> addProof({
    required int jobId, required String filename,
    required String mimeType, required String base64Content,
  }) async {
    if (!{'image/png', 'image/jpeg', 'application/pdf'}.contains(mimeType) ||
        base64Content.length > 1800000 || base64Content.isEmpty) {
      throw ArgumentError('Arquivo inválido ou acima de 1,3 MB.');
    }
    await db.insert('payment_proofs', {
      'job_id': jobId,
      'file_name': filename,
      'mime_type': mimeType,
      'content_base64': base64Content,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deleteProof(int id) async {
    await db.delete('payment_proofs', where: 'id = ?', whereArgs: [id]);
  }
}
);
    final packageKey = RegExp(r'^plugin\.package\.v1\.[a-z0-9_.-]{1,80}
    if (values.keys.any((key) =>
        !_allowedSettings.contains(key) && !pluginKey.hasMatch(key))) {
      throw ArgumentError('Configuração inválida.');
    }
    await db.transaction((txn) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final setting in values.entries) {
        await txn.insert('app_settings', {
          'setting_key': setting.key,
          'setting_value': setting.value.trim(),
          'created_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<PaymentProof>> proofsForJob(int jobId) async {
    final rows = await db.query('payment_proofs', where: 'job_id = ?',
        whereArgs: [jobId], orderBy: 'created_at DESC');
    return rows.map(PaymentProof.fromRow).toList(growable: false);
  }

  Future<void> addProof({
    required int jobId, required String filename,
    required String mimeType, required String base64Content,
  }) async {
    if (!{'image/png', 'image/jpeg', 'application/pdf'}.contains(mimeType) ||
        base64Content.length > 1800000 || base64Content.isEmpty) {
      throw ArgumentError('Arquivo inválido ou acima de 1,3 MB.');
    }
    await db.insert('payment_proofs', {
      'job_id': jobId,
      'file_name': filename,
      'mime_type': mimeType,
      'content_base64': base64Content,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deleteProof(int id) async {
    await db.delete('payment_proofs', where: 'id = ?', whereArgs: [id]);
  }
}
);
    if (values.keys.any((key) =>
        !_allowedSettings.contains(key) && !pluginKey.hasMatch(key))) {
      throw ArgumentError('Configuração inválida.');
    }
    await db.transaction((txn) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final setting in values.entries) {
        await txn.insert('app_settings', {
          'setting_key': setting.key,
          'setting_value': setting.value.trim(),
          'created_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<PaymentProof>> proofsForJob(int jobId) async {
    final rows = await db.query('payment_proofs', where: 'job_id = ?',
        whereArgs: [jobId], orderBy: 'created_at DESC');
    return rows.map(PaymentProof.fromRow).toList(growable: false);
  }

  Future<void> addProof({
    required int jobId, required String filename,
    required String mimeType, required String base64Content,
  }) async {
    if (!{'image/png', 'image/jpeg', 'application/pdf'}.contains(mimeType) ||
        base64Content.length > 1800000 || base64Content.isEmpty) {
      throw ArgumentError('Arquivo inválido ou acima de 1,3 MB.');
    }
    await db.insert('payment_proofs', {
      'job_id': jobId,
      'file_name': filename,
      'mime_type': mimeType,
      'content_base64': base64Content,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deleteProof(int id) async {
    await db.delete('payment_proofs', where: 'id = ?', whereArgs: [id]);
  }
}
