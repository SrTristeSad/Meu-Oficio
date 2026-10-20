import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../core/extensions/plugin_contract.dart';
import '../core/extensions/plugin_manager.dart';
import 'common.dart';

class PluginsPage extends StatefulWidget {
  const PluginsPage({super.key, required this.controller});
  final AppController controller;

  @override
  State<PluginsPage> createState() => _PluginsPageState();
}

class _PluginsPageState extends State<PluginsPage> {
  late final PluginManager manager = widget.controller.plugins;
  late final Future<void> ready = manager.initialize();

  bool importing = false;

  Future<void> _import() async {
    if (importing) return;
    setState(() => importing = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
        withData: false,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      if (!file.name.toLowerCase().endsWith('.oficioplugin') ||
          file.size > 20480 || file.size == 0) {
        throw const FormatException('Selecione um arquivo .oficioplugin de até 20 KB.');
      }
      if (file.path == null) {
        throw const FormatException('Não foi possível acessar o arquivo selecionado.');
      }
      final bytes = await File(file.path!).readAsBytes();
      if (bytes.length > 20480) {
        throw const FormatException('O arquivo excede 20 KB.');
      }
      final manifest = await manager.installPackage(utf8.decode(bytes));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${manifest.displayName} instalado. Ative para usar.'),
      ));
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => importing = false);
    }
  }

  Future<void> _remove(PluginManifest manifest) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Remover plugin?'),
        content: Text('Remover "${manifest.displayName}" deste aparelho?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Remover')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await manager.removePackage(manifest.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Plugin removido.')),
        );
      }
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  String _permissionText(PluginCapability capability) => switch (capability) {
    PluginCapability.readClients => 'Consultar nome e tipo dos clientes',
    PluginCapability.readServices => 'Consultar títulos, clientes e datas dos pedidos',
    PluginCapability.writeServices => 'Modificar pedidos',
    PluginCapability.readFinance => 'Consultar financeiro',
    PluginCapability.createReceipts => 'Criar recibos',
    PluginCapability.localNetwork => 'Acessar dispositivos na rede local',
  };

  Future<void> _toggle(PluginManifest manifest) async {
    final active = manager.isActive(manifest.id);
    if (!active) {
      final consent = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text('Ativar ${manifest.displayName}?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(manifest.description),
                const SizedBox(height: 16),
                const Text('Permissões solicitadas',
                  style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 7),
                for (final capability in manifest.requestedCapabilities)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      const Icon(Icons.check_circle_outline, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_permissionText(capability))),
                    ]),
                  ),
                if (manifest.requestedCapabilities.isEmpty)
                  const Text('Nenhuma permissão de dados.'),
                const SizedBox(height: 13),
                const Text('Este módulo é gratuito, funciona offline '
                    'e pode ser desativado a qualquer momento.'),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Autorizar e ativar')),
          ],
        ),
      );
      if (consent != true || !mounted) return;
    }
    try {
      await manager.setEnabled(manifest.id, !active,
          grantedCapabilities: active
              ? const {} : manifest.requestedCapabilities);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(active
          ? '${manifest.displayName} desativado.'
          : '${manifest.displayName} ativado.')));
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  void _open(PluginManifest manifest) {
    try {
      final page = manager.pageFor(manifest.id);
      Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => page));
    } catch (error) {
      showMessage(context, friendlyError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meus plugins'),
        actions: [
          IconButton(
            key: const ValueKey('plugin_import'),
            tooltip: 'Instalar plugin',
            onPressed: importing ? null : _import,
            icon: const Icon(Icons.file_upload_outlined),
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: ready,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Não foi possível carregar os plugins. '
                  'Seus dados principais permanecem intactos.'),
            ));
          }
          // When the catalogue was loaded before opening this page, do not
          // wait for FutureBuilder to observe an already completed Future.
          // This also avoids a transient loading screen on subsequent visits.
          if (!manager.ready && snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return AnimatedBuilder(
            animation: manager,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              children: [
                Text('Ferramentas do meu trabalho',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: importing ? null : _import,
                  icon: const Icon(Icons.add_box_outlined),
                  label: const Text('Instalar arquivo .oficioplugin'),
                ),
                if (manager.invalidPackages > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      '${manager.invalidPackages} pacote(s) inválido(s) ignorado(s).',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 14),
                for (final manifest in manager.available)
                  _card(manifest),

              ],
            ),
          );
        },
      ),
    );
  }

  Widget _card(PluginManifest manifest) {
    final active = manager.isActive(manifest.id);
    final working = manager.isWorking(manifest.id);
    final issue = manager.errorFor(manifest.id);
    final imported = manager.isImported(manifest.id);
    final icon = imported ? Icons.widgets_outlined :
        manifest.id == 'oficio.agenda'
        ? Icons.event_available_outlined : Icons.people_alt_outlined;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              CircleAvatar(child: Icon(icon)),
              const SizedBox(width: 11),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(manifest.displayName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800)),
                  Text('Gratuito · v${manifest.version}',
                    style: Theme.of(context).textTheme.bodySmall),
                ],
              )),
              if (active)
                const Icon(Icons.check_circle, color: Colors.green),
            ]),
            const SizedBox(height: 11),
            Text(manifest.description),
            if (issue != null) ...[
              const SizedBox(height: 8),
              Text(issue, style: TextStyle(
                color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 13),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (active)
                FilledButton.tonalIcon(
                  onPressed: working ? null : () => _open(manifest),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Abrir'),
                )
              else
                FilledButton.icon(
                  onPressed: working ? null : () => _toggle(manifest),
                  icon: const Icon(Icons.add_circle_outline),
                  label: Text(working ? 'Aguarde...' : 'Ativar'),
                ),
              if (active)
                OutlinedButton(
                  onPressed: working ? null : () => _toggle(manifest),
                  child: const Text('Desativar'),
                ),
              if (imported)
                OutlinedButton.icon(
                  onPressed: working ? null : () => _remove(manifest),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remover'),
                ),
            ]),

          ],
        ),
      ),
    );
  }
}
