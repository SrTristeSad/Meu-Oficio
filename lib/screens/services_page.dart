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

enum OrderFilter {
  all('Todos'),
  today('Hoje'),
  pending('A receber'),
  open('Em aberto'),
  completed('Concluídos'),
  cancelled('Cancelados');

  const OrderFilter(this.label);
  final String label;

  bool matches(JobRecord job, DateTime now) => switch (this) {
    all => true,
    today =>
      job.status == 'open' &&
          job.scheduledAt != null &&
          DateUtils.isSameDay(
            DateTime.fromMillisecondsSinceEpoch(job.scheduledAt!),
            now,
          ),
    pending => job.outstandingCents > 0,
    open || completed || cancelled => job.status == name,
  };
}

class ServicesPage extends StatefulWidget {
  const ServicesPage({
    super.key,
    required this.controller,
    this.initialFilter = OrderFilter.all,
    this.initialJobId,
  });

  final OrderFilter initialFilter;
  final int? initialJobId;

  final AppController controller;

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  final search = TextEditingController();
  final catalogSearch = TextEditingController();
  late OrderFilter filter = widget.initialFilter;
  late int? focusedId = widget.initialJobId;
  bool showCatalog = false;
  int page = 0;
  static const pageSize = 40;

  @override
  void dispose() {
    search.dispose();
    catalogSearch.dispose();
    super.dispose();
  }

  void _resetOrders() {
    search.clear();
    setState(() {
      filter = OrderFilter.all;
      page = 0;
      focusedId = null;
      showCatalog = false;
    });
  }

