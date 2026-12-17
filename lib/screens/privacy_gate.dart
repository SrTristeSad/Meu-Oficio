import 'package:flutter/material.dart';

import '../core/privacy/device_lock.dart';

class DeviceLockScope extends InheritedNotifier<DeviceLockController> {
  const DeviceLockScope({
    super.key,
    required DeviceLockController controller,
    required super.child,
  }) : super(notifier: controller);

  static DeviceLockController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DeviceLockScope>()?.notifier;
}

/// The navigator remains mounted (including drafts and dialogs), but is
/// removed from painting, semantics and focus while protected.
class PrivacyGate extends StatefulWidget {
  const PrivacyGate({super.key, required this.controller, required this.child});
  final DeviceLockController controller;
  final Widget child;

  @override
  State<PrivacyGate> createState() => _PrivacyGateState();
}

class _PrivacyGateState extends State<PrivacyGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && widget.controller.enabled) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    widget.controller.lifecycleChanged(state);
  }

  @override
  Widget build(BuildContext context) => DeviceLockScope(
    controller: widget.controller,
    child: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final lock = widget.controller;
        final covered = lock.covered;
        return Stack(
          fit: StackFit.expand,
          children: [
            Offstage(
              offstage: covered,
              child: ExcludeFocus(
                excluding: covered,
                child: ExcludeSemantics(
                  excluding: covered,
                  child: TickerMode(enabled: !covered, child: widget.child),
                ),
              ),
            ),
            if (covered)
              Material(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.lock_outline, size: 48),
                          const SizedBox(height: 16),
                          Text(
                            lock.ready
                                ? 'Meu Ofício bloqueado'
                                : 'Verificando proteção',
                            style: Theme.of(context).textTheme.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            lock.error ??
                                (lock.ready
                                    ? 'Confirme o bloqueio de tela do Android para continuar.'
                                    : 'Aguarde a verificação dos dados de proteção.'),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          if (lock.busy)
                            const CircularProgressIndicator()
                          else if (!lock.ready)
                            FilledButton(
                              onPressed: lock.initialize,
                              child: const Text('Tentar novamente'),
                            )
                          else if (lock.locked)
                            FilledButton.icon(
                              onPressed: lock.obscured ? null : lock.unlock,
                              icon: const Icon(Icons.lock_open),
                              label: const Text('Desbloquear'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
