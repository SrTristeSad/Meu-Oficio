import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:sqflite/sqflite.dart';

/// Portable, encrypted, versioned backup of the *data supported today*.
/// Future attachments must be explicitly included in a new format version.
class BackupService {
  BackupService(this.db);
  final Database db;

  static const maxFileBytes = 16 * 1024 * 1024;
  static const maxRecordsPerTable = 50000;
  static const iterations = 310000;
  static const formatVersion = 1;

  static final _cipher = AesGcm.with256bits();
  static final _kdf = Pbkdf2.hmacSha256(iterations: iterations, bits: 256);
  static const _tables = [
    'clients',
    'jobs',
    'finance_entries',
    'audit_events',
    'job_materials',
    'payment_proofs',
    'app_settings',
    'service_templates',
    'service_template_materials',
  ];

  /// Reads all four tables within one consistent SQLite transaction.
  Future<Map<String, Object?>> snapshot() async {
    final rows = await db.transaction((txn) async {
      final values = <String, Object?>{};
      for (final name in _tables) {
        values[name] = await txn.query(name, orderBy: 'id ASC');
      }
      return values;
    }, exclusive: false);
    return {
      'schema': 5,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'tables': rows,
    };
  }

  Future<Uint8List> encryptCurrent(String passphrase) async {
    return encryptSnapshot(await snapshot(), passphrase);
  }

