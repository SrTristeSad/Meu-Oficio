import '../../data/models.dart';

/// Version 1 of the contract. No code is loaded dynamically in this phase.
abstract interface class OfPlugin {
  PluginManifest get manifest;
  Future<void> activate(PluginContext context);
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
  });

  final String id;
  final String displayName;
  final int minCoreApiVersion;
  final Set<PluginCapability> requestedCapabilities;
}

/// A restricted API: plugins should never open the SQLite database directly.
abstract interface class PluginContext {
  Future<List<ClientRecord>> readClients();
  Future<List<JobRecord>> readServices();
}
