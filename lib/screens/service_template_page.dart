import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../core/utils/money.dart';
import '../data/models.dart';
import 'common.dart';
import 'material_editor_page.dart';

/// A catalog service is reusable. It is not an invoice, order or payment.
class ServiceTemplatePage extends StatefulWidget {
  const ServiceTemplatePage({super.key, required this.controller, this.existing});
  final AppController controller;
  final ServiceTemplate? existing;

  @override
  State<ServiceTemplatePage> createState() => _ServiceTemplatePageState();
}

class _ServiceTemplatePageState extends State<ServiceTemplatePage> {
  final keyForm = GlobalKey<FormState>();
  late final TextEditingController title;
  late final TextEditingController price;
  late final TextEditingController notes;
  late final TextEditingController category;
  late String iconEmoji;
  late List<JobMaterial> items;
  bool busy = false;

  static const suggested = <String>[
    'Geral', 'Elétrica', 'Hidráulica', 'Pintura', 'Construção',
    'Limpeza', 'Jardinagem', 'Informática', 'Manutenção',
    'Montagem', 'Transporte', 'Mecânica', 'Beleza', 'Culinária',
    'Fotografia', 'Educação', 'Reparos', 'Instalação', 'Outros',
  ];

  @override
  void initState() {
    super.initState();
    final old = widget.existing;
    title = TextEditingController(text: old?.title ?? '');
    price = TextEditingController(text: old == null ? '' :
        Money.format(old.priceCents).replaceAll('R\$', '').trim());
    notes = TextEditingController(text: old?.notes ?? '');
    category = TextEditingController(text: old?.category ?? 'Geral');
    iconEmoji = old?.iconEmoji ?? '🔧';
    items = old?.materialItems.map((e) => JobMaterial(
      name: e.name, quantityMilli: e.quantityMilli,
      unitPriceCents: e.unitPriceCents, payer: e.payer,
    )).toList() ?? [];
  }

  @override
  void dispose() {
    title.dispose();
    price.dispose();
    notes.dispose();
    category.dispose();
    super.dispose();
  }

  Future<void> editMaterial([int? index]) async {
    final item = await Navigator.push<JobMaterial>(context,
        MaterialPageRoute(builder: (_) => MaterialEditorPage(
          existing: index == null ? null : items[index])));
    if (item == null || !mounted) return;
    setState(() {
      if (index == null) {
        items.add(item);
      } else {
        items[index] = item;
      }
    });
  }

  Future<void> save() async {
    if (busy || !keyForm.currentState!.validate()) return;
    final cents = Money.parseCents(price.text);
    if (cents == null) return;
    setState(() => busy = true);
    try {
      await widget.controller.saveTemplate(
        id: widget.existing?.id,
        title: title.text, priceCents: cents,
        notes: notes.text, category: category.text,
        iconEmoji: iconEmoji, materials: '',
        materialItems: items,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        showMessage(context, friendlyError(e));
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expense = items.where((e) => e.payer == 'provider')
        .fold<int>(0, (sum, e) => sum + e.totalCents);
    final money = Money.parseCents(price.text) ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null
          ? 'Serviço que ofereço' : 'Editar serviço do catálogo')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(14),
        child: FilledButton.icon(
          onPressed: busy ? null : save,
          icon: const Icon(Icons.save_outlined),
          label: Text(busy ? 'Salvando...' : 'Salvar no meu catálogo'),
        ),
      ),
      body: Form(
        key: keyForm,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Cadastre uma vez e utilize em muitos pedidos. '
                'Cada cliente poderá ter um preço combinado diferente.'),
            const SizedBox(height: 15),
            TextFormField(
              controller: title,
              decoration: const InputDecoration(
                  labelText: 'Nome do serviço *',
                  prefixIcon: Icon(Icons.handyman_outlined)),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Informe o serviço' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                  labelText: 'Preço sugerido (R\$) *',
                  prefixIcon: Icon(Icons.attach_money)),
              validator: (v) => Money.parseCents(v ?? '') == null
                  ? 'Informe o preço' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: category,
              decoration: const InputDecoration(
                labelText: 'Categoria',
                prefixIcon: Icon(Icons.category_outlined)),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final item in {...suggested,
                    ...widget.controller.customCategories})
                  Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: ActionChip(
                      label: Text(item),
                      onPressed: () => setState(() => category.text = item),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: notes,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Descrição padrão',
                  prefixIcon: Icon(Icons.notes_outlined)),
            ),
            const SizedBox(height: 14),
            Text('Ícone do serviço', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final emoji in const [
                '🔧','⚡','🚿','🧹','🎨','💻','🌿','🔨','🪛',
                '🧱','🚗','📷','🍳','✂️','🛠️','💡','📦',
              ])
                ChoiceChip(
                  label: Text(emoji, style: const TextStyle(fontSize: 23)),
                  selected: emoji == iconEmoji,
                  onSelected: (_) => setState(() => iconEmoji = emoji),
                ),
            ]),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: Text('Materiais sugeridos',
                style: theme.textTheme.titleMedium)),
              OutlinedButton.icon(onPressed: () => editMaterial(),
                  icon: const Icon(Icons.add), label: const Text('Adicionar')),
            ]),
            const Text('São apenas sugestões. Você pode mudar tudo '
                'ao criar um pedido para cada cliente.'),
            for (var i = 0; i < items.length; i++)
              ListTile(
                title: Text(items[i].name),
                subtitle: Text(items[i].payer == 'client'
                    ? 'Cliente compra' : 'Você compra'),
                trailing: IconButton(
                    onPressed: () => setState(() => items.removeAt(i)),
                    icon: const Icon(Icons.delete_outline)),
                onTap: () => editMaterial(i),
              ),
            const Divider(),
            ListTile(
              title: const Text('Lucro estimado por pedido'),
              subtitle: const Text('Preço sugerido menos os materiais '
                  'que você prevê comprar'),
              trailing: Text(Money.format(money - expense),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            const Text('Alterar este cadastro não muda pedidos antigos '
                'nem seus pagamentos.'),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
