import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class DeviceLockStatus {
  const DeviceLockStatus({required this.enabled, required this.secure});
  final bool enabled;
  final bool secure;
}

abstract interface class DeviceLockPlatform {
  bool get supported;
  Future<DeviceLockStatus> status();
  Future<bool> authenticate();
  Future<bool> setEnabled(bool enabled);
}

class AndroidDeviceLock implements DeviceLockPlatform {
  const AndroidDeviceLock();
  static const channel = MethodChannel('com.srtriste.meu_oficio/device_lock');

  @override
  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<DeviceLockStatus> status() async {
    final value = await channel.invokeMapMethod<String, bool>('status');
    if (value == null ||
        !value.containsKey('enabled') ||
        !value.containsKey('secure')) {
      throw StateError('Proteção indisponível.');
    }
    return DeviceLockStatus(
      enabled: value['enabled']!,
      secure: value['secure']!,
    );
  }

  @override
  Future<bool> authenticate() async =>
      await channel.invokeMethod<bool>('authenticate') == true;

  @override
  Future<bool> setEnabled(bool enabled) async =>
      await channel.invokeMethod<bool>('setEnabled', {'enabled': enabled}) ==
      true;
}

/// State is fail-closed on Android until the device preference is read.
/// Authentication and preference changes are delegated to the operating system.
class DeviceLockController extends ChangeNotifier {
  DeviceLockController(this.platform);
  final DeviceLockPlatform platform;
  bool ready = false;
  bool enabled = false;
  bool locked = false;
  bool busy = false;
  bool obscured = false;
  String? error;
  bool _disposed = false;

  bool get covered =>
      platform.supported && (!ready || locked || (enabled && obscured));

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> initialize() async {
    if (busy) return;
    if (!platform.supported) {
      ready = true;
      _notify();
      return;
    }
    busy = true;
    error = null;
    _notify();
    try {
      final status = await platform.status();
      enabled = status.enabled;
      locked = enabled;
      ready = true;
      if (enabled && !status.secure) {
        error = 'Configure o bloqueio de tela nas configurações do Android.';
      }
    } catch (_) {
      ready = false;
      error = 'Não foi possível verificar a proteção. Tente novamente.';
    } finally {
      busy = false;
      _notify();
    }
  }

  void lifecycleChanged(AppLifecycleState state) {
    obscured = state != AppLifecycleState.resumed;
    if (enabled &&
        !busy &&
        (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused ||
            state == AppLifecycleState.detached)) {
      locked = true;
    }
    _notify();
  }

  void lockNow() {
    if (ready && enabled && !busy) {
      locked = true;
      _notify();
    }
  }

  Future<bool> unlock() async {
    if (busy || !ready || !enabled || !locked || obscured) return false;
    busy = true;
    error = null;
    _notify();
    try {
      final approved = await platform.authenticate();
      locked = !approved;
      return approved;
    } on PlatformException catch (e) {
      error =
          e.code == 'NO_DEVICE_LOCK'
              ? 'Configure PIN, padrão ou senha no Android e tente novamente.'
              : 'Não foi possível confirmar o bloqueio. Tente novamente.';
      return false;
    } catch (_) {
      error = 'Não foi possível confirmar o bloqueio. Tente novamente.';
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<bool> configure(bool value) async {
    if (!platform.supported || !ready || busy || locked || value == enabled)
      return false;
    busy = true;
    error = null;
    _notify();
    try {
      if (!await platform.setEnabled(value)) {
        if (enabled) locked = true;
        return false;
      }
      enabled = value;
      locked = false;
      return true;
    } on PlatformException catch (e) {
      if (enabled) locked = true;
      error =
          e.code == 'NO_DEVICE_LOCK'
              ? 'Configure PIN, padrão ou senha nas configurações do Android.'
              : 'Não foi possível alterar a proteção.';
      return false;
    } catch (_) {
      if (enabled) locked = true;
      error = 'Não foi possível alterar a proteção.';
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
