import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:sqflite/sqflite.dart';

/// Portable encrypted backup. Reads legacy JSON and binary OFICIO2 files.
class BackupService {
  BackupService(this.db);
  final Database db;

  static const maxFileBytes = 64 * 1024 * 1024;
  static const maxRecordsPerTable = 50000;
  static const iterations = 310000;
  static const _magic = 'OFICIO2\n';
  static const _blockSize = 512 * 1024;
  static const _overhead = 12 + 16; // AES-GCM nonce and tag.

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

  /// Reads all tables within one consistent SQLite transaction.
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
    final output = BytesBuilder(copy: false)
      ..add(ascii.encode(_magic))
      ..add(salt);
    var index = 0;
    // Each frame authenticates its position. A mandatory empty final frame
    // detects truncation even when the file ends exactly at a frame boundary.
    Future<void> emit(Uint8List data) async {
      if (output.length + 4 + data.length + _overhead > maxFileBytes) {
        throw StateError('Backup acima de 64 MiB. Nenhum dado foi substituído.');
      }
      final box = await _cipher.encrypt(data, secretKey: key,
          aad: _number(index++));
      final bytes = box.concatenation();
      output..add(_number(bytes.length))..add(bytes);
    }

    final pending = BytesBuilder(copy: false);
    for (final piece in _jsonPieces(snapshot)) {
      var offset = 0;
      while (offset < piece.length) {
        final end = min(piece.length, offset + _blockSize - pending.length);
        pending.add(Uint8List.sublistView(piece, offset, end));
        offset = end;
        if (pending.length == _blockSize) await emit(pending.takeBytes());
      }
    }
    if (pending.isNotEmpty) await emit(pending.takeBytes());
    await emit(Uint8List(0));
    return output.takeBytes();
  }

  static Uint8List _number(int n) =>
      (ByteData(4)..setUint32(0, n)).buffer.asUint8List();

  // Encode one row at a time instead of allocating a second full JSON string.
  static Iterable<Uint8List> _jsonPieces(Map<String, Object?> snapshot) sync* {
    final metadata = Map.of(snapshot)..remove('tables');
    final header = jsonEncode(metadata);
    yield utf8.encode('${header.substring(0, header.length - 1)},"tables":{');
    var first = true;
    for (final entry in (snapshot['tables'] as Map).entries) {
      if (!_tables.contains(entry.key)) {
        throw const FormatException('Tabela de backup desconhecida.');
      }
      yield utf8.encode('${first ? "" : ","}${jsonEncode(entry.key)}:[');
      first = false;
      var comma = false;
      for (final row in entry.value as List) {
        if (comma) yield Uint8List.fromList([44]);
        yield utf8.encode(jsonEncode(row));
        comma = true;
      }
      yield Uint8List.fromList([93]);
    }
    yield utf8.encode('}}');
  }

  static Stream<List<int>> _clearFrames(Uint8List bytes, String password) async* {
    var offset = _magic.length + 16;
    const invalid = FormatException('Backup incompleto ou inválido.');
    if (bytes.length < offset + 4 + _overhead) throw invalid;
    final key = await _kdf.deriveKeyFromPassword(password: password,
        nonce: bytes.sublist(_magic.length, offset));
    final view = ByteData.sublistView(bytes);
    var index = 0;
    while (offset + 4 <= bytes.length) {
      final size = view.getUint32(offset);
      offset += 4;
      if (size < _overhead || size > _blockSize + _overhead ||
          offset + size > bytes.length) {
        throw invalid;
      }
      final box = SecretBox.fromConcatenation(
          Uint8List.sublistView(bytes, offset, offset + size),
          nonceLength: 12, macLength: 16);
      final clear = await _cipher.decrypt(box, secretKey: key,
          aad: _number(index++));
      offset += size;
      if (clear.isEmpty) {
        if (offset != bytes.length) throw invalid;
        return;
      }
      yield clear;
    }
    throw invalid;
  }

  static Future<Map<String, Object?>> decryptSnapshot(
      List<int> bytes, String passphrase) async {
    if (bytes.isEmpty || bytes.length > maxFileBytes) {
      throw const FormatException('Arquivo de backup inválido ou muito grande.');
    }
    if (passphrase.isEmpty) {
      throw ArgumentError('Informe a senha usada para criar o backup.');
    }
    if (bytes.first == _magic.codeUnitAt(0)) {
      if (bytes.length < _magic.length ||
          ascii.decode(bytes.sublist(0, _magic.length)) != _magic) {
        throw const FormatException('Versão de backup desconhecida.');
      }
      final input = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
      final value = await _clearFrames(input, passphrase)
          .transform(utf8.decoder).transform(json.decoder).single;
      if (value is! Map<String, dynamic>) {
        throw const FormatException('Conteúdo do backup inválido.');
      }
      _validate(value);
      return value;
    }
    if (bytes.length > 16 * 1024 * 1024) {
      throw const FormatException('Arquivo antigo ou inválido acima de 16 MiB.');
    }
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic> ||
        decoded['magic'] != 'MEU_OFICIO_BACKUP' ||
        decoded['format'] != 1 || decoded['salt'] is! String ||
        decoded['body'] is! String ||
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

    final expenseJobs = {
      for (final row in finance)
        if (row['type'] == 'expense' && row['is_void'] == 0)
          row['id']: row['job_id'],
    };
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
          (expenseId != null && (row['payer'] != 'provider' || expenseJobs[expenseId] != jobId))) {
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
        var batch = txn.batch();
        var count = 0;
        for (final row in data) {
          // Permissions are device-local. Never commit imported grants, even
          // if the process stops before the UI reloads the plugin manager.
          if (table == 'app_settings' &&
              (row['setting_key'] as String).startsWith('plugin.v1.')) {
            continue;
          }
          batch.insert(table, row);
          if (++count == (table == 'payment_proofs' ? 1 : 32)) {
            await batch.commit(noResult: true);
            batch = txn.batch();
            count = 0;
          }
        }
        if (count > 0) await batch.commit(noResult: true);
      }
    });
  }
}
