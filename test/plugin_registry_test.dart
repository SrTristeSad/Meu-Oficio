import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/core/extensions/plugin_contract.dart';
import 'package:meu_oficio/core/extensions/plugin_registry.dart';
import 'package:meu_oficio/data/models.dart';

class _FakeContext implements PluginContext {
  @override
  Future<List<ClientRecord>> readClients() async => [];
  @override
  Future<List<JobRecord>> readServices() async => [];
}

class _FakePlugin implements OfPlugin {
  bool activated = false;
  @override
  PluginManifest get manifest => const PluginManifest(
        id: 'sample.plugin',
        displayName: 'Amostra',
        minCoreApiVersion: 1,
        requestedCapabilities: {PluginCapability.readClients},
      );
  @override
  Future<void> activate(PluginContext context) async {
    activated = true;
  }
}

void main() {
  test('exige permissao antes de ativar plugin', () async {
    final registry = PluginRegistry();
    final plugin = _FakePlugin();
    registry.register(plugin);
    await expectLater(
      registry.activate('sample.plugin', _FakeContext(),
          grantedCapabilities: {}),
      throwsStateError,
    );
    expect(plugin.activated, false);
    await registry.activate('sample.plugin', _FakeContext(),
        grantedCapabilities: {PluginCapability.readClients});
    expect(registry.isActive('sample.plugin'), true);
  });

  test('recusa plugins duplicados', () {
    final registry = PluginRegistry();
    registry.register(_FakePlugin());
    expect(() => registry.register(_FakePlugin()), throwsStateError);
  });
}
