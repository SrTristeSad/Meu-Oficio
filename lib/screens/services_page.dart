import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../app/app_controller.dart';
import '../core/documents/pdf_documents.dart';
import '../core/utils/money.dart';
import '../data/models.dart';
import 'common.dart';
import 'service_form_page.dart';
import 'service_payment_page.dart';

class ServicesPage extends StatefulWidget {
  const ServicesPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  String search = '';
  String status = 'all';

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final needle = search.trim().toLowerCase();
    final jobs = controller.jobs.where((job) {
      final matches = status == 'all' || job.status == status;
      return matches &&
          (job.title.toLowerCase().contains(needle) ||
          job.clientName.toLowerCase().contains(needle) ||
          job.category.toLowerCase().contains(needle));
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Text('MEUS TRABALHOS',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            letterSpacing: 1.45, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text('Cada serviço conta.',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w900)),
        const SizedBox(height: 15),
        TextField(
          onChanged: (text) => setState(() => search = text),
          decoration: const InputDecoration(
            hintText: 'Buscar serviço, cliente ou categoria',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Meus serviços',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold)),
              Text('${controller.activeJobs} em andamento',
                style: Theme.of(context).textTheme.bodySmall),
            ],
          )),
          FilledButton.icon(
            key: const ValueKey('service_create'),
            onPressed: () => showAddServiceSheet(context, controller),
            icon: const Icon(Icons.add),
            label: const Text('Novo'),
          ),
        ]),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _statusChip('Todos', 'all'),
            _statusChip('Em aberto', 'open'),
            _statusChip('Concluídos', 'completed'),
            _statusChip('Cancelados', 'cancelled'),
          ]),
        ),
        const SizedBox(height: 8),
        if (jobs.isEmpty)
          EmptyMessage(
            icon: Icons.handyman_outlined,
            title: search.isEmpty && status == 'all'
                ? 'Vamos cadastrar seu primeiro serviço'
                : 'Nenhum serviço encontrado',
            description: search.isEmpty && status == 'all'
                ? 'Dê um nome, escolha um emoji e registre os detalhes do trabalho.'
                : 'Experimente outra busca ou categoria de situação.',
          )
        else
          for (final job in jobs)
            _ServiceCard(
              key: ValueKey(job.id),
              job: job,
              controller: controller,
            ),
      ],
    );
  }

  Widget _statusChip(String label, String value) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: FilterChip(
      label: Text(label),
      selected: status == value,
      onSelected: (_) => setState(() => status = value),
    ),
  );
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    super.key,
    required this.job,
    required this.controller,
  });

  final JobRecord job;
  final AppController controller;


  Future<void> _confirmOutflow(BuildContext context) async {
    final amount = job.unrecordedProviderCostsCents;
    if (amount <= 0) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Registrar compra de peças?'),
        content: Text(
          'A saída de ${Money.format(amount)} será registrada como despesa '
          'no Financeiro. Confirme somente se você realmente pagou '
          'essas peças. Materiais do cliente ficam de fora.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Confirmar saída'),
          ),
        ],
      ),
    );
    if (proceed != true) return;
    try {
      await controller.recordMaterialOutflow(job.id);
      if (context.mounted) {
        showMessage(context, 'Saída de materiais registrada no Financeiro.');
      }
    } catch (error) {
      if (context.mounted) showMessage(context, friendlyError(error));
    }
  }

  Future<void> _shareQuote(BuildContext context) async {
    try {
      final bytes = await PdfDocuments.quote(job);
      await Printing.sharePdf(
          bytes: bytes, filename: 'orcamento_${job.id}.pdf');
    } catch (error) {
      if (context.mounted) showMessage(context, friendlyError(error));
    }
  }

  Future<void> _shareReceipt(BuildContext context) async {
    try {
      final bytes = await PdfDocuments.receipt(job);
      await Printing.sharePdf(
          bytes: bytes, filename: 'recibo_${job.id}.pdf');
    } catch (error) {
      if (context.mounted) showMessage(context, friendlyError(error));
    }
  }

  Future<void> _updateStatus(BuildContext context, String action) async {
    if (action == 'edit') {
      await showEditServiceSheet(context, controller, job);
      return;
    }
    try {
      await controller.updateJobStatus(job.id, action);
    } catch (error) {
      if (context.mounted) showMessage(context, friendlyError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusText = switch (job.status) {
      'completed' => 'Concluído',
      'cancelled' => 'Cancelado',
      _ => 'Em aberto',
    };

    return Card(child: ExpansionTile(
      key: PageStorageKey('job-${job.id}'),
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: scheme.primaryContainer,
        child: Text(job.iconEmoji.isEmpty ? '🔧' : job.iconEmoji,
            style: const TextStyle(fontSize: 23)),
      ),
      title: Row(children: [
        Expanded(child: Text(
          job.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        )),
        PopupMenuButton<String>(
          tooltip: 'Ações do serviço',
          onSelected: (action) => _updateStatus(context, action),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit',
                child: Text('Editar serviço')),
            PopupMenuItem(value: 'open',
                child: Text('Marcar em aberto')),
            PopupMenuItem(value: 'completed',
                child: Text('Marcar concluído')),
            PopupMenuItem(value: 'cancelled',
                child: Text('Cancelar serviço')),
          ],
          icon: const Icon(Icons.more_vert),
        ),
      ]),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(job.clientName, maxLines: 1,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text(
            '${Money.format(job.priceCents)} • $statusText',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (job.providerMaterialsCents > 0) ...[
            const SizedBox(height: 3),
            Text('Lucro estimado: ${Money.format(job.estimatedNetCents)}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: job.estimatedNetCents >= 0
                    ? scheme.primary : scheme.error,
                fontWeight: FontWeight.w800)),
          ],
        ],
      ),
      childrenPadding: const EdgeInsets.fromLTRB(15, 0, 15, 14),
      children: [
        const Divider(height: 1),
        if (job.category.isNotEmpty)
          _detail(Icons.category_outlined, 'Categoria', job.category),
        if (job.notes.isNotEmpty)
          _detail(Icons.notes_outlined, 'Descrição', job.notes),
        if (job.scheduledAt != null)
          _detail(Icons.calendar_month_outlined, 'Data prevista',
            DateFormat('dd/MM/yyyy').format(
              DateTime.fromMillisecondsSinceEpoch(job.scheduledAt!))),
        if (job.location.isNotEmpty)
          _detail(Icons.location_on_outlined, 'Local', job.location),
        if (job.materials.isNotEmpty)
          _detail(Icons.inventory_2_outlined, 'Observações de materiais', job.materials),
        if (job.materialItems.isNotEmpty) ...[
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Peças do serviço',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800)),
          ),
          for (final item in job.materialItems)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Text(item.payer == 'provider' ? '🧰' : '📦',
                style: const TextStyle(fontSize: 21)),
              title: Text(item.name),
              subtitle: Text(
                '${(item.quantityMilli / 1000).toStringAsFixed(2)} un. • '
                '${item.payer == 'provider' ? 'Prestador' : 'Cliente'}'
                '${item.recorded ? ' • Saída lançada' : ''}'),
              trailing: Text(Money.format(item.totalCents),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
        ],
        if (job.materialItems.isNotEmpty)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 9),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(children: [
              _moneyLine('Materiais do cliente',
                  job.clientMaterialsCents, scheme.onSurfaceVariant),
              const SizedBox(height: 8),
              _moneyLine('Saída prevista do prestador',
                  job.providerMaterialsCents, scheme.error),
              const Divider(height: 23),
              _moneyLine('Lucro líquido estimado',
                  job.estimatedNetCents, scheme.primary),
            ]),
          ),
        if (job.unrecordedProviderCostsCents > 0 &&
            job.status != 'cancelled')
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _confirmOutflow(context),
              icon: const Icon(Icons.receipt_long_outlined),
              label: Text('Registrar saída: '
                  '${Money.format(job.unrecordedProviderCostsCents)}'),
            ),
          ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text(
            'Recebido: ${Money.format(job.paidCents)}',
            style: theme.textTheme.bodySmall)),
          Expanded(child: Text(
            'Pendente: ${Money.format(job.outstandingCents)}',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.end)),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          OutlinedButton.icon(
            onPressed: () => _shareQuote(context),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Orçamento'),
          ),
          if (job.paidCents > 0)
            OutlinedButton.icon(
              onPressed: () => _shareReceipt(context),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Recibo'),
            ),
          if (job.status != 'cancelled' && job.outstandingCents > 0)
            FilledButton.tonalIcon(
              onPressed: () => showRegisterPaymentSheet(
                context, controller, job),
              icon: const Icon(Icons.payments_outlined),
              label: const Text('Receber'),
            ),
        ]),
      ],
    ));
  }


  Widget _moneyLine(String label, int amount, Color color) =>
      Row(children: [
        Expanded(child: Text(label)),
        Text(Money.format(amount),
          style: TextStyle(fontWeight: FontWeight.w800, color: color)),
      ]);

  Widget _detail(IconData icon, String title, String value) => ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, size: 21),
        title: Text(title),
        subtitle: Text(value),
      );
}

Future<void> showAddServiceSheet(
    BuildContext context, AppController controller) async {
  await Navigator.of(context).push<bool>(MaterialPageRoute(
    builder: (_) => ServiceFormPage(controller: controller),
  ));
}

Future<void> showEditServiceSheet(
    BuildContext context, AppController controller, JobRecord job) async {
  await Navigator.of(context).push<bool>(MaterialPageRoute(
    builder: (_) => ServiceFormPage(controller: controller, existing: job),
  ));
}

Future<void> showRegisterPaymentSheet(
    BuildContext context, AppController controller, JobRecord job) async {
  await Navigator.of(context).push<bool>(MaterialPageRoute(
    builder: (_) => ServicePaymentPage(controller: controller, job: job),
  ));
}
