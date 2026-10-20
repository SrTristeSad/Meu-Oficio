import 'package:flutter/material.dart';
import 'package:intl/intl.dart';


import '../app/app_controller.dart';
import '../core/documents/pdf_documents.dart';
import '../core/documents/document_store.dart';
import '../core/utils/money.dart';
import '../data/models.dart';
import 'common.dart';
import 'service_form_page.dart';
import 'service_payment_page.dart';
import 'finance_entry_page.dart';
import 'pix_page.dart';
import 'service_template_page.dart';

class ServicesPage extends StatefulWidget {
  const ServicesPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  String search = '';
  String status = 'all';
  bool showCatalog = true;
  String catalogSearch = '';

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (showCatalog) return _catalog(controller);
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
        _modePicker(),
        const SizedBox(height: 18),
        Text('PEDIDOS DOS CLIENTES',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            letterSpacing: 1.45, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text('Cada cliente, um pedido.',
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
              Text('Pedidos registrados',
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
            label: const Text('Novo pedido'),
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
                ? 'Registre seu primeiro pedido'
                : 'Nenhum serviço encontrado',
            description: search.isEmpty && status == 'all'
                ? 'Escolha um serviço do catálogo ou crie um pedido avulso.'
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


  Widget _modePicker() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: SegmentedButton<bool>(
    segments: const [
      ButtonSegment(value: true, icon: Icon(Icons.grid_view_rounded),
          label: Text('Meus serviços')),
      ButtonSegment(value: false, icon: Icon(Icons.receipt_long_outlined),
          label: Text('Pedidos')),
    ],
    selected: {showCatalog},
    onSelectionChanged: (v) => setState(() => showCatalog = v.first),
    ),
  );

  Widget _catalog(AppController controller) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        _modePicker(),
        const SizedBox(height: 18),
        Text('Serviços que você oferece',
          style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900)),
        const SizedBox(height: 5),
        const Text('Cadastre cada tipo de serviço uma vez. Depois '
            'crie pedidos para Maria, João ou qualquer cliente '
            'sem preencher tudo de novo.'),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => Navigator.push(context,
            MaterialPageRoute<bool>(builder: (_) =>
              ServiceTemplatePage(controller: controller))),
          icon: const Icon(Icons.add), label: const Text('Cadastrar serviço'),
        ),
        const SizedBox(height: 11),
        OutlinedButton.icon(
          onPressed: () => showAddServiceSheet(context, controller),
          icon: const Icon(Icons.edit_note),
          label: const Text('Criar pedido avulso'),
        ),
        const SizedBox(height: 13),
        TextField(
          onChanged: (value) => setState(() => catalogSearch = value),
          decoration: const InputDecoration(
            hintText: 'Buscar no meu catálogo',
            prefixIcon: Icon(Icons.search_outlined),
          ),
        ),
        const SizedBox(height: 10),
        if (controller.templates.isEmpty)
          const EmptyMessage(
            icon: Icons.handyman_outlined,
            title: 'Seu catálogo começa aqui',
            description: 'Cadastre o que você faz e use o serviço '
                'quantas vezes precisar. Seus pedidos antigos '
                'continuam disponíveis na aba Pedidos.',
          ),
        for (final template in controller.templates.where((item) {
          final query = catalogSearch.trim().toLowerCase();
          return item.title.toLowerCase().contains(query) ||
              item.category.toLowerCase().contains(query);
        }))
          Card(child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              ListTile(
                leading: CircleAvatar(child: Text(template.iconEmoji)),
                title: Text(template.title,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${template.category} • '
                    '${Money.format(template.priceCents)} sugeridos'),
                trailing: IconButton(
                  tooltip: 'Editar serviço padrão',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => Navigator.push(context,
                    MaterialPageRoute<bool>(builder: (_) =>
                      ServiceTemplatePage(controller: controller,
                        existing: template))),
                ),
              ),
              Row(children: [
                Expanded(child: FilledButton.tonalIcon(
                  onPressed: () => Navigator.push(context,
                    MaterialPageRoute<bool>(builder: (_) =>
                      ServiceFormPage(controller: controller, template: template))),
                  icon: const Icon(Icons.person_add_alt),
                  label: const Text('Novo pedido de cliente'),
                )),
              ]),
            ]),
          )),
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

  Future<void> _saveDocument(BuildContext context, bool receipt) async {
    try {
      final store = const DocumentStore();
      final bytes = receipt
          ? await PdfDocuments.receipt(job,
              professionalName: controller.ownerName,
              businessName: controller.ownerBusiness,
              cnpj: controller.ownerCnpj,
               documentBrand: controller.documentBrand,
               documentFooter: controller.documentFooter,
               documentColor: controller.documentColor)
          : await PdfDocuments.quote(job,
              professionalName: controller.ownerName,
              businessName: controller.ownerBusiness,
              cnpj: controller.ownerCnpj,
               documentBrand: controller.documentBrand,
               documentFooter: controller.documentFooter,
               documentColor: controller.documentColor);
      final file = await store.save(
          '${receipt ? 'recibo' : 'orcamento'}_${job.id}.pdf', bytes);
      if (!context.mounted) return;
      final share = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Documento salvo'),
          content: const Text('O PDF foi guardado em Meu Ofício / Documentos. '
              'Deseja compartilhar agora?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Depois')),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialog, true),
              icon: const Icon(Icons.share),
              label: const Text('Compartilhar'),
            ),
          ],
        ),
      );
      if (share == true) await store.share(file);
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
          tooltip: 'Ações do pedido',
          onSelected: (action) => _updateStatus(context, action),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit',
                child: Text('Editar pedido')),
            PopupMenuItem(value: 'open',
                child: Text('Marcar em aberto')),
            PopupMenuItem(value: 'completed',
                child: Text('Marcar concluído')),
            PopupMenuItem(value: 'cancelled',
                child: Text('Cancelar pedido')),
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
          if (job.providerMaterialsCents > 0 || job.extraExpensesCents > 0) ...[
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
              if (job.extraExpensesCents > 0) ...[
                const SizedBox(height: 8),
                _moneyLine('Outros gastos registrados',
                    job.extraExpensesCents, scheme.error),
              ],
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
            onPressed: () => _saveDocument(context, false),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Orçamento'),
          ),
          if (job.outstandingCents > 0)
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => PixPage(
                  controller: controller, initialJobId: job.id))),
              icon: const Icon(Icons.qr_code_2_outlined),
              label: const Text('Cobrar Pix'),
            ),
          if (job.status != 'cancelled')
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => FinanceEntryPage(
                  controller: controller, initialJobId: job.id))),
              icon: const Icon(Icons.add_card_outlined),
              label: const Text('Registrar outro gasto'),
            ),
          if (job.paidCents > 0)
            OutlinedButton.icon(
              onPressed: () => _saveDocument(context, true),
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
