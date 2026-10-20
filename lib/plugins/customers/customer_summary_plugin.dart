import 'package:flutter/material.dart';

import '../../core/extensions/plugin_contract.dart';
import '../../core/extensions/ui_plugin.dart';
import '../../data/models.dart';

/// On-demand, read-only customer summary. No export, network or background jobs.
class CustomerSummaryPlugin implements OfUiPlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
    id: 'oficio.clientes',
    displayName: 'Resumo de clientes',
    description: 'Consulte totais, empresas e pessoas cadastradas.',
    version: '1.0.0',
    requestedCapabilities: {PluginCapability.readClients},
    minCoreApiVersion: 1,
  );

  @override
  Future<void> activate(PluginContext context) async {
    await context.readClients();
  }

  @override
  Widget buildPage(PluginContext data) => _CustomerSummaryPage(data: data);
}

class _CustomerSummaryPage extends StatefulWidget {
  const _CustomerSummaryPage({required this.data});
  final PluginContext data;

  @override
  State<_CustomerSummaryPage> createState() => _CustomerSummaryPageState();
}

class _CustomerSummaryPageState extends State<_CustomerSummaryPage> {
  late Future<List<ClientRecord>> _clients = widget.data.readClients();
  void _reload() => setState(() => _clients = widget.data.readClients());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Resumo de clientes'),
        actions: [IconButton(onPressed: _reload,
          icon: const Icon(Icons.refresh), tooltip: 'Atualizar clientes')]),
      body: FutureBuilder<List<ClientRecord>>(
        future: _clients,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Acesso indisponível. Verifique '
                'as permissões do plugin.'),
            ));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final clients = snapshot.data!;
          final companies = clients.where((c) =>
              c.clientType == 'business').length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Text('Minha carteira de clientes',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              const Text('Resumo gerado apenas com os registros '
                  'locais do Meu Ofício.'),
              const SizedBox(height: 16),
              Card(child: ListTile(
                leading: const Icon(Icons.people_outline),
                title: const Text('Total de clientes'),
                trailing: Text('${clients.length}', style:
                  const TextStyle(fontSize: 22,
                    fontWeight: FontWeight.bold)))),
              Card(child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Pessoas'),
                trailing: Text('${clients.length - companies}',
                  style: const TextStyle(fontSize: 22,
                    fontWeight: FontWeight.bold)))),
              Card(child: ListTile(
                leading: const Icon(Icons.business_outlined),
                title: const Text('Empresas'),
                trailing: Text('$companies', style:
                  const TextStyle(fontSize: 22,
                    fontWeight: FontWeight.bold)))),
              const SizedBox(height: 18),
              if (clients.isEmpty)
                const Card(child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Nenhum cliente cadastrado. '
                    'Você pode começar pela aba Clientes.')))
              else ...[
                Text('Clientes cadastrados',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 9),
                for (final client in clients)
                  Card(child: ListTile(
                    leading: Icon(client.clientType == 'business'
                        ? Icons.storefront_outlined
                        : Icons.person_outline),
                    title: Text(client.name),
                    subtitle: Text(client.clientType == 'business'
                        ? 'Empresa' : 'Pessoa'),
                  )),
              ],
            ],
          );
        },
      ),
    );
  }
}
