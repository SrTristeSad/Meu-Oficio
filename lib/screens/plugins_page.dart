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
      appBar: AppBar(title: const Text('Meus plugins')),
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
          if (snapshot.connectionState != ConnectionState.done) {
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
                const Text('Ative só o que precisa. O aplicativo principal '
                    'continua funcionando mesmo sem plugins.'),
                const SizedBox(height: 15),
                for (final manifest in manager.available)
                  _card(manifest),
                const SizedBox(height: 13),
                const Card(child: Padding(
                  padding: EdgeInsets.all(15),
                  child: Row(children: [
                    Icon(Icons.shield_outlined),
                    SizedBox(width: 11),
                    Expanded(child: Text('Nesta versão, os plugins são '
                        'incluídos no aplicativo e ativados com consentimento. '
                        'Não instalamos código externo por arquivos ZIP.')),
                  ]),
                )),
                const SizedBox(height: 9),
                const ListTile(
                  leading: Icon(Icons.wifi_off_outlined),
                  title: Text('Rede local'),
                  subtitle: Text('Ainda não disponível: exige '
                      'pareamento, autenticação e sincronização segura.'),
                ),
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
    final icon = manifest.id == 'oficio.agenda'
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
            Row(children: [
              Expanded(
                child: active
                  ? FilledButton.tonalIcon(
                      onPressed: working ? null : () => _open(manifest),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Abrir'))
                  : FilledButton.icon(
                      onPressed: working ? null : () => _toggle(manifest),
                      icon: const Icon(Icons.add_circle_outline),
                      label: Text(working ? 'Aguarde...' : 'Ativar grátis')),
              ),
              if (active) ...[
                const SizedBox(width: 9),
                OutlinedButton(
                  onPressed: working ? null : () => _toggle(manifest),
                  child: const Text('Desativar'),
                ),
              ],
            ]),
          ],
        ),
      ),
    );
  }
}
