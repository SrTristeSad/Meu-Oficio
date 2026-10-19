/// Contract reserved for future Wi-Fi/LAN functionality.
/// It does NOT open a listener or discover devices yet.
class PairedDevice {
  const PairedDevice({
    required this.id,
    required this.displayName,
    required this.allowedActions,
  });
  final String id;
  final String displayName;
  final Set<String> allowedActions;
}

class LocalCommand {
  const LocalCommand({
    required this.operationId,
    required this.action,
    required this.payload,
  });

  /// A unique idempotency key, so retries cannot duplicate payments.
  final String operationId;
  final String action;
  final Map<String, Object?> payload;
}

abstract interface class LocalNetworkGateway {
  Future<List<PairedDevice>> discoverPairedDevices();
  Future<void> sendCommand(PairedDevice device, LocalCommand command);
  Future<void> revokeDevice(String deviceId);
}
