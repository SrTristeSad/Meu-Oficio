import 'dart:convert';

import 'package:flutter/material.dart';

import '../../plugins/agenda/agenda_plugin.dart';
import '../../plugins/customers/customer_summary_plugin.dart';
import 'plugin_contract.dart';
import 'ui_plugin.dart';

/// Safe, data-only plugin package. Never interprets scripts, URLs or Dart code.
/// Packages describe a built-in screen or a set of static guide sections.
class DeclarativePlugin implements OfUiPlugin {
  DeclarativePlugin._(this.manifest, this.view, this.sections);

  @override
  final PluginManifest manifest;
  final String view;
  final List<GuideSection> sections;

  static DeclarativePlugin parse(String content) {
    if (utf8.encode(content).length > 20480) {
      throw const FormatException('Pacote maior que 20 KB.');
    }
    final decoded = jsonDecode(content);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Pacote de plugin inválido.');
    }
    final map = decoded;
    if (map['schema'] != 1) {
      throw const FormatException('Versão de pacote não suportada.');
    }

    String field(String key, int limit) {
      final value = map[key];
      if (value is! String || value.trim().isEmpty ||
          value.trim().length > limit) {
        throw FormatException('Campo inválido: $key.');
      }
      return value.trim();
    }

    final id = field('id', 80);
    if (!RegExp(r'^[a-z0-9_.-]{1,80}$').hasMatch(id)) {
      throw const FormatException('Identificador inválido.');
    }
    if (id.startsWith('oficio.')) {
      throw const FormatException('Identificador reservado ao aplicativo.');
    }
    final name = field('name', 65);
    final version = field('version', 24);
    if (!RegExp(r'^[0-9]+\.[0-9]+\.[0-9]+$').hasMatch(version)) {
      throw const FormatException('Versão deve seguir o formato 1.0.0.');
    }
    final view = field('view', 16);
    final requirements = switch (view) {
      'guide' => <PluginCapability>{},
      'customers' => <PluginCapability>{PluginCapability.readClients},
      'agenda' => <PluginCapability>{PluginCapability.readServices},
      _ => throw const FormatException('Tipo de tela não suportado.'),
    };
    final requested = map['permissions'];
    if (requested is! List ||
        requested.length != requirements.length ||
        requested.any((permission) => permission is! String ||
            !requirements.any((cap) => cap.name == permission))) {
      throw const FormatException('Permissões incompatíveis com a tela.');
    }

    final rawSections = map['sections'];
    if (rawSections != null && rawSections is! List) {
      throw const FormatException('Seções inválidas.');
    }
    final sectionValues = rawSections == null
        ? const <dynamic>[] : rawSections as List<dynamic>;
    if (sectionValues.length > 20) {
      throw const FormatException('Muitas seções no pacote.');
    }
    final sections = <GuideSection>[];
    for (final item in sectionValues) {
      if (item is! Map<String, dynamic> ||
          item['title'] is! String || item['text'] is! String) {
        throw const FormatException('Seção inválida.');
      }
      final title = (item['title'] as String).trim();
      final text = (item['text'] as String).trim();
      if (title.isEmpty || title.length > 80 ||
          text.isEmpty || text.length > 1500) {
        throw const FormatException('Texto de seção inválido.');
      }
      sections.add(GuideSection(title, text));
    }
    if (view == 'guide' && sections.isEmpty) {
      throw const FormatException('O guia precisa ter pelo menos uma seção.');
    }

    final rawDescription = map['description'];
    final description = rawDescription is String ? rawDescription.trim() : '';
    if (description.length > 180) {
      throw const FormatException('Descrição muito longa.');
    }
    return DeclarativePlugin._(
      PluginManifest(
        id: id,
        displayName: name,
        version: version,
        description: description,
        author: 'Plugin importado',
        minCoreApiVersion: 1,
        requestedCapabilities: requirements,
      ),
      view,
      List<GuideSection>.unmodifiable(sections),
    );
  }

  @override
  Future<void> activate(PluginContext context) async {
    // Access is checked by the registry; no data is read on activation.
  }

  @override
  Widget buildPage(PluginContext data) => switch (view) {
    'customers' => CustomerSummaryPlugin().buildPage(data),
    'agenda' => AgendaPlugin().buildPage(data),
    _ => _GuidePage(name: manifest.displayName, sections: sections),
  };
}

class GuideSection {
  const GuideSection(this.title, this.text);
  final String title;
  final String text;
}

class _GuidePage extends StatelessWidget {
  const _GuidePage({required this.name, required this.sections});
  final String name;
  final List<GuideSection> sections;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(name, maxLines: 1,
            overflow: TextOverflow.ellipsis)),
        body: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: sections.length,
          itemBuilder: (context, i) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sections[i].title,
                    style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SelectableText(sections[i].text),
                ],
              ),
            ),
          ),
        ),
      );
}
