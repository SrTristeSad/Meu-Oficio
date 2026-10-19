import 'plugin_contract.dart';
import '../../data/models.dart';

class PluginRegistry {
  PluginRegistry({this.coreApiVersion = 1});

  final int coreApiVersion;
  final Map<String, OfPlugin> _registered = {};
  final Set<String> _activeIds = {};

  Iterable<PluginManifest> get available =>
      _registered.values.map((plugin) => plugin.manifest);

  bool isActive(String id) => _activeIds.contains(id);

  void register(OfPlugin plugin) {
    final manifest = plugin.manifest;
    if (manifest.id.trim().isEmpty ||
        !RegExp(r'^[a-z0-9_.-]+$').hasMatch(manifest.id)) {
      throw ArgumentError('Identificador de plugin inválido.');
    }
    if (manifest.minCoreApiVersion > coreApiVersion) {
      throw StateError('Plugin exige uma versão futura do núcleo.');
    }
    if (_registered.containsKey(manifest.id)) {
      throw StateError('Plugin duplicado: ${manifest.id}');
    }
    _registered[manifest.id] = plugin;
  }

  Future<void> activate(
    String id,
    PluginContext context, {
    required Set<PluginCapability> grantedCapabilities,
  }) async {
    final plugin = _registered[id];
    if (plugin == null) throw StateError('Plugin não registrado.');
    if (!grantedCapabilities.containsAll(
        plugin.manifest.requestedCapabilities)) {
      throw StateError('Permissões insuficientes para ativar o plugin.');
    }
    if (_activeIds.contains(id)) return;
    await plugin.activate(_GuardedPluginContext(context, grantedCapabilities));
    _activeIds.add(id);
  }
}

class _GuardedPluginContext implements PluginContext {
  _GuardedPluginContext(this._delegate, this._granted);

  final PluginContext _delegate;
  final Set<PluginCapability> _granted;

  @override
  Future<List<ClientRecord>> readClients() {
    if (!_granted.contains(PluginCapability.readClients)) {
      throw StateError('Plugin não tem permissão para ler clientes.');
    }
    return _delegate.readClients();
  }

  @override
  Future<List<JobRecord>> readServices() {
    if (!_granted.contains(PluginCapability.readServices)) {
      throw StateError('Plugin não tem permissão para ler serviços.');
    }
    return _delegate.readServices();
  }
}