  /// A minimum length is enforced; users must preserve their passphrase.
  static Future<Uint8List> encryptSnapshot(
      Map<String, Object?> snapshot, String passphrase) async {
    if (passphrase.length < 12) {
      throw ArgumentError('Use uma senha de backup com pelo menos 12 caracteres.');
    }
    _validate(snapshot);
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final key = await _kdf.deriveKeyFromPassword(
        password: passphrase, nonce: salt);
    final plain = utf8.encode(jsonEncode(snapshot));
    if (plain.length > maxFileBytes - 1024) {
      throw StateError('O volume de dados excede o limite desta versão.');
    }
    final encrypted = await _cipher.encrypt(plain, secretKey: key);
    final package = {
      'magic': 'MEU_OFICIO_BACKUP',
      'format': formatVersion,
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iterations': iterations,
      'cipher': 'AES-256-GCM',
      'salt': base64Encode(salt),
      'body': base64Encode(encrypted.concatenation()),
    };
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(package)));
    if (bytes.length > maxFileBytes) {
      throw StateError('Backup muito grande para esta versão.');
    }
    return bytes;
  }

  static Future<Map<String, Object?>> decryptSnapshot(
      List<int> bytes, String passphrase) async {
    if (bytes.isEmpty || bytes.length > maxFileBytes) {
      throw const FormatException('Arquivo de backup inválido ou muito grande.');
    }
    if (passphrase.isEmpty) {
      throw ArgumentError('Informe a senha usada para criar o backup.');
    }
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic> ||
        decoded['magic'] != 'MEU_OFICIO_BACKUP' ||
        decoded['format'] != formatVersion ||
        decoded['cipher'] != 'AES-256-GCM' ||
        decoded['kdf'] != 'PBKDF2-HMAC-SHA256' ||
        decoded['iterations'] != iterations) {
      throw const FormatException('Formato ou versão de backup incompatível.');
    }
    final salt = base64Decode(decoded['salt'] as String);
    if (salt.length != 16) {
      throw const FormatException('Salt de backup inválido.');
    }
    final body = base64Decode(decoded['body'] as String);
    if (body.length < 28) {
      throw const FormatException('Conteúdo criptografado incompleto.');
    }
    final secretBox = SecretBox.fromConcatenation(body,
        nonceLength: _cipher.nonceLength,
        macLength: _cipher.macAlgorithm.macLength);
    final key = await _kdf.deriveKeyFromPassword(
        password: passphrase, nonce: salt);
    final clear = await _cipher.decrypt(secretBox, secretKey: key);
    final result = jsonDecode(utf8.decode(clear));
    if (result is! Map<String, dynamic>) {
      throw const FormatException('Conteúdo do backup inválido.');
    }
    final value = Map<String, Object?>.from(result);
    _validate(value);
    return value;
  }

  static List<Map<String, Object?>> _table(Map<String, Object?> snapshot,
      String name) {
    final tables = snapshot['tables'] as Map;
    final raw = tables[name];
    // Backups from SQLite v2/v3 predate the new v4 tables.
    if (raw == null && (
        (snapshot['schema'] as int) < 4 &&
          {'job_materials', 'payment_proofs', 'app_settings'}.contains(name) ||
        (snapshot['schema'] as int) < 5 &&
          {'service_templates', 'service_template_materials'}.contains(name))) {
      return const [];
    }
    if (raw is! List || raw.length > maxRecordsPerTable) {
      throw const FormatException('Tabela de backup inválida ou muito grande.');
    }
    return [
      for (final item in raw)
        if (item is Map)
          Map<String, Object?>.from(item)
        else
          throw const FormatException('Registro de backup inválido.'),
    ];
  }

  static void _validateTemplate(Map<String, Object?> row) {
    if (row['id'] is! int || (row['id'] as int) <= 0 ||
        row['created_at'] is! int ||
        row['title'] is! String || (row['title'] as String).trim().isEmpty ||
        row['price_cents'] is! int || (row['price_cents'] as int) < 0 ||
        row['notes'] is! String || row['category'] is! String ||
        row['icon_emoji'] is! String || row['materials'] is! String) {
      throw const FormatException('Dados de catálogo inválidos.');
    }
  }

  static void _validate(Map<String, Object?> snapshot) {
    if (!{2, 3, 4, 5}.contains(snapshot['schema']) || snapshot['tables'] is! Map) {
      throw const FormatException('Estrutura de backup incompatível.');
    }
    final clients = _table(snapshot, 'clients');
    final jobs = _table(snapshot, 'jobs');
    final finance = _table(snapshot, 'finance_entries');
    final audit = _table(snapshot, 'audit_events');
    final materials = _table(snapshot, 'job_materials');
    final proofs = _table(snapshot, 'payment_proofs');
    final settings = _table(snapshot, 'app_settings');
    final templates = _table(snapshot, 'service_templates');
    final templateMaterials = _table(snapshot, 'service_template_materials');
    final templateIds = <int>{};
    for (final row in templates) {
      _validateTemplate(row);
      if (!templateIds.add(row['id'] as int)) {
        throw const FormatException('Serviço repetido no catálogo.');
      }
    }
    final templateMaterialIds = <int>{};
    for (final row in templateMaterials) {
      final id = row['id'];
      if (id is! int || id <= 0 || !templateMaterialIds.add(id) ||
          row['created_at'] is! int || !templateIds.contains(row['template_id']) ||
          row['name'] is! String ||
          row['quantity_milli'] is! int || (row['quantity_milli'] as int) <= 0 ||
          row['unit_price_cents'] is! int || (row['unit_price_cents'] as int) < 0 ||
          !{'client', 'provider'}.contains(row['payer'])) {
        throw const FormatException('Material do catálogo inválido.');
      }
    }
    final clientIds = <int>{};
    final jobIds = <int>{};

    void checkBase(Map<String, Object?> row) {
      final id = row['id'];
      final created = row['created_at'];
      if (id is! int || id <= 0 || created is! int || created <= 0) {
        throw const FormatException('Identificador ou data inválida.');
      }
    }

    for (final row in clients) {
      checkBase(row);
      if ((snapshot['schema'] as int) >= 3 &&
          (row['email'] is! String ||
          row['address'] is! String ||
          row['client_type'] is! String ||
          row['business_name'] is! String ||
          row['document'] is! String ||
          row['avatar_emoji'] is! String ||
          row['photo_base64'] is! String ||
          (row['photo_base64'] as String).length > 400000)) {
        throw const FormatException('Dados adicionais de cliente inválidos.');
      }
      if (!clientIds.add(row['id'] as int) ||
          row['name'] is! String ||
          (row['name'] as String).trim().isEmpty ||
          row['phone'] is! String ||
          row['notes'] is! String) {
        throw const FormatException('Dados de clientes inválidos.');
      }
    }
    for (final row in jobs) {
      checkBase(row);
      if ((snapshot['schema'] as int) >= 5 &&
          row['template_id'] != null && !templateIds.contains(row['template_id'])) {
        throw const FormatException('Pedido referencia catálogo desconhecido.');
      }
      if ((snapshot['schema'] as int) >= 3 &&
          (row['icon_emoji'] is! String ||
          row['category'] is! String ||
          row['materials'] is! String ||
          row['location'] is! String ||
          (row['scheduled_at'] != null && row['scheduled_at'] is! int))) {
        throw const FormatException('Dados adicionais de serviço inválidos.');
      }
      final clientId = row['client_id'];
      if (!jobIds.add(row['id'] as int) ||
          (clientId != null && !clientIds.contains(clientId)) ||
          row['title'] is! String ||
          row['notes'] is! String ||
          row['price_cents'] is! int ||
          (row['price_cents'] as int) < 0 ||
          !{'open', 'completed', 'cancelled'}.contains(row['status'])) {
        throw const FormatException('Dados de serviços inválidos.');
      }
    }
    final financeIds = <int>{};
    for (final row in finance) {
      checkBase(row);
      final jobId = row['job_id'];
      if (!financeIds.add(row['id'] as int) ||
          (jobId != null && !jobIds.contains(jobId)) ||
          !{'income', 'expense'}.contains(row['type']) ||
          row['amount_cents'] is! int ||
          (row['amount_cents'] as int) <= 0 ||
          row['note'] is! String ||
          !{0, 1}.contains(row['is_void']) ||
          row['void_reason'] is! String ||
          (row['voided_at'] != null && row['voided_at'] is! int)) {
        throw const FormatException('Lançamentos financeiros inválidos.');
      }
    }

    final expenseIds = finance
        .map((row) => row['id'] as int).toSet();
    final materialIds = <int>{};
    for (final row in materials) {
      checkBase(row);
      final jobId = row['job_id'];
      final expenseId = row['expense_entry_id'];
      if (!materialIds.add(row['id'] as int) ||
          jobId is! int || !jobIds.contains(jobId) ||
          row['name'] is! String || (row['name'] as String).trim().isEmpty ||
          row['quantity_milli'] is! int || (row['quantity_milli'] as int) <= 0 ||
          row['unit_price_cents'] is! int ||
          (row['unit_price_cents'] as int) < 0 ||
          !{'client', 'provider'}.contains(row['payer']) ||
          (expenseId != null && !expenseIds.contains(expenseId))) {
        throw const FormatException('Lista de materiais do backup inválida.');
      }
    }
    final proofIds = <int>{};
    for (final row in proofs) {
      checkBase(row);
      final content = row['content_base64'];
      if (!proofIds.add(row['id'] as int) ||
          !jobIds.contains(row['job_id']) ||
          row['file_name'] is! String ||
          !{'image/jpeg', 'image/png', 'application/pdf'}
              .contains(row['mime_type']) ||
          content is! String || content.length > 1800000) {
        throw const FormatException('Comprovante do backup inválido.');
      }
    }
    final settingIds = <int>{};
    final keys = <String>{};
    for (final row in settings) {
      checkBase(row);
      if (!settingIds.add(row['id'] as int) ||
          row['setting_key'] is! String ||
          !keys.add(row['setting_key'] as String) ||
          row['setting_value'] is! String) {
        throw const FormatException('Configuração do backup inválida.');
      }
    }

    final auditIds = <int>{};
    for (final row in audit) {
      checkBase(row);
      if (!auditIds.add(row['id'] as int) ||
          row['action'] is! String ||
          row['record_type'] is! String ||
          row['record_id'] is! int ||
          row['details'] is! String) {
        throw const FormatException('Histórico de alterações inválido.');
      }
    }
  }

  /// Complete data replacement in a single transaction. A failure leaves the
  /// original SQLite records intact. Caller must obtain explicit confirmation.
  Future<void> restore(Map<String, Object?> snapshot) async {
    _validate(snapshot);
    await db.transaction((txn) async {
      // Delete in dependency order, insert in reverse order.
      for (final table in [
        'payment_proofs', 'job_materials', 'finance_entries', 'jobs',
        'service_template_materials', 'service_templates',
        'audit_events', 'clients', 'app_settings',
      ]) {
        await txn.delete(table);
      }
      for (final table in [
        'clients', 'service_templates', 'jobs', 'finance_entries',
        'audit_events', 'job_materials', 'payment_proofs',
        'app_settings', 'service_template_materials',
      ]) {
        final data = _table(snapshot, table);
        final batch = txn.batch();
        for (final row in data) {
          batch.insert(table, row);
        }
        await batch.commit(noResult: true);
      }
    });
  }
}
