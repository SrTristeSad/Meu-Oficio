import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/app/release_info.dart';
import 'package:meu_oficio/screens/about_page.dart';

void main() {
  test('versão, inventário e avisos adicionais correspondem à candidata', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final lock = File('pubspec.lock').readAsStringSync();
    final inventory = File('docs/DEPENDENCIAS_RC1.md').readAsStringSync();
    final extras = File('assets/licenses/third_party_extra.txt')
        .readAsStringSync();
    expect(pubspec, contains('version: $appVersion\n'));
    expect(inventory, contains(appVersion));
    expect(lock, isNot(contains('\n  printing:')));
    expect(lock, isNot(contains('\n  pdf_widget_wrapper:')));
    expect(pubspec, contains('assets/licenses/third_party_extra.txt'));
    for (final name in ['archive', 'image', 'quiver', 'dicebear_styles']) {
      expect(extras, contains('===== $name-'));
    }
    // Every hosted package and resolved version must be present in the inventory.
    final package = RegExp(
      r'^  (\w+):\n(?:(?:    [^\n]+|      [^\n]+)\n)+',
      multiLine: true,
    );
    var count = 0;
    for (final m in package.allMatches(lock)) {
      final block = m.group(0)!;
      if (!block.contains('source: hosted')) continue;
      final version = RegExp(r'    version: "?([^"\n]+)"?')
          .firstMatch(block)!
          .group(1);
      expect(inventory, contains('| ${m.group(1)} | $version |'));
      count++;
    }
    expect(count, greaterThan(100));
  });

  testWidgets('Sobre exibe versão candidata e acesso às licenças', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AboutPage()));
    expect(find.text('Versão $appVersion'), findsOneWidget);
    await tester.tap(find.text('Licenças de código aberto'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(LicensePage), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
