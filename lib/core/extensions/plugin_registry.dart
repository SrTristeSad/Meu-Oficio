import 'plugin_contract.dart';
import '../../data/models.dart';

/// Validates bundled manifests, grants capabilities and revokes stale contexts.
class PluginRegistry {
  PluginRegistry({this.coreApiVersion = 1});

  final int coreApiVersion;
  final Map<String, OfPlugin> _registered = {};
  final Map<String, _GuardedPluginContext> _active = {};

  Iterable<PluginManifest> get available =>
      _registered.values.map((plugin) => plugin.manifest);

  OfPlugin? pluginFor(String id) => _registered[id];
  bool isActive(String id) => _active.containsKey(id);

  PluginContext contextFor(String id) {
    final context = _active[id];
    if (context == null) throw StateError('Plugin não está ativo.');
    return context;
  }

  void register(OfPlugin plugin) {
    final manifest = plugin.manifest;
    if (manifest.id.trim().isEmpty ||
        !RegExp(r'^[a-z0-9_.-]{1,80}$').hasMatch(manifest.id)) {
      throw ArgumentError('Identificador de plugin inválido.');
    }
    if (manifest.minCoreApiVersion > coreApiVersion ||
        manifest.minCoreApiVersion < 1) {
      throw StateError('Plugin incompatível com esta versão do núcleo.');
    }
    if (_registered.containsKey(manifest.id)) {
      throw StateError('Plugin duplicado: ${manifest.id}');
    }
    _registered[manifest.id] = plugin;
  }

  /// Installed data-only plugins may be removed after their access is revoked.
  void unregister(String id) {
    if (_active.containsKey(id)) {
      throw StateError('Desative o plugin antes de removê-lo.');
    }
    _registered.remove(id);
  }

  Future<void> activate(
    String id,
    PluginContext context, {
    required Set<PluginCapability> grantedCapabilities,
  }) async {
    final plugin = _registered[id];
    if (plugin == null) throw StateError('Plugin não registrado.');
    final requested = plugin.manifest.requestedCapabilities;
    if (!grantedCapabilities.containsAll(requested) ||
        !requested.containsAll(grantedCapabilities)) {
      throw StateError('Permissões não correspondem ao pedido do plugin.');
    }
    if (_active.containsKey(id)) return;
    final gate = _GuardedPluginContext(
        context, Set.unmodifiable(grantedCapabilities));
    try {
      await plugin.activate(gate);
      _active[id] = gate;
    } catch (_) {
      gate.revoke();
      rethrow;
    }
  }

  Future<void> deactivate(String id) async {
    final gate = _active.remove(id);
    if (gate == null) return;
    // Disable access first, including references retained by the plugin.
    gate.revoke();
    final plugin = _registered[id];
    if (plugin case final PluginLifecycle lifecycle) {
      await lifecycle.deactivate();
    }
  }
}

class _GuardedPluginContext implements PluginContext {
  _GuardedPluginContext(this._delegate, this._granted);

  final PluginContext _delegate;
  final Set<PluginCapability> _granted;
  bool _valid = true;

  void revoke() => _valid = false;

  void _require(PluginCapability capability) {
    if (!_valid) throw StateError('O acesso do plugin foi revogado.');
    if (!_granted.contains(capability)) {
      throw StateError('Plugin não recebeu esta permissão.');
    }
  }

  @override
  Future<List<ClientRecord>> readClients() async {
    _require(PluginCapability.readClients);
    final result = await _delegate.readClients();
    _require(PluginCapability.readClients);
    return List<ClientRecord>.unmodifiable(result);
  }

  @override
  Future<List<JobRecord>> readServices() async {
    _require(PluginCapability.readServices);
    final result = await _delegate.readServices();
    _require(PluginCapability.readServices);
    return List<JobRecord>.unmodifiable(result);
  }
}
