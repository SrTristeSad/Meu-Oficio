import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../core/utils/money.dart';
import '../data/models.dart';
import 'avatar_widgets.dart';
import 'client_form_page.dart';
import 'service_form_page.dart';
import 'common.dart';

class ClientsPage extends StatefulWidget {
  const ClientsPage({super.key, required this.controller});
  final AppController controller;

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
  String filter = '';
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  int page = 0;
  static const pageSize = 40;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final query = filter.trim().toLowerCase();
    final clients = controller.clients
        .where(
          (c) =>
              c.name.toLowerCase().contains(query) ||
              c.businessName.toLowerCase().contains(query) ||
              c.phone.contains(query) ||
              c.email.toLowerCase().contains(query),
        )
        .toList();

    final lastPage = clients.isEmpty ? 0 : (clients.length - 1) ~/ pageSize;
    final currentPage = page.clamp(0, lastPage).toInt();
    final visible = clients.skip(currentPage * pageSize).take(pageSize);
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 7, 18, 32),
      children: [
        Text(
          '${controller.clients.length} cliente(s) cadastrado(s)',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        TextField(
          controller: search,
          onChanged: (value) => setState(() {
            filter = value;
            page = 0;
          }),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: 'Buscar clientes',
            hintText: 'Nome, telefone ou empresa',
            suffixIcon: search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpar busca',
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(() {
                      search.clear();
                      filter = '';
                      page = 0;
                    }),
                  ),
          ),
        ),
        const SizedBox(height: 17),
        AdaptivePair(
          equal: false,
          minWidth: 130,
          first: Text(
            query.isEmpty ? 'Cadastros' : 'Resultados',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          second: FilledButton.icon(
            key: const ValueKey('client_create'),
            onPressed: () => showAddClientSheet(context, controller),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Novo cliente'),
          ),
        ),
        const SizedBox(height: 8),
        if (lastPage > 0)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Página anterior',
                onPressed: currentPage == 0
                    ? null
                    : () => setState(() => page = currentPage - 1),
                icon: const Icon(Icons.chevron_left),
              ),
              Text('Página ${currentPage + 1} de ${lastPage + 1}'),
              IconButton(
                tooltip: 'Próxima página',
                onPressed: currentPage == lastPage
                    ? null
                    : () => setState(() => page = currentPage + 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        if (clients.isEmpty)
          EmptyMessage(
            icon: Icons.people_outline,
            title: query.isEmpty
                ? 'Seu primeiro contato está aqui'
                : 'Ninguém encontrado',
            description: query.isEmpty
                ? 'Cadastre um cliente para começar.'
                : 'Busque outro nome, empresa ou telefone.',
          )
        else
          for (final client in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: c.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ClientDetailsPage(
                        controller: controller,
                        clientId: client.id,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(13, 13, 12, 13),
                    child: Row(
                      children: [
                        StoredClientAvatar(
                          key: ValueKey(client.id),
                          client: client,
                          repository: controller.repository,
                          radius: 31,
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                client.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                client.businessName.isNotEmpty
                                    ? client.businessName
                                    : client.phone.isNotEmpty
                                    ? client.phone
                                    : client.email.isNotEmpty
                                    ? client.email
                                    : 'Sem contato informado',
                                style: theme.textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          height: 31,
                          width: 31,
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 17,
                            color: c.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

Future<void> showAddClientSheet(
  BuildContext context,
  AppController controller,
) async {
  await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => ClientFormPage(controller: controller)),
  );
}

Future<void> showEditClientSheet(
  BuildContext context,
  AppController controller,
  ClientRecord client,
) async {
  try {
    final full = await controller.repository.clientById(client.id);
    if (!context.mounted) return;
    if (full == null) {
      showMessage(context, 'Cliente não encontrado.');
      return;
    }
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ClientFormPage(controller: controller, existing: full),
      ),
    );
  } catch (error) {
    if (context.mounted) showMessage(context, friendlyError(error));
  }
}

class ClientDetailsPage extends StatelessWidget {
  const ClientDetailsPage({
    super.key,
    required this.controller,
    required this.clientId,
  });

  final AppController controller;
  final int clientId;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final candidates = controller.clients.where((c) => c.id == clientId);
        if (candidates.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Cliente')),
            body: const Center(child: Text('Cliente não encontrado.')),
          );
        }
        final client = candidates.first;
        final services = controller.jobs
            .where((j) => j.clientId == client.id)
            .toList();
        final pending = services.fold<int>(
          0,
          (total, j) => total + j.outstandingCents,
        );
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detalhes do cliente'),
            actions: [
              IconButton(
                tooltip: 'Editar cadastro',
                onPressed: () =>
                    showEditClientSheet(context, controller, client),
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(19),
                  child: Column(
                    children: [
                      StoredClientAvatar(
                        client: client,
                        repository: controller.repository,
                        radius: 43,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        client.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (client.businessName.isNotEmpty)
                        Text(
                          client.businessName,
                          style: theme.textTheme.bodyMedium,
                        ),
                      const SizedBox(height: 8),
                      Chip(
                        label: Text(
                          client.clientType == 'business'
                              ? 'Empresa'
                              : 'Pessoa',
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.tonalIcon(
                        onPressed: () =>
                            showEditClientSheet(context, controller, client),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Editar informações'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<bool>(
                    builder: (_) => ServiceFormPage(
                      controller: controller,
                      initialClientId: client.id,
                    ),
                  ),
                ),
                icon: const Icon(Icons.add_task_outlined),
                label: const Text('Novo pedido para este cliente'),
              ),
              const SizedBox(height: 12),
              Text(
                'Contato e endereço',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Card(
                child: Column(
                  children: [
                    _detail(Icons.phone_outlined, 'Telefone', client.phone),
                    _detail(Icons.email_outlined, 'E-mail', client.email),
                    _detail(
                      Icons.location_on_outlined,
                      'Endereço',
                      client.address,
                    ),
                    if (client.clientType == 'business')
                      _detail(Icons.badge_outlined, 'CNPJ', client.document),
                    if (client.notes.trim().isNotEmpty)
                      _detail(Icons.notes_outlined, 'Anotações', client.notes),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Histórico de serviços',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${services.length} serviços • A receber: ${Money.format(pending)}',
                style: theme.textTheme.bodySmall,
              ),
              if (services.isEmpty)
                const EmptyMessage(
                  icon: Icons.work_outline,
                  title: 'Nenhum serviço vinculado',
                  description: 'Ao cadastrar um serviço, escolha este cliente.',
                )
              else
                for (final job in services)
                  Card(
                    child: ListTile(
                      leading: Text(
                        job.iconEmoji,
                        style: const TextStyle(fontSize: 26),
                      ),
                      title: Text(job.title),
                      subtitle: Text(
                        '${job.category.isNotEmpty ? job.category : switch (job.status) {
                                'completed' => 'Concluído',
                                'cancelled' => 'Cancelado',
                                _ => 'Em aberto',
                              }}\n${Money.format(job.priceCents)}',
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }

  Widget _detail(IconData icon, String title, String value) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(value.trim().isEmpty ? 'Não informado' : value),
    dense: true,
  );
}