  Future<void> _newOrder([ServiceTemplate? template]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ServiceFormPage(controller: widget.controller, template: template),
      ),
    );
    if (mounted && saved == true) _resetOrders();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (showCatalog) return _catalog(controller);
    final needle = search.text.trim().toLowerCase();
    final now = DateTime.now();
    final jobs = controller.jobs.where((job) {
      final matches = focusedId == null
          ? filter.matches(job, now)
          : job.id == focusedId;
      return matches &&
          (job.title.toLowerCase().contains(needle) ||
              job.clientName.toLowerCase().contains(needle) ||
              job.category.toLowerCase().contains(needle));
    }).toList();

    final lastPage = jobs.isEmpty ? 0 : (jobs.length - 1) ~/ pageSize;
    final currentPage = page.clamp(0, lastPage).toInt();
    return ListView(
      key: const ValueKey('orders_list'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _modePicker(),
        const SizedBox(height: 12),
        AdaptivePair(
          equal: false,
          minWidth: 130,
          first: Text(
            focusedId != null ? 'Detalhes' : 'Pedidos (${jobs.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          second: FilledButton.icon(
            key: const ValueKey('service_create'),
            onPressed: () => _newOrder(),
            icon: const Icon(Icons.add),
            label: const Text('Novo pedido'),
          ),
        ),
        const SizedBox(height: 10),
        if (focusedId != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _resetOrders,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Ver todos os pedidos'),
            ),
          )
        else ...[
          TextField(
            key: const ValueKey('order_search'),
            controller: search,
            onChanged: (_) => setState(() => page = 0),
            decoration: InputDecoration(
              labelText: 'Buscar pedido ou cliente',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpar busca',
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() {
                        search.clear();
                        page = 0;
                      }),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final option in OrderFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChoiceChip(
                      label: Text(option.label),
                      selected: filter == option,
                      onSelected: (_) => setState(() {
                        filter = option;
                        page = 0;
                      }),
                    ),
                  ),
              ],
            ),
          ),
        ],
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
        if (jobs.isEmpty)
          EmptyMessage(
            icon: Icons.handyman_outlined,
            title:
                needle.isEmpty && filter == OrderFilter.all && focusedId == null
                ? 'Registre seu primeiro pedido'
                : 'Nenhum pedido encontrado',
            description:
                needle.isEmpty && filter == OrderFilter.all && focusedId == null
                ? 'Escolha um serviço do catálogo ou crie um pedido avulso.'
                : 'Experimente outro filtro ou limpe a busca.',
          )
        else
          for (final job in jobs.skip(currentPage * pageSize).take(pageSize))
            _ServiceCard(
              key: ValueKey(job.id),
              job: job,
              expanded: focusedId != null,
              controller: controller,
            ),
      ],
    );
  }

  Widget _modePicker() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: SegmentedButton<bool>(
      segments: const [
        ButtonSegment(
          value: false,
          icon: Icon(Icons.receipt_long_outlined),
          label: Text('Pedidos'),
        ),
        ButtonSegment(
          value: true,
          icon: Icon(Icons.grid_view_rounded),
          label: Text('Catálogo'),
        ),
      ],
      selected: {showCatalog},
      onSelectionChanged: (v) => setState(() => showCatalog = v.first),
    ),
  );

  Widget _catalog(AppController controller) {
    final theme = Theme.of(context);
    return ListView(
      key: const ValueKey('catalog_list'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        _modePicker(),
        const SizedBox(height: 18),
        Text(
          'Serviços que você oferece',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 11),
        FilledButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<bool>(
              builder: (_) => ServiceTemplatePage(controller: controller),
            ),
          ),
          icon: const Icon(Icons.add),
          label: const Text('Cadastrar serviço'),
        ),
        const SizedBox(height: 11),
        OutlinedButton.icon(
          onPressed: () => _newOrder(),
          icon: const Icon(Icons.edit_note),
          label: const Text('Criar pedido avulso'),
        ),
        const SizedBox(height: 13),
        TextField(
          controller: catalogSearch,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Buscar no meu catálogo',
            prefixIcon: Icon(Icons.search_outlined),
          ),
        ),
        const SizedBox(height: 10),
        if (controller.templates.isEmpty)
          const EmptyMessage(
            icon: Icons.handyman_outlined,
            title: 'Seu catálogo começa aqui',
            description:
                'Cadastre o que você faz e use o serviço '
                'quantas vezes precisar. Seus pedidos antigos '
                'continuam disponíveis na aba Pedidos.',
          ),
        for (final template in controller.templates.where((item) {
          final query = catalogSearch.text.trim().toLowerCase();
          return item.title.toLowerCase().contains(query) ||
              item.category.toLowerCase().contains(query);
        }))
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(child: Text(template.iconEmoji)),
                    title: Text(
                      template.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${template.category} • '
                      '${Money.format(template.priceCents)} sugeridos',
                    ),
                    trailing: IconButton(
                      tooltip: 'Editar serviço padrão',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<bool>(
                          builder: (_) => ServiceTemplatePage(
                            controller: controller,
                            existing: template,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => _newOrder(template),
                          icon: const Icon(Icons.person_add_alt),
                          label: const Text('Novo pedido de cliente'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    super.key,
    required this.job,
    required this.expanded,
    required this.controller,
  });

  final JobRecord job;
  final bool expanded;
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
          ? await PdfDocuments.receipt(
              job,
              professionalName: controller.ownerName,
              businessName: controller.ownerBusiness,
              cnpj: controller.ownerCnpj,
              documentBrand: controller.documentBrand,
              documentFooter: controller.documentFooter,
              documentColor: controller.documentColor,
              documentLayout: controller.documentLayout,
              documentLogoBase64: controller.documentLogoBase64,
            )
          : await PdfDocuments.quote(
              job,
              professionalName: controller.ownerName,
              businessName: controller.ownerBusiness,
              cnpj: controller.ownerCnpj,
              documentBrand: controller.documentBrand,
              documentFooter: controller.documentFooter,
              documentColor: controller.documentColor,
              documentLayout: controller.documentLayout,
              documentLogoBase64: controller.documentLogoBase64,
            );
      final file = await store.save(
        '${receipt ? 'recibo' : 'orcamento'}_${job.id}.pdf',
        bytes,
      );
      if (!context.mounted) return;
      final share = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Documento salvo'),
          content: const Text(
            'O PDF está na pasta pública Documentos/Meu Ofício '
            'do celular. Deseja compartilhar também?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Depois'),
            ),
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

    return Card(
      child: ExpansionTile(
        key: PageStorageKey('job-${job.id}-$expanded'),
        initiallyExpanded: expanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 10),
        leading: MediaQuery.sizeOf(context).width < 360
            ? null
            : CircleAvatar(
                radius: 21,
                backgroundColor: scheme.primaryContainer,
                child: Text(
                  job.iconEmoji.isEmpty ? '🔧' : job.iconEmoji,
                  style: const TextStyle(fontSize: 23),
                ),
              ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                job.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Ações do pedido',
              onSelected: (action) => _updateStatus(context, action),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Editar pedido')),
                PopupMenuItem(value: 'open', child: Text('Marcar em aberto')),
                PopupMenuItem(
                  value: 'completed',
                  child: Text('Marcar concluído'),
                ),
                PopupMenuItem(
                  value: 'cancelled',
                  child: Text('Cancelar pedido'),
                ),
              ],
              icon: const Icon(Icons.more_vert),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(job.clientName, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(
              '${Money.format(job.priceCents)} • $statusText',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (job.status != 'cancelled')
              Text(
                job.outstandingCents > 0
                    ? 'Falta receber ${Money.format(job.outstandingCents)}'
                    : 'Sem saldo a receber',
                style: theme.textTheme.labelLarge,
              ),
            if (job.outstandingCents > 0)
              TextButton.icon(
                onPressed: () =>
                    showRegisterPaymentSheet(context, controller, job),
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Receber'),
              ),
            if (job.scheduledAt != null)
              Text(
                DateFormat(
                  'dd/MM/yyyy',
                ).format(DateTime.fromMillisecondsSinceEpoch(job.scheduledAt!)),
              ),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(15, 0, 15, 14),
        children: [
          const Divider(height: 1),
          if (job.materialItems.isEmpty && job.extraExpensesCents > 0)
            _moneyLine('Lucro estimado', job.estimatedNetCents, scheme.primary),
          if (job.category.isNotEmpty)
            _detail(Icons.category_outlined, 'Categoria', job.category),
          if (job.notes.isNotEmpty)
            _detail(Icons.notes_outlined, 'Descrição', job.notes),
          if (job.location.isNotEmpty)
            _detail(Icons.location_on_outlined, 'Local', job.location),
          if (job.materials.isNotEmpty)
            _detail(
              Icons.inventory_2_outlined,
              'Observações de materiais',
              job.materials,
            ),
          if (job.materialItems.isNotEmpty) ...[
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Peças do serviço',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            for (final item in job.materialItems)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Text(
                  item.payer == 'provider' ? '🧰' : '📦',
                  style: const TextStyle(fontSize: 21),
                ),
                title: Text(item.name),
                subtitle: Text(
                  '${(item.quantityMilli / 1000).toStringAsFixed(2)} un. • '
                  '${item.payer == 'provider' ? 'Prestador' : 'Cliente'}'
                  '${item.recorded ? ' • Saída lançada' : ''}\n'
                  '${Money.format(item.totalCents)}',
                ),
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
              child: Column(
                children: [
                  _moneyLine(
                    'Materiais do cliente',
                    job.clientMaterialsCents,
                    scheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 8),
                  _moneyLine(
                    'Saída prevista do prestador',
                    job.providerMaterialsCents,
                    scheme.error,
                  ),
                  if (job.extraExpensesCents > 0) ...[
                    const SizedBox(height: 8),
                    _moneyLine(
                      'Outros gastos registrados',
                      job.extraExpensesCents,
                      scheme.error,
                    ),
                  ],
                  const Divider(height: 23),
                  _moneyLine(
                    'Lucro líquido estimado',
                    job.estimatedNetCents,
                    scheme.primary,
                  ),
                ],
              ),
            ),
          if (job.unrecordedProviderCostsCents > 0 && job.status != 'cancelled')
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _confirmOutflow(context),
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(
                  'Registrar saída: '
                  '${Money.format(job.unrecordedProviderCostsCents)}',
                ),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recebido: ${Money.format(job.paidCents)}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              Expanded(
                child: Text(
                  'Pendente: ${Money.format(job.outstandingCents)}',
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: () => _saveDocument(context, false),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Orçamento'),
              ),
              if (job.outstandingCents > 0)
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) =>
                          PixPage(controller: controller, initialJobId: job.id),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_2_outlined),
                  label: const Text('Cobrar Pix'),
                ),
              if (job.status != 'cancelled')
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => FinanceEntryPage(
                        controller: controller,
                        initialJobId: job.id,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.add_card_outlined),
                  label: const Text('Registrar outro gasto'),
                ),
              if (job.paidCents > 0)
                OutlinedButton.icon(
                  onPressed: () => _saveDocument(context, true),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('Recibo'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _moneyLine(String label, int amount, Color color) => AdaptivePair(
    minWidth: 125,
    first: Text(label),
    second: Text(
      Money.format(amount),
      style: TextStyle(fontWeight: FontWeight.w800, color: color),
    ),
  );

  Widget _detail(IconData icon, String title, String value) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, size: 21),
    title: Text(title),
    subtitle: Text(value),
  );
}

Future<void> showEditServiceSheet(
  BuildContext context,
  AppController controller,
  JobRecord job,
) async {
  await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => ServiceFormPage(controller: controller, existing: job),
    ),
  );
}

Future<void> showRegisterPaymentSheet(
  BuildContext context,
  AppController controller,
  JobRecord job,
) async {
  await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => ServicePaymentPage(controller: controller, job: job),
    ),
  );
}
