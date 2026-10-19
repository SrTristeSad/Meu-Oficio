import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../core/utils/money.dart';
import '../data/models.dart';
import 'avatar_widgets.dart';
import 'client_form_page.dart';
import 'common.dart';

class ClientsPage extends StatefulWidget {
  const ClientsPage({super.key, required this.controller});
  final AppController controller;

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
  String filter = '';

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final query = filter.trim().toLowerCase();
    final clients = controller.clients.where((c) =>
      c.name.toLowerCase().contains(query) ||
      c.businessName.toLowerCase().contains(query) ||
      c.phone.contains(query) ||
      c.email.toLowerCase().contains(query)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
      children: [
        TextField(
          onChanged: (value) => setState(() => filter = value),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Buscar nome, empresa, telefone...',
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Seus clientes',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold)),
              Text('${controller.clients.length} cadastrados',
                style: Theme.of(context).textTheme.bodySmall),
            ],
          )),
          FilledButton.icon(
            key: const ValueKey('client_create'),
            onPressed: () => showAddClientSheet(context, controller),
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: const Text('Novo'),
          ),
        ]),
        const SizedBox(height: 9),
        if (clients.isEmpty)
          EmptyMessage(
            icon: Icons.people_outline,
            title: query.isEmpty ? 'Comece cadastrando um cliente'
                : 'Nenhum cliente encontrado',
            description: query.isEmpty
                ? 'Nome e avatar primeiro. Os demais dados são opcionais.'
                : 'Tente outro nome ou número de telefone.',
          )
        else
          for (final client in clients)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 7),
                leading: CustomerAvatar(
                  name: client.name, emoji: client.avatarEmoji,
                  photoBase64: client.photoBase64, radius: 25),
                title: Text(client.name,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  client.businessName.isNotEmpty
                      ? client.businessName
                      : client.phone.isNotEmpty ? client.phone
                      : client.email.isNotEmpty ? client.email
                      : 'Sem contato informado',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context,
                  MaterialPageRoute<void>(builder: (_) =>
                    ClientDetailsPage(controller: controller,
                      clientId: client.id))),
              ),
            ),
      ],
    );
  }
}

Future<void> showAddClientSheet(
    BuildContext context, AppController controller) async {
  await Navigator.of(context).push<bool>(MaterialPageRoute(
    builder: (_) => ClientFormPage(controller: controller),
  ));
}

Future<void> showEditClientSheet(
    BuildContext context, AppController controller, ClientRecord client) async {
  await Navigator.of(context).push<bool>(MaterialPageRoute(
    builder: (_) => ClientFormPage(controller: controller, existing: client),
  ));
}

class ClientDetailsPage extends StatelessWidget {
  const ClientDetailsPage({
    super.key, required this.controller, required this.clientId,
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
          return const Scaffold(
            body: Center(child: Text('Cliente não encontrado.')));
        }
        final client = candidates.first;
        final services = controller.jobs
            .where((j) => j.clientId == client.id).toList();
        final pending = services.fold<int>(
          0, (total, j) => total + j.outstandingCents);
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detalhes do cliente'),
            actions: [
              IconButton(
                tooltip: 'Editar cadastro',
                onPressed: () => showEditClientSheet(
                    context, controller, client),
                icon: const Icon(Icons.edit_outlined)),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Card(child: Padding(
                padding: const EdgeInsets.all(19),
                child: Column(children: [
                  CustomerAvatar(
                    name: client.name,
                    emoji: client.avatarEmoji,
                    photoBase64: client.photoBase64,
                    radius: 43,
                  ),
                  const SizedBox(height: 10),
                  Text(client.name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center),
                  if (client.businessName.isNotEmpty)
                    Text(client.businessName,
                      style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  Chip(label: Text(client.clientType == 'business'
                      ? 'Empresa' : 'Pessoa')),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: () => showEditClientSheet(
                        context, controller, client),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar informações'),
                  ),
                ]),
              )),
              const SizedBox(height: 12),
              Text('Contato e endereço',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600)),
              Card(child: Column(children: [
                _detail(Icons.phone_outlined, 'Telefone', client.phone),
                _detail(Icons.email_outlined, 'E-mail', client.email),
                _detail(Icons.location_on_outlined, 'Endereço', client.address),
                _detail(Icons.badge_outlined, 'CPF / CNPJ', client.document),
                if (client.notes.trim().isNotEmpty)
                  _detail(Icons.notes_outlined, 'Anotações', client.notes),
              ])),
              const SizedBox(height: 15),
              Text('Histórico de serviços',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600)),
              const SizedBox(height: 5),
              Text('${services.length} serviços • A receber: ${Money.format(pending)}',
                style: theme.textTheme.bodySmall),
              if (services.isEmpty)
                const EmptyMessage(
                  icon: Icons.work_outline,
                  title: 'Nenhum serviço vinculado',
                  description: 'Ao cadastrar um serviço, escolha este cliente.',
                )
              else
                for (final job in services)
                  Card(child: ListTile(
                    leading: Text(job.iconEmoji,
                      style: const TextStyle(fontSize: 26)),
                    title: Text(job.title),
                    subtitle: Text(job.category.isNotEmpty
                        ? job.category : job.status == 'completed'
                        ? 'Concluído' : 'Em aberto'),
                    trailing: Text(Money.format(job.priceCents)),
                  )),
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
