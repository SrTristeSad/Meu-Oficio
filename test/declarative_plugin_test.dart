import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/core/extensions/declarative_plugin.dart';
import 'package:meu_oficio/core/extensions/plugin_contract.dart';
import 'package:meu_oficio/core/extensions/plugin_registry.dart';
import 'package:meu_oficio/data/models.dart';

class _EmptyContext implements PluginContext {
  @override
  Future<List<ClientRecord>> readClients() async => [];
  @override
  Future<List<JobRecord>> readServices() async => [];
}

Map<String, Object?> package({
  String id = 'exemplo.guia',
  String view = 'guide',
  List<String> permissions = const [],
  List<Map<String, String>> sections = const [
    {'title': 'Preparação', 'text': 'Confira os materiais.'},
  ],
}) => {
  'schema': 1,
  'id': id,
  'name': 'Guia de atendimento',
  'version': '1.0.0',
  'view': view,
  'permissions': permissions,
  'sections': sections,
};

void main() {
  test('importa guia offline sem permissões', () {
    final imported = DeclarativePlugin.parse(jsonEncode(package()));
    expect(imported.manifest.id, 'exemplo.guia');
    expect(imported.view, 'guide');
    expect(imported.manifest.requestedCapabilities, isEmpty);
  });

  test('recusa script e outros tipos de tela', () {
    expect(() => DeclarativePlugin.parse(jsonEncode(
      package(view: 'dart_script'))), throwsFormatException);
    expect(() => DeclarativePlugin.parse(jsonEncode(
      package(view: 'network'))), throwsFormatException);
  });

  test('recusa permissões ocultas', () {
    expect(() => DeclarativePlugin.parse(jsonEncode(
      package(permissions: ['readFinance']))), throwsFormatException);
    expect(() => DeclarativePlugin.parse(jsonEncode(
      package(view: 'customers'))), throwsFormatException);
    final customers = DeclarativePlugin.parse(jsonEncode(
      package(view: 'customers', permissions: ['readClients'])));
    expect(customers.manifest.requestedCapabilities,
        {PluginCapability.readClients});
  });

  test('recusa identificadores reservados e carga grande', () {
    expect(() => DeclarativePlugin.parse(jsonEncode(
      package(id: 'oficio.agenda'))), throwsFormatException);
    expect(() => DeclarativePlugin.parse(jsonEncode(
      package(sections: [
        {'title': 'Grande', 'text': List<String>.filled(21000, 'a').join()},
      ]))), throwsFormatException);
  });

  test('módulo não lê dados sem autorização e pode ser removido', () async {
    final registry = PluginRegistry();
    final plugin = DeclarativePlugin.parse(jsonEncode(
      package(view: 'customers', permissions: ['readClients'])));
    registry.register(plugin);
    await expectLater(
      registry.activate(plugin.manifest.id, _EmptyContext(),
        grantedCapabilities: {}),
      throwsStateError,
    );
    await registry.activate(plugin.manifest.id, _EmptyContext(),
      grantedCapabilities: {PluginCapability.readClients});
    expect(registry.isActive(plugin.manifest.id), true);
    await registry.deactivate(plugin.manifest.id);
    registry.unregister(plugin.manifest.id);
    expect(registry.pluginFor(plugin.manifest.id), isNull);
  });
}
