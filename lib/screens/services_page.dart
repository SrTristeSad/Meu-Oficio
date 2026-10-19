import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../app/app_controller.dart';
import '../core/utils/money.dart';
import '../core/documents/pdf_documents.dart';
import '../data/models.dart';
import 'common.dart';

class ServicesPage extends StatelessWidget {
  const ServicesPage({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final jobs = controller.jobs;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${controller.activeJobs} serviços em aberto',
              style: Theme.of(context).textTheme.bodyMedium),
          FilledButton.icon(
            onPressed: () => showAddServiceSheet(context, controller),
            icon: const Icon(Icons.add),
            label: const Text('Novo'),
          ),
        ]),
        const SizedBox(height: 14),
        if (jobs.isEmpty)
          const EmptyMessage(
            icon: Icons.handyman_outlined,
            title: 'Organize seus serviços',
            description: 'Registre o primeiro trabalho, vincule um cliente '
                'e acompanhe os valores pendentes.',
          )
        else
          ...jobs.map((job) => _ServiceCard(
            key: ValueKey(job.id), job: job, controller: controller)),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({super.key, required this.job, required this.controller});

  final JobRecord job;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = job.status == 'completed' ? 'Concluído'
        : job.status == 'cancelled' ? 'Cancelado' : 'Em aberto';
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(job.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600))),
            PopupMenuButton<String>(
              tooltip: 'Alterar situação',
              onSelected: (status) async {
                if (status == 'edit') {
                  await showEditServiceSheet(context, controller, job);
                  return;
                }
                try {
                  await controller.updateJobStatus(job.id, status);
                } catch (error) {
                  if (context.mounted) {
                    showMessage(context, friendlyError(error));
                  }
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Editar serviço')),
                PopupMenuItem(value: 'open', child: Text('Em aberto')),
                PopupMenuItem(value: 'completed', child: Text('Concluído')),
                PopupMenuItem(value: 'cancelled', child: Text('Cancelar serviço')),
              ],
            ),
          ]),
          Text(job.clientName,
              style: TextStyle(color: scheme.onSurfaceVariant)),
          if (job.notes.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(job.notes, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
          const SizedBox(height: 10),
          Wrap(spacing: 12, runSpacing: 6, children: [
            Chip(label: Text(label)),
            Text(Money.format(job.priceCents),
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 5),
          Text('Recebido: ${Money.format(job.paidCents)} • '
              'Pendente: ${Money.format(job.outstandingCents)}',
              style: Theme.of(context).textTheme.bodySmall),
          Row(children: [
            TextButton.icon(
              onPressed: () async {
                try {
                  final bytes = await PdfDocuments.quote(job);
                  await Printing.sharePdf(
                    bytes: bytes, filename: 'orcamento_${job.id}.pdf');
                } catch (error) {
                  if (context.mounted) {
                    showMessage(context, friendlyError(error));
                  }
                }
              },
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Orçamento'),
            ),
            if (job.paidCents > 0)
              TextButton.icon(
                onPressed: () async {
                  try {
                    final bytes = await PdfDocuments.receipt(job);
                    await Printing.sharePdf(
                      bytes: bytes, filename: 'recibo_${job.id}.pdf');
                  } catch (error) {
                    if (context.mounted) {
                      showMessage(context, friendlyError(error));
                    }
                  }
                },
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Recibo'),
              ),
          ]),
          if (job.outstandingCents > 0 && job.status != 'cancelled')
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => showRegisterPaymentSheet(context, controller, job),
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Registrar pagamento'),
              ),
            ),
        ]),
      ),
    );
  }
}

