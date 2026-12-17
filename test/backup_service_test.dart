import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:cryptography/cryptography.dart';
import 'package:meu_oficio/core/backup/backup_service.dart';

void main() {
  Map<String, Object?> sample() => {
        'schema': 2,
        'created_at': '2026-10-19T00:00:00Z',
        'tables': <String, Object?>{
          'clients': <Map<String, Object?>>[
            {
              'id': 1, 'name': 'Cliente', 'phone': '',
              'notes': '', 'created_at': 100,
            }
          ],
          'jobs': <Map<String, Object?>>[
            {
              'id': 1, 'client_id': 1, 'title': 'Serviço',
              'price_cents': 12345, 'status': 'open',
              'notes': '', 'created_at': 100,
            }
          ],
          'finance_entries': <Map<String, Object?>>[],
          'audit_events': <Map<String, Object?>>[],
        },
      };

  test('criptografia AES-GCM permite restaurar com senha correta', () async {
    const passphrase = 'senha de teste muito longa';
    final bytes = await BackupService.encryptSnapshot(sample(), passphrase);
    final restored = await BackupService.decryptSnapshot(bytes, passphrase);
    final tables = restored['tables'] as Map;
    expect((tables['clients'] as List).length, 1);
  });

  test('senha errada ou arquivo adulterado nunca fornece dados', () async {
    final bytes = await BackupService.encryptSnapshot(
        sample(), 'uma senha muito longa');
    await expectLater(
        BackupService.decryptSnapshot(bytes, 'outra senha bem longa'),
        throwsA(isA<SecretBoxAuthenticationError>()));
    final tampered = bytes.sublist(0);
    tampered[40] ^= 1;
    await expectLater(
        BackupService.decryptSnapshot(tampered, 'uma senha muito longa'),
        throwsA(isA<SecretBoxAuthenticationError>()));
  });

  test('lê o formato JSON v1 produzido antes do OFICIO2', () async {
    final legacy = utf8.encode(jsonEncode({
      'magic': 'MEU_OFICIO_BACKUP', 'format': 1,
      'cipher': 'AES-256-GCM', 'iterations': 310000,
      'kdf': 'PBKDF2-HMAC-SHA256', 'salt': 'AAECAwQFBgcICQoLDA0ODw==',
      'body': 'AAECAwQFBgcICQoLnt3RBm2WdshHybgRpXxbhTgcvqS/oxIyfchJzfD0guL4dyPWhoTX7f9wZ/jni08r8Uj2LElcRBRIJneSKeQMEQvZ9fqisePKACblfa0OS4yPCp5J1g5glN/AAOpN/VpjBs8zixtMQ645mKSq2q1+mUXy2KK/xvMTuMHQLKY0k3cmY8uSgIBqz5xjuhqhDB4Po50e9fM=',
    }));
    final old = await BackupService.decryptSnapshot(legacy, 'senha-antiga-123');
    expect(old['schema'], 2);
  });

  test('recusa remoção do bloco final e conteúdo extra', () async {
    const password = 'uma senha muito longa';
    final bytes = await BackupService.encryptSnapshot(sample(), password);
    for (final bad in [bytes.sublist(0, bytes.length - 32), [...bytes, 1]]) {
      await expectLater(BackupService.decryptSnapshot(bad, password),
          throwsFormatException);
    }
  });

  test('recusa senha curta', () async {
    await expectLater(
        BackupService.encryptSnapshot(sample(), 'curta'), throwsArgumentError);
  });
}
