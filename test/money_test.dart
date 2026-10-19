import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/core/utils/money.dart';

void main() {
  test('parseia valores brasileiros sem floats', () {
    expect(Money.parseCents('150'), 15000);
    expect(Money.parseCents('150,5'), 15050);
    expect(Money.parseCents('1.250,90'), 125090);
    expect(Money.parseCents('R\$ 12,50'), 1250);
  });

  test('recusa entradas ambiguas', () {
    expect(Money.parseCents('12.5'), null);
    expect(Money.parseCents('-10'), null);
    expect(Money.parseCents('100,999'), null);
    expect(Money.parseCents(''), null);
  });
}
