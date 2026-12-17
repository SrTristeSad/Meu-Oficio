import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app/app_controller.dart';
import 'app/design.dart';
import 'app/release_info.dart';
import 'data/app_database.dart';
import 'data/management_repository.dart';
import 'screens/shell.dart';
import 'core/privacy/device_lock.dart';
import 'screens/privacy_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  registerSupplementalLicenses();
  runApp(const MeuOficioBootstrap());
}

class MeuOficioBootstrap extends StatefulWidget {
  const MeuOficioBootstrap({super.key});

  @override
  State<MeuOficioBootstrap> createState() => _MeuOficioBootstrapState();
}

class _MeuOficioBootstrapState extends State<MeuOficioBootstrap> {
  late final Future<AppController> controller = _initialize();
  final lock = DeviceLockController(const AndroidDeviceLock());
  @override
  void initState() {
    super.initState();
    lock.initialize();
  }

  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.system);

  @override
  void dispose() {
    lock.dispose();
    themeMode.dispose();
    super.dispose();
  }

  void toggleTheme() {
    final isDark = themeMode.value == ThemeMode.dark ||
        (themeMode.value == ThemeMode.system &&
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark);
    themeMode.value = isDark ? ThemeMode.light : ThemeMode.dark;
  }

  Future<AppController> _initialize() async {
    final database = await const AppDatabase().open();
    final app = AppController(ManagementRepository(database));
    await app.refresh();
    // Plugins load on demand when the user opens the plugin manager.
    // They must not delay the first usable frame of the offline app.
    return app;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeMode,
      builder: (context, currentMode, _) => FutureBuilder<AppController>(
        future: controller,
        builder: (context, snapshot) => MaterialApp(
          builder: (context, child) => PrivacyGate(controller: lock,
              child: child ?? const SizedBox.shrink()),
          debugShowCheckedModeBanner: false,
          title: 'Meu Ofício',
          theme: OfDesign.theme(Brightness.light),
          darkTheme: OfDesign.theme(Brightness.dark),
          themeMode: currentMode,
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: switch (snapshot.connectionState) {
            ConnectionState.done when snapshot.hasData =>
              AppShell(controller: snapshot.data!, onToggleTheme: toggleTheme),
            ConnectionState.done => Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Não foi possível abrir os dados locais. '
                      'Nenhum registro foi apagado. Feche e abra novamente o aplicativo.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            _ => const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
          },
        ),
      ),
    );
  }
}