Future<void> showAddServiceSheet(
    BuildContext context, AppController controller) async {
  final title = TextEditingController();
  final price = TextEditingController();
  final notes = TextEditingController();
  int? clientId;
  var busy = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20, 8, 20, MediaQuery.viewInsetsOf(sheetContext).bottom + 20),
        child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Novo serviço',
                style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 15),
            TextField(controller: title,
              decoration: const InputDecoration(labelText: 'Descrição *')),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: clientId,
              decoration: const InputDecoration(labelText: 'Cliente'),
              items: [
                const DropdownMenuItem<int?>(
                    value: null, child: Text('Sem cliente')),
                ...controller.clients.map((client) => DropdownMenuItem<int?>(
                  value: client.id, child: Text(client.name))),
              ],
              onChanged: (value) => setModalState(() => clientId = value),
            ),
            const SizedBox(height: 12),
            TextField(controller: price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Valor do serviço (R\$) *', hintText: '150,00')),
            const SizedBox(height: 12),
            TextField(controller: notes, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Observações')),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy ? null : () async {
                final cents = Money.parseCents(price.text);
                if (cents == null) {
                  showMessage(sheetContext, 'Informe um valor válido, como 150,00.');
                  return;
                }
                setModalState(() => busy = true);
                try {
                  await controller.addJob(title.text, cents, clientId, notes.text);
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                  if (context.mounted) showMessage(context, 'Serviço salvo.');
                } catch (error) {
                  if (sheetContext.mounted) {
                    showMessage(sheetContext, friendlyError(error));
                    setModalState(() => busy = false);
                  }
                }
              },
              child: Text(busy ? 'Salvando...' : 'Salvar serviço'),
            ),
          ],
        )),
      ),
    ),
  );
  title.dispose();
  price.dispose();
  notes.dispose();
}

Future<void> showRegisterPaymentSheet(
    BuildContext context, AppController controller, JobRecord job) async {
  final amount = TextEditingController();
  var checkedBank = false;
  var busy = false;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, MediaQuery.viewInsetsOf(sheetContext).bottom + 20),
        child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Receber pagamento',
              style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(job.title),
            Text('Saldo pendente: ${Money.format(job.outstandingCents)}'),
            const SizedBox(height: 15),
            TextField(
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Valor efetivamente recebido (R\$)',
                hintText: '150,00',
              ),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              value: checkedBank,
              contentPadding: EdgeInsets.zero,
              title: const Text('Conferi o crédito no meu banco ou em dinheiro'),
              subtitle: const Text('Uma imagem do comprovante não confirma o pagamento.'),
              onChanged: (v) => setModalState(() => checkedBank = v ?? false),
            ),
            FilledButton(
              onPressed: !checkedBank || busy ? null : () async {
                final cents = Money.parseCents(amount.text);
                if (cents == null || cents <= 0) {
                  showMessage(sheetContext, 'Informe um pagamento positivo.');
                  return;
                }
                setModalState(() => busy = true);
                try {
                  await controller.registerPayment(job.id, cents);
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                  if (context.mounted) {
                    showMessage(context, 'Recebimento registrado manualmente.');
                  }
                } catch (error) {
                  if (sheetContext.mounted) {
                    showMessage(sheetContext, friendlyError(error));
                    setModalState(() => busy = false);
                  }
                }
              },
              child: Text(busy ? 'Registrando...' : 'Registrar recebimento'),
            ),
          ],
        )),
      ),
    ),
  );
  amount.dispose();
}


Future<void> showEditServiceSheet(
    BuildContext context, AppController controller, JobRecord job) async {
  final title = TextEditingController(text: job.title);
  final price = TextEditingController(
    text: '${job.priceCents ~/ 100},${(job.priceCents % 100).toString().padLeft(2, '0')}',
  );
  final notes = TextEditingController(text: job.notes);
  int? clientId = job.clientId;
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
            Text('Editar serviço', style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 14),
            TextField(controller: title,
                decoration: const InputDecoration(labelText: 'Descrição *')),
            const SizedBox(height: 10),
            DropdownButtonFormField<int?>(
              initialValue: clientId,
              decoration: const InputDecoration(labelText: 'Cliente'),
              items: [
                const DropdownMenuItem<int?>(
                    value: null, child: Text('Sem cliente')),
                ...controller.clients.map((client) => DropdownMenuItem<int?>(
                    value: client.id, child: Text(client.name))),
              ],
              onChanged: (value) => setModalState(() => clientId = value),
            ),
            const SizedBox(height: 10),
            TextField(controller: price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Valor (R\$) *')),
            const SizedBox(height: 10),
            TextField(controller: notes, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Observações')),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy ? null : () async {
                final cents = Money.parseCents(price.text);
                if (cents == null) {
                  showMessage(sheetContext, 'Informe um valor válido.');
                  return;
                }
                setModalState(() => busy = true);
                try {
                  await controller.updateJob(
                    job.id, title.text, cents, clientId, notes.text);
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                  if (context.mounted) showMessage(context, 'Serviço atualizado.');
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
  title.dispose();
  price.dispose();
  notes.dispose();
}
