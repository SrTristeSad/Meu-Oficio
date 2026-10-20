import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../data/management_repository.dart';
import '../../data/models.dart';
import '../../plugins/agenda/agenda_plugin.dart';
import '../../plugins/customers/customer_summary_plugin.dart';
import 'plugin_contract.dart';
import 'declarative_plugin.dart';
import 'plugin_registry.dart';
import 'ui_plugin.dart';

class _RepositoryPluginContext implements PluginContext {
  const _RepositoryPluginContext(this.repository);
  final ManagementRepository repository;

  /// Data minimization: a reader of customer summaries does not need
  /// phone numbers, documents, addresses, notes or photos.
  @override
  Future<List<ClientRecord>> readClients() async {
    final rows = await repository.clients();
    return List<ClientRecord>.unmodifiable(rows.map((record) => ClientRecord(
      id: record.id, name: record.name, phone: '', notes: '',
      createdAt: record.createdAt, clientType: record.clientType,
    )));
  }

  /// Schedules need titles, customer names and dates, not revenue,
  /// material expenses, proofs, locations or private annotations.
  @override
  Future<List<JobRecord>> readServices() async {
    final rows = await repository.jobs();
    return List<JobRecord>.unmodifiable(rows.map((job) => JobRecord(
      id: job.id,
      clientId: job.clientId,
      clientName: job.clientName,
      title: job.title,
      priceCents: 0,
      status: job.status,
      createdAt: job.createdAt,
      notes: '',
      paidCents: 0,
      scheduledAt: job.scheduledAt,
    )));
  }
}

/// Opt-in local plugin catalog. Grants are stored in existing app_settings,
/// so v5 databases/backups remain compatible. No remote code is executed.
class PluginManager extends ChangeNotifier {
  PluginManager(this.repository, {Iterable<OfPlugin>? builtins})
      : registry = PluginRegistry() {
    for (final plugin in builtins ??
        <OfPlugin>[AgendaPlugin(), CustomerSummaryPlugin()]) {
      registry.register(plugin);
    }
  }

  static const storagePrefix = 'plugin.v1.';
  static const packagePrefix = 'plugin.package.v1.';
  final ManagementRepository repository;
  final PluginRegistry registry;
  final Map<String, String> _errors = {};
  final Set<String> _imported = {};
  final List<String> _packageErrors = [];
  final Set<String> _working = {};
  Future<void>? _loading;
  bool _ready = false;

  bool get ready => _ready;
  int get invalidPackages => _packageErrors.length;
  bool isImported(String id) => _imported.contains(id);
  Iterable<PluginManifest> get available => registry.available;
  bool isActive(String id) => registry.isActive(id);
  bool isWorking(String id) => _working.contains(id);
  String? errorFor(String id) => _errors[id];
  Widget pageFor(String id) {
    final plugin = registry.pluginFor(id);
    if (plugin is! OfUiPlugin) {
      throw StateError('Este plugin não possui uma tela.');
    }
    return plugin.buildPage(registry.contextFor(id));
  }

