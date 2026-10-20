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
    final wrapper = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    final original = wrapper['body'] as String;
    wrapper['body'] = original.substring(0, 5) +
        (original[5] == 'A' ? 'B' : 'A') + original.substring(6);
    final tampered = utf8.encode(jsonEncode(wrapper));
    await expectLater(
        BackupService.decryptSnapshot(tampered, 'uma senha muito longa'),
        throwsA(isA<SecretBoxAuthenticationError>()));
  });

  test('recusa senha curta', () async {
    await expectLater(
        BackupService.encryptSnapshot(sample(), 'curta'), throwsArgumentError);
  });
}
