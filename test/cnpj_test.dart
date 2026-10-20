import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/core/utils/cnpj.dart';

void main() {
  test('CNPJ numérico tradicional válido', () {
    expect(Cnpj.isValid('04.252.011/0001-10'), isTrue);
  });

  test('CNPJ alfanumérico emitido pela Receita Federal em 2026', () {
    expect(Cnpj.isValid('00.000.000/E08G-12'), isTrue);
    expect(Cnpj.normalize('00.000.000/e08g-12'), '00000000E08G12');
  });

  test('recusa valores inválidos sem confundir CNPJ com CPF', () {
    expect(Cnpj.isValid(''), isFalse);
    expect(Cnpj.isValid('123.456.789-09'), isFalse);
    expect(Cnpj.isValid('00.000.000/E08G-11'), isFalse);
    expect(Cnpj.isValid('00.000.000/0000-00'), isFalse);
  });
}
