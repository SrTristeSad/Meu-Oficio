import '../../data/models.dart';

/// Registered, bundled plugins use the same contract on every platform.
/// Dart code cannot safely be installed and executed from arbitrary ZIPs on
/// a released Flutter AOT build; this is an opt-in module API, not a code loader.
abstract interface class OfPlugin {
  PluginManifest get manifest;
  Future<void> activate(PluginContext context);
}

/// Optional lifecycle hook for modules holding resources.
abstract interface class PluginLifecycle {
  Future<void> deactivate();
}

enum PluginCapability {
  readClients,
  readServices,
  writeServices,
  readFinance,
  createReceipts,
  localNetwork,
}

class PluginManifest {
  const PluginManifest({
    required this.id,
    required this.displayName,
    required this.minCoreApiVersion,
    required this.requestedCapabilities,
    this.description = '',
    this.version = '1.0.0',
    this.author = 'Meu Ofício',
  });

  final String id;
  final String displayName;
  final int minCoreApiVersion;
  final Set<PluginCapability> requestedCapabilities;
  final String description;
  final String version;
  final String author;
}

/// Grantable, read-only access: extensions never obtain SQLite or a
/// ManagementRepository from this contract.
abstract interface class PluginContext {
  Future<List<ClientRecord>> readClients();
  Future<List<JobRecord>> readServices();
}
