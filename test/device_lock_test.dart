import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/core/privacy/device_lock.dart';
import 'package:meu_oficio/screens/privacy_gate.dart';
import 'package:meu_oficio/screens/privacy_page.dart';

class FakeDeviceLock implements DeviceLockPlatform {
  @override
  bool supported = true;
  bool enabled = false;
  bool secure = true;
  bool approve = true;
  bool statusFails = false;
  int authCalls = 0;
  int configureCalls = 0;
  Completer<bool>? pending;

  @override
  Future<DeviceLockStatus> status() async {
    if (statusFails) throw StateError('Unavailable');
    return DeviceLockStatus(enabled: enabled, secure: secure);
  }

  @override
  Future<bool> authenticate() async {
    authCalls++;
    if (!secure) throw PlatformException(code: 'NO_DEVICE_LOCK');
    return pending == null ? approve : await pending!.future;
  }

  @override
  Future<bool> setEnabled(bool value) async {
    configureCalls++;
    if (!secure) throw PlatformException(code: 'NO_DEVICE_LOCK');
    if (approve) enabled = value;
    return approve;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bloqueio desligado por padrão e confirmação para alterar', () async {
    final platform = FakeDeviceLock();
    final lock = DeviceLockController(platform);
    addTearDown(lock.dispose);
    expect(lock.covered, isTrue);
    await lock.initialize();
    expect(lock.covered, isFalse);
    platform.approve = false;
    expect(await lock.configure(true), isFalse);
    expect(lock.enabled, isFalse);
    platform.approve = true;
    expect(await lock.configure(true), isTrue);
    expect(platform.enabled, isTrue);
    lock.lifecycleChanged(AppLifecycleState.hidden);
    lock.lifecycleChanged(AppLifecycleState.resumed);
    expect(lock.covered, isTrue);
    expect(await lock.configure(false), isFalse);
    expect(platform.configureCalls, 2);
    expect(await lock.unlock(), isTrue);
    platform.approve = false;
    expect(await lock.configure(false), isFalse);
    expect(platform.enabled, isTrue);
    expect(lock.covered, isTrue);
  });

  test(
    'inicialização falha fechada, senha ausente e cancelamento preservam proteção',
    () async {
      final platform =
          FakeDeviceLock()
            ..enabled = true
            ..statusFails = true;
      final lock = DeviceLockController(platform);
      addTearDown(lock.dispose);
      await lock.initialize();
      expect(lock.ready, isFalse);
      expect(lock.covered, isTrue);
      platform.statusFails = false;
      platform.secure = false;
      await lock.initialize();
      expect(lock.ready, isTrue);
      expect(lock.locked, isTrue);
      expect(await lock.unlock(), isFalse);
      expect(lock.covered, isTrue);
      platform.secure = true;
      platform.approve = false;
      expect(await lock.unlock(), isFalse);
      expect(lock.covered, isTrue);
      platform.approve = true;
      expect(await lock.unlock(), isTrue);
      expect(lock.covered, isFalse);
    },
  );

  test(
    'autenticação não dispara duplicada e não entra em ciclo ao retornar',
    () async {
      final platform = FakeDeviceLock()..enabled = true;
      final lock = DeviceLockController(platform);
      addTearDown(lock.dispose);
      await lock.initialize();
      final pending = platform.pending = Completer<bool>();
      final first = lock.unlock();
      expect(await lock.unlock(), isFalse);
      lock.lifecycleChanged(AppLifecycleState.paused);
      expect(lock.covered, isTrue);
      pending.complete(true);
      expect(await first, isTrue);
      expect(lock.covered, isTrue);
      lock.lifecycleChanged(AppLifecycleState.resumed);
      expect(lock.covered, isFalse);
      expect(platform.authCalls, 1);
      lock.lifecycleChanged(AppLifecycleState.paused);
      lock.lifecycleChanged(AppLifecycleState.resumed);
      expect(lock.locked, isTrue);
    },
  );

  testWidgets('protege diálogos e rotas já abertas, preservando o estado', (
    tester,
  ) async {
    final platform = FakeDeviceLock()..enabled = true;
    final lock = DeviceLockController(platform);
    await lock.initialize();
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => PrivacyGate(controller: lock, child: child!),
        home: Scaffold(
          body: Builder(
            builder:
                (context) => TextButton(
                  onPressed:
                      () => showDialog<void>(
                        context: context,
                        builder:
                            (_) => const AlertDialog(
                              content: Text('Documento privado'),
                            ),
                      ),
                  child: const Text('Abrir documento'),
                ),
          ),
        ),
      ),
    );
    expect(find.text('Abrir documento'), findsNothing);
    await tester.tap(find.text('Desbloquear'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir documento'));
    await tester.pumpAndSettle();
    expect(find.text('Documento privado'), findsOneWidget);
    lock.lifecycleChanged(AppLifecycleState.paused);
    lock.lifecycleChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Documento privado'), findsNothing);
    expect(find.text('Meu Ofício bloqueado'), findsOneWidget);
    await tester.tap(find.text('Desbloquear'));
    await tester.pumpAndSettle();
    expect(find.text('Documento privado'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    lock.dispose();
  });

  testWidgets(
    'tela de privacidade ativa a proteção em Android e explica os dados',
    (tester) async {
      final platform = FakeDeviceLock();
      final lock = DeviceLockController(platform);
      await lock.initialize();
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => PrivacyGate(controller: lock, child: child!),
          home: const PrivacyPage(),
        ),
      );
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(platform.enabled, isTrue);
      expect(find.text('Bloquear agora'), findsOneWidget);
      await tester.tap(find.text('Bloquear agora'));
      await tester.pumpAndSettle();
      expect(find.text('Meu Ofício bloqueado'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      lock.dispose();
    },
  );

  test(
    'Android exclui dados internos de backup e transferência automática',
    () {
      const root = 'android/app/src/main';
      final manifest = File('$root/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:allowBackup="false"'));
      expect(manifest, contains('@xml/oficio_backup_rules'));
      expect(manifest, contains('@xml/oficio_data_extraction_rules'));
      final legacy =
          File('$root/res/xml/oficio_backup_rules.xml').readAsStringSync();
      final current =
          File(
            '$root/res/xml/oficio_data_extraction_rules.xml',
          ).readAsStringSync();
      for (final domain in [
        'root',
        'file',
        'database',
        'sharedpref',
        'external',
      ]) {
        final rule = '<exclude domain="$domain" path="." />';
        expect(legacy, contains(rule));
        expect(current.split('<device-transfer>').first, contains(rule));
        expect(current.split('<device-transfer>').last, contains(rule));
      }
    },
  );
}
