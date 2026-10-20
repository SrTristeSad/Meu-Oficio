import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/core/pix/pix_payload.dart';

void main() {
  test('BR Code estático contém chave, valor e CRC', () {
    final data = PixPayload.generate(
      key: 'recebedor@example.com',
      merchantName: 'João da Silva',
      city: 'São Paulo',
      amountCents: 1299,
    );
    expect(data, startsWith('000201010211'));
    expect(data, contains('br.gov.bcb.pix'));
    expect(data, contains('recebedor@example.com'));
    expect(data, contains('540512.99'));
    expect(data, contains('JOAO DA SILVA'));
    expect(data, contains('SAO PAULO'));
    expect(RegExp(r'6304[0-9A-F]{4}$').hasMatch(data), isTrue);
  });

  test('não registra CPF como chave Pix', () {
    expect(PixPayload.isValidKey('12345678909'), isFalse);
    // CNPJ com pontuação é aceito na entrada e normalizado no BR Code.
    expect(PixPayload.isValidKey('04.252.011/0001-10'), isTrue);
    expect(PixPayload.isValidKey('04.252.011/0001-11'), isFalse);
    expect(PixPayload.isValidKey('04252011000110'), isTrue);
    expect(PixPayload.isValidKey('00000000E08G12'), isTrue);
  });

  test('não cria código com chave ou valor Pix inválido', () {
    expect(() => PixPayload.generate(
      key: 'nao-e-pix', merchantName: 'Loja', city: 'Recife',
    ), throwsArgumentError);
    expect(() => PixPayload.generate(
      key: 'a@example.com', merchantName: 'Loja', city: 'Recife',
      amountCents: 0,
    ), throwsArgumentError);
  });

  test('CNPJ formatado vira chave Pix canônica no código', () {
    final data = PixPayload.generate(
      key: '04.252.011/0001-10',
      merchantName: 'Ofício',
      city: 'Salvador',
    );
    expect(data, contains('04252011000110'));
    expect(data, isNot(contains('04.252.011/0001-10')));
  });

  test('cobrança sem valor é aceita', () {
    final data = PixPayload.generate(
      key: '+5511999999999', merchantName: 'Oficina',
      city: 'Fortaleza',
    );
    expect(data, isNot(contains('540')));
    expect(data, contains('BR'));
  });
}