  Future<void> initialize() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final savedPackages = await repository.pluginPackages();
      for (final record in savedPackages.entries) {
        if (record.value.isEmpty) continue;
        try {
          final imported = DeclarativePlugin.parse(record.value);
          if (record.key != '$packagePrefix${imported.manifest.id}') {
            throw const FormatException('O identificador do pacote não confere.');
          }
          registry.register(imported);
          _imported.add(imported.manifest.id);
        } catch (_) {
          _packageErrors.add(record.key);
        }
      }
      for (final manifest in available) {
        final raw = await repository.getSetting('$storagePrefix${manifest.id}');
        if (raw.isEmpty) continue;
        try {
          final value = jsonDecode(raw);
          if (value is! Map || value['enabled'] != true) continue;
          final permissions = value['capabilities'];
          if (permissions is! List) throw const FormatException('Permissões inválidas.');
          final allowed = <PluginCapability>{};
          for (final entry in permissions) {
            allowed.add(PluginCapability.values.byName(entry as String));
          }
          await registry.activate(manifest.id,
              _RepositoryPluginContext(repository),
              grantedCapabilities: allowed);
        } catch (_) {
          // An invalid or incompatible saved grant never becomes an active plugin.
          _errors[manifest.id] = 'Não foi possível restaurar este plugin. Reative manualmente.';
        }
      }
      _ready = true;
      notifyListeners();
    } catch (_) {
      _loading = null;
      rethrow;
    }
  }

  /// Installs a validated, declarative .oficioplugin package.
  /// Imports do not grant access to client data or activate the module.
  Future<PluginManifest> installPackage(String content) async {
    await initialize();
    final package = DeclarativePlugin.parse(content);
    final id = package.manifest.id;
    if (registry.pluginFor(id) != null) {
      throw StateError('Já existe um plugin com este identificador.');
    }
    registry.register(package);
    try {
      await repository.setSetting('$packagePrefix$id', content);
    } catch (_) {
      registry.unregister(id);
      rethrow;
    }
    _imported.add(id);
    notifyListeners();
    return package.manifest;
  }

  /// Remove the package and all saved grants; refuse bundled plugins.
  Future<void> removePackage(String id) async {
    await initialize();
    if (!_imported.contains(id)) {
      throw StateError('Somente plugins importados podem ser removidos.');
    }
    await repository.setSettings({
      '$packagePrefix$id': '',
      '$storagePrefix$id': jsonEncode({
        'enabled': false, 'capabilities': <String>[],
      }),
    });
    await registry.deactivate(id);
    registry.unregister(id);
    _imported.remove(id);
    _errors.remove(id);
    notifyListeners();
  }

  Future<void> setEnabled(String id, bool enabled, {
    Set<PluginCapability> grantedCapabilities = const {},
  }) async {
    await initialize();
    final plugin = registry.pluginFor(id);
    if (plugin == null) throw StateError('Plugin não encontrado.');
    if (_working.contains(id)) throw StateError('Operação já em andamento.');
    _working.add(id);
    notifyListeners();
    try {
      if (enabled) {
        if (registry.isActive(id)) return;
        final allowed = Set<PluginCapability>.unmodifiable(grantedCapabilities);
        await registry.activate(id, _RepositoryPluginContext(repository),
            grantedCapabilities: allowed);
        try {
          await repository.setSetting('$storagePrefix$id', jsonEncode({
            'enabled': true,
            'capabilities': allowed.map((e) => e.name).toList()..sort(),
          }));
        } catch (_) {
          await registry.deactivate(id);
          rethrow;
        }
      } else {
        // Persist revoke before removing the in-process gate.
        await repository.setSetting('$storagePrefix$id',
            jsonEncode({'enabled': false, 'capabilities': <String>[]}));
        await registry.deactivate(id);
      }
      _errors.remove(id);
    } finally {
      _working.remove(id);
      notifyListeners();
    }
  }

  /// Backups can arrive from another phone. Revoke every imported grant and
  /// require the user to approve each module on this device.
  Future<void> revokeAfterRestore() async {
    final disabled = jsonEncode({
      'enabled': false, 'capabilities': <String>[],
    });
    final packages = await repository.pluginPackages();
    final ids = <String>{
      for (final manifest in available) manifest.id,
    };
    for (final value in packages.values) {
      if (value.isEmpty) continue;
      try {
        ids.add(DeclarativePlugin.parse(value).manifest.id);
      } catch (_) {
        // Malformed backup packages are never activated.
      }
    }
    await repository.setSettings({
      for (final id in ids) '$storagePrefix$id': disabled,
    });
    await reload();
  }

  /// Refresh permissions after a backup restore, not after every client edit.
  Future<void> reload() async {
    for (final manifest in available.toList()) {
      await registry.deactivate(manifest.id);
    }
    for (final id in _imported.toList()) {
      registry.unregister(id);
    }
    _imported.clear();
    _packageErrors.clear();
    _errors.clear();
    _ready = false;
    _loading = null;
    await initialize();
  }
}
