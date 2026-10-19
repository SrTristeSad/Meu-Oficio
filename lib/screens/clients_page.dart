import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../core/utils/money.dart';
import '../data/models.dart';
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
    final clients = controller.clients.where((client) {
      final query = filter.toLowerCase().trim();
      return client.name.toLowerCase().contains(query) ||
          client.phone.contains(query);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        TextField(
          onChanged: (value) => setState(() => filter = value),
          decoration: const InputDecoration(
            hintText: 'Buscar por nome ou telefone',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${controller.clients.length} clientes cadastrados',
              style: Theme.of(context).textTheme.bodyMedium),
          FilledButton.icon(
            onPressed: () => showAddClientSheet(context, controller),
            icon: const Icon(Icons.add),
            label: const Text('Novo'),
          ),
        ]),
        const SizedBox(height: 12),
        if (clients.isEmpty)
          EmptyMessage(
            icon: Icons.people_outline,
            title: filter.isEmpty ? 'Seus clientes aparecerão aqui'
                : 'Nenhum cliente encontrado',
            description: filter.isEmpty
                ? 'Cadastre o primeiro cliente para vincular serviços e cobranças.'
                : 'Experimente buscar por outro nome ou telefone.',
          )
        else
          ...clients.map((client) {
            final serviceCount = controller.jobs
                .where((job) => job.clientId == client.id).length;
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(client.name.substring(0, 1).toUpperCase())),
                title: Text(client.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  client.phone.isEmpty
                      ? '$serviceCount serviços'
                      : '${client.phone} • $serviceCount serviços'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showDetails(context, client, controller),
              ),
            );
          }),
      ],
    );
  }

  void _showDetails(BuildContext context, ClientRecord client,
      AppController controller) {
    final services = controller.jobs
        .where((job) => job.clientId == client.id).toList();
    final toReceive = services.fold<int>(
        0, (total, job) => total + job.outstandingCents);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20, 10, 20, MediaQuery.viewInsetsOf(sheetContext).bottom + 24),
        child: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(client.name,
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 10),
            Text(client.phone.isEmpty ? 'Telefone não informado' : client.phone),
            if (client.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(client.notes),
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(sheetContext);
                showEditClientSheet(context, controller, client);
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar cliente'),
            ),
            const SizedBox(height: 18),
            Text('${services.length} serviços • A receber: ${Money.format(toReceive)}'),
            const SizedBox(height: 8),
            for (final job in services.take(5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(job.title),
                trailing: Text(Money.format(job.priceCents)),
              ),
          ],
        )),
      ),
    );
  }
}

Future<void> showAddClientSheet(
    BuildContext context, AppController controller) async {
  final name = TextEditingController();
  final phone = TextEditingController();
  final notes = TextEditingController();
  var busy = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20, 8, 20, MediaQuery.viewInsetsOf(sheetContext).bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Novo cliente',
                  style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: 18),
              TextField(
                controller: name,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nome *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Telefone'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notes,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Observações'),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: busy ? null : () async {
                  setModalState(() => busy = true);
                  try {
                    await controller.addClient(name.text, phone.text, notes.text);
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                    if (context.mounted) showMessage(context, 'Cliente salvo.');
                  } catch (error) {
                    if (sheetContext.mounted) {
                      showMessage(sheetContext, friendlyError(error));
                      setModalState(() => busy = false);
                    }
                  }
                },
                child: Text(busy ? 'Salvando...' : 'Salvar cliente'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  // Dispose after the bottom sheet has finished its transition.
  name.dispose();
  phone.dispose();
  notes.dispose();
}


Future<void> showEditClientSheet(
    BuildContext context, AppController controller, ClientRecord client) async {
  final name = TextEditingController(text: client.name);
  final phone = TextEditingController(text: client.phone);
  final notes = TextEditingController(text: client.notes);
  var busy = false;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20, 10, 20, MediaQuery.viewInsetsOf(sheetContext).bottom + 20),
        child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Editar cliente', style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 14),
            TextField(controller: name, textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nome *')),
            const SizedBox(height: 10),
            TextField(controller: phone, keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Telefone')),
            const SizedBox(height: 10),
            TextField(controller: notes, maxLines: 2,
                decoration: const InputDecoration(labelText: 'Observações')),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy ? null : () async {
                setModalState(() => busy = true);
                try {
                  await controller.updateClient(
                      client.id, name.text, phone.text, notes.text);
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                  if (context.mounted) showMessage(context, 'Cliente atualizado.');
                } catch (error) {
                  if (sheetContext.mounted) {
                    setModalState(() => busy = false);
                    showMessage(sheetContext, friendlyError(error));
                  }
                }
              },
              child: Text(busy ? 'Salvando...' : 'Salvar alterações'),
            ),
          ],
        )),
      ),
    ),
  );
  name.dispose();
  phone.dispose();
  notes.dispose();
}
