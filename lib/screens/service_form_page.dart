import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app/app_controller.dart';
import '../core/utils/money.dart';
import '../data/models.dart';
import 'avatar_widgets.dart';
import 'client_form_page.dart';
import 'common.dart';
import 'material_editor_page.dart';

class ServiceFormPage extends StatefulWidget {
  const ServiceFormPage({
    super.key,
    required this.controller,
    this.existing,
    this.template,
    this.initialClientId,
  });

  final AppController controller;
  final JobRecord? existing;
  final ServiceTemplate? template;
  final int? initialClientId;

  @override
  State<ServiceFormPage> createState() => _ServiceFormPageState();
}

class _ServiceFormPageState extends State<ServiceFormPage> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController title;
  late final TextEditingController price;
  late final TextEditingController notes;
  late final TextEditingController materials;
  late final TextEditingController location;
  int? clientId;
  int? selectedTemplateId;
  int? scheduledAt;
  late String iconEmoji;
  late String category;
  late List<JobMaterial> materialItems;
  bool busy = false;
  bool detailsOpen = false;
  bool materialsOpen = false;

  static const icons = <String>[
    '🔧',
    '⚡',
    '🪛',
    '🧹',
    '🎨',
    '💻',
    '📱',
    '🏠',
    '🚗',
    '🌿',
    '🚰',
    '🧰',
    '📦',
    '🔨',
    '🛠️',
    '🪴',
    '💡',
    '🚿',
    '🧱',
    '📷',
  ];
  static const categories = <String>[
    'Geral',
    'Manutenção',
    'Elétrica',
    'Hidráulica',
    'Limpeza',
    'Construção',
    'Pintura',
    'Informática',
    'Jardinagem',
    'Transporte',
    'Montagem',
    'Mecânica',
    'Beleza',
    'Culinária',
    'Fotografia',
    'Educação',
    'Outros',
  ];

  @override
  void initState() {
    super.initState();
    final original = widget.existing;
    final template = widget.template;
    title = TextEditingController(
      text: original?.title ?? template?.title ?? '',
    );
    final cents = original?.priceCents ?? template?.priceCents;
    price = TextEditingController(
      text: cents == null
          ? ''
          : '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}',
    );
    price.addListener(_onPriceChanged);
    notes = TextEditingController(
      text: original?.notes ?? template?.notes ?? '',
    );
    materials = TextEditingController(
      text: original?.materials ?? template?.materials ?? '',
    );
    location = TextEditingController(text: original?.location ?? '');
    clientId = original?.clientId ?? widget.initialClientId;
    selectedTemplateId = original?.templateId ?? widget.template?.id;
    scheduledAt = original?.scheduledAt;
    iconEmoji = original?.iconEmoji ?? template?.iconEmoji ?? '🔧';
    materialItems = original != null
        ? List<JobMaterial>.from(original.materialItems)
        : (template?.materialItems
                  .map(
                    (e) => JobMaterial(
                      name: e.name,
                      quantityMilli: e.quantityMilli,
                      unitPriceCents: e.unitPriceCents,
                      payer: e.payer,
                    ),
                  )
                  .toList() ??
              []);
    category = original?.category ?? template?.category ?? 'Geral';
  }

  void _onPriceChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    title.dispose();
    price.removeListener(_onPriceChanged);
    price.dispose();
    notes.dispose();
    materials.dispose();
    location.dispose();
    super.dispose();
  }

  Future<void> chooseIcon() async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ícone do serviço'),
        content: SingleChildScrollView(
          child: EmojiChooser(
            choices: icons,
            value: iconEmoji,
            onSelected: (value) => Navigator.pop(dialogContext, value),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
    if (chosen != null && mounted) {
      setState(() => iconEmoji = chosen);
    }
  }

  Future<void> selectDate() async {
    final current = scheduledAt == null
        ? DateTime.now()
        : DateTime.fromMillisecondsSinceEpoch(scheduledAt!);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Data prevista para o serviço',
    );
    if (picked != null && mounted) {
      setState(
        () => scheduledAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          12,
        ).millisecondsSinceEpoch,
      );
    }
  }

  Future<void> openMaterial([int? index]) async {
    final selected = await Navigator.push<JobMaterial>(
      context,
      MaterialPageRoute(
        builder: (_) => MaterialEditorPage(
          existing: index == null ? null : materialItems[index],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        if (index == null) {
          materialItems.add(selected);
        } else {
          materialItems[index] = selected;
        }
      });
    }
  }

  int get providerCost => materialItems
      .where((item) => item.payer == 'provider')
      .fold(0, (int sum, item) => sum + item.totalCents);

  int get clientCost => materialItems
      .where((item) => item.payer == 'client')
      .fold(0, (int sum, item) => sum + item.totalCents);

  Widget _costTile(String title, int cents, IconData icon, Color color) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 9),
            Text(title, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 3),
            FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                Money.format(cents),
                style: TextStyle(
                  color: color,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );

  Future<void> save() async {
    if (busy || !formKey.currentState!.validate()) return;
    final priceCents = Money.parseCents(price.text);
    if (priceCents == null) {
      showMessage(context, 'Informe um valor válido, como 250,00.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.controller.saveServiceProfile(
        id: widget.existing?.id,
        title: title.text,
        priceCents: priceCents,
        clientId: clientId,
        templateId: selectedTemplateId,
        notes: notes.text,
        materials: materials.text,
        location: location.text,
        iconEmoji: iconEmoji,
        category: category,
        scheduledAt: scheduledAt,
        materialItems: List.unmodifiable(materialItems),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        showMessage(context, friendlyError(error));
        setState(() => busy = false);
      }
    }
  }

  Widget field({
    Key? fieldKey,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      key: fieldKey,
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
      ),
      validator: validator,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.existing != null;
    final selectedClient = widget.controller.clients.where(
      (c) => c.id == clientId,
    );
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Editar pedido' : 'Novo pedido')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          key: const ValueKey('service_submit'),
          onPressed: busy ? null : save,
          icon: busy
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check),
          label: Text(
            busy
                ? 'Salvando...'
                : (isEditing ? 'Salvar alterações' : 'Criar pedido'),
          ),
        ),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          key: const ValueKey('service_form_list'),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 25),
          children: [
            if (!isEditing && widget.controller.templates.isNotEmpty) ...[
              DropdownButtonFormField<int?>(
                key: ValueKey('template-$selectedTemplateId'),
                initialValue: selectedTemplateId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Usar catálogo (opcional)',
                  prefixIcon: Icon(Icons.grid_view_outlined),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Pedido avulso'),
                  ),
                  for (final template in widget.controller.templates)
                    DropdownMenuItem<int?>(
                      value: template.id,
                      child: Text(
                        template.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (id) {
                  setState(() {
                    selectedTemplateId = id;
                    if (id == null) return;
                    final service = widget.controller.templates.firstWhere(
                      (template) => template.id == id,
                    );
                    title.text = service.title;
                    price.text =
                        '${service.priceCents ~/ 100},'
                        '${(service.priceCents % 100).toString().padLeft(2, '0')}';
                    notes.text = service.notes;
                    materials.text = service.materials;
                    iconEmoji = service.iconEmoji;
                    category = service.category;
                    materialItems = service.materialItems
                        .map(
                          (material) => JobMaterial(
                            name: material.name,
                            quantityMilli: material.quantityMilli,
                            unitPriceCents: material.unitPriceCents,
                            payer: material.payer,
                          ),
                        )
                        .toList();
                  });
                },
              ),
              const SizedBox(height: 15),
            ],
            field(
              fieldKey: const ValueKey('service_name_input'),
              controller: title,
              label: 'Nome do serviço *',
              icon: Icons.handyman_outlined,
              hint: 'Ex.: Conserto de chuveiro',
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Informe o nome do serviço'
                  : null,
            ),
            field(
              fieldKey: const ValueKey('service_price_input'),
              controller: price,
              label: r'Valor cobrado (R$) *',
              icon: Icons.payments_outlined,
              hint: '250,00',
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              validator: (value) => Money.parseCents(value ?? '') == null
                  ? 'Informe o valor em reais'
                  : null,
            ),
            const SizedBox(height: 4),
            DropdownButtonFormField<int?>(
              key: ValueKey('client-$clientId'),
              initialValue: clientId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Cliente (opcional)',
                prefixIcon: selectedClient.isEmpty
                    ? const Icon(Icons.person_outline)
                    : Padding(
                        padding: const EdgeInsets.all(8),
                        child: StoredClientAvatar(
                          client: selectedClient.first,
                          repository: widget.controller.repository,
                          radius: 16,
                        ),
                      ),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Sem cliente'),
                ),
                for (final client in widget.controller.clients)
                  DropdownMenuItem<int?>(
                    value: client.id,
                    child: Text(client.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => clientId = value),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        final before = widget.controller.clients
                            .map((e) => e.id)
                            .toSet();
                        final created = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) =>
                                ClientFormPage(controller: widget.controller),
                          ),
                        );
                        if (mounted && created == true) {
                          final newer = widget.controller.clients.where(
                            (e) => !before.contains(e.id),
                          );
                          setState(() {
                            if (newer.isNotEmpty) clientId = newer.first.id;
                          });
                        }
                      },
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Cadastrar novo cliente'),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: AdaptivePair(
                  minWidth: 135,
                  first: Row(
                    children: [
                      const Icon(Icons.calendar_month_outlined),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          scheduledAt == null
                              ? 'Data prevista'
                              : DateFormat('dd/MM/yyyy').format(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    scheduledAt!,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                  second: Wrap(
                    alignment: WrapAlignment.end,
                    children: [
                      if (scheduledAt != null)
                        IconButton(
                          tooltip: 'Remover data',
                          onPressed: () => setState(() => scheduledAt = null),
                          icon: const Icon(Icons.close),
                        ),
                      TextButton(
                        onPressed: selectDate,
                        child: const Text('Definir'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              key: const ValueKey('order_details'),
              initiallyExpanded: detailsOpen,
              onExpansionChanged: (open) => detailsOpen = open,
              tilePadding: EdgeInsets.zero,
              title: const Text('Detalhes do pedido'),
              subtitle: const Text('Descrição, local, categoria e ícone'),
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : chooseIcon,
                  icon: Text(iconEmoji),
                  label: const Text('Trocar ícone'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey('category-$category'),
                  initialValue: category,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Categoria',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: [
                    for (final item in <String>{
                      ...categories,
                      ...widget.controller.customCategories,
                      category,
                    })
                      DropdownMenuItem(value: item, child: Text(item)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => category = value);
                  },
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () async {
                      final input = TextEditingController();
                      final value = await showDialog<String>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Nova categoria'),
                          content: TextField(
                            controller: input,
                            decoration: const InputDecoration(
                              hintText: 'Ex.: Soldagem',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancelar'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(ctx, input.text),
                              child: const Text('Adicionar'),
                            ),
                          ],
                        ),
                      );
                      if (value == null || !mounted) return;
                      try {
                        await widget.controller.addCategory(value);
                        if (mounted) setState(() => category = value.trim());
                      } catch (error) {
                        if (context.mounted) {
                          showMessage(context, friendlyError(error));
                        }
                      }
                    },
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('Criar categoria'),
                  ),
                ),
                const SizedBox(height: 14),
                field(
                  controller: notes,
                  label: 'Descrição do trabalho',
                  icon: Icons.description_outlined,
                  hint: 'O que será feito? Qual o problema do cliente?',
                  maxLines: 3,
                ),
                field(
                  controller: location,
                  label: 'Local do atendimento',
                  icon: Icons.location_on_outlined,
                  hint: 'Endereço ou local do serviço',
                  maxLines: 2,
                ),
              ],
            ),
            ExpansionTile(
              key: const ValueKey('order_materials'),
              initiallyExpanded: materialsOpen,
              onExpansionChanged: (open) => materialsOpen = open,
              tilePadding: EdgeInsets.zero,
              title: const Text('Peças e materiais'),
              subtitle: Text(
                materialItems.isEmpty
                    ? 'Adicionar itens e calcular custos'
                    : '${materialItems.length} item(ns) • Custo próprio ${Money.format(providerCost)}',
              ),
              children: [
                if (materials.text.isNotEmpty)
                  ExpansionTile(
                    title: const Text('Anotações antigas de materiais'),
                    subtitle: const Text(
                      'Texto livre salvo antes da lista de peças',
                    ),
                    children: [
                      field(
                        controller: materials,
                        label: 'Notas anteriores de materiais',
                        icon: Icons.notes_outlined,
                        maxLines: 3,
                      ),
                    ],
                  ),

                FilledButton.tonalIcon(
                  onPressed: busy ? null : () => openMaterial(),
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar peça'),
                ),
                const SizedBox(height: 10),
                for (var i = 0; i < materialItems.length; i++)
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          materialItems[i].payer == 'provider' ? '🧰' : '📦',
                        ),
                      ),
                      title: Text(materialItems[i].name),
                      subtitle: Text(
                        '${(materialItems[i].quantityMilli / 1000).toStringAsFixed(2)} × '
                        '${Money.format(materialItems[i].unitPriceCents)}'
                        '\n${materialItems[i].payer == 'provider' ? 'Pago pelo prestador' : 'Pago pelo cliente'}'
                        '${materialItems[i].recorded ? ' • Saída registrada' : ''}'
                        '\nTotal: ${Money.format(materialItems[i].totalCents)}',
                      ),
                      trailing: materialItems[i].recorded
                          ? null
                          : IconButton(
                              tooltip: 'Remover material',
                              onPressed: () =>
                                  setState(() => materialItems.removeAt(i)),
                              icon: const Icon(Icons.close),
                            ),
                      onTap: () => openMaterial(i),
                    ),
                  ),
                const SizedBox(height: 13),
                AdaptivePair(
                  minWidth: 135,
                  first: _costTile(
                    'Saída prevista',
                    providerCost,
                    Icons.south_west_rounded,
                    theme.colorScheme.error,
                  ),
                  second: _costTile(
                    'Lucro estimado',
                    (Money.parseCents(price.text) ?? 0) - providerCost,
                    Icons.trending_up,
                    theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Material comprado pelo cliente: ${Money.format(clientCost)}. '
                  'O preço combinado não muda automaticamente. Não é despesa do prestador. A saída no Financeiro só será '
                  'registrada quando você confirmar a compra.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
