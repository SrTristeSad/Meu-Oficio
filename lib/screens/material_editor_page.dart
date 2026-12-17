import 'package:flutter/material.dart';

import '../core/utils/money.dart';
import '../data/models.dart';
import 'common.dart';

/// Separate route, not a temporary dialog: controllers are disposed only
/// when the route is gone, avoiding the earlier modal lifecycle crash.
class MaterialEditorPage extends StatefulWidget {
  const MaterialEditorPage({super.key, this.existing});
  final JobMaterial? existing;
  @override
  State<MaterialEditorPage> createState() => _MaterialEditorPageState();
}

class _MaterialEditorPageState extends State<MaterialEditorPage> {
  final key = GlobalKey<FormState>();
  late final TextEditingController name;
  late final TextEditingController quantity;
  late final TextEditingController unitCost;
  late String payer;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    name = TextEditingController(text: item?.name ?? '');
    quantity = TextEditingController(
      text: item == null
          ? '1'
          : (item.quantityMilli % 1000 == 0
                ? '${item.quantityMilli ~/ 1000}'
                : (item.quantityMilli / 1000)
                      .toStringAsFixed(3)
                      .replaceAll('.', ',')
                      .replaceFirst(RegExp(r'0+$'), '')
                      .replaceFirst(RegExp(r',$'), '')),
    );
    unitCost = TextEditingController(
      text: item == null
          ? ''
          : '${item.unitPriceCents ~/ 100},${(item.unitPriceCents % 100).toString().padLeft(2, '0')}',
    );
    payer = item?.payer ?? 'provider';
  }

  @override
  void dispose() {
    name.dispose();
    quantity.dispose();
    unitCost.dispose();
    super.dispose();
  }

  int? _parseQuantity(String input) {
    final cleaned = input.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d{1,6}(?:\.\d{1,3})?$').hasMatch(cleaned)) return null;
    final pieces = cleaned.split('.');
    final whole = int.parse(pieces.first);
    final fraction = pieces.length == 1
        ? 0
        : int.parse(pieces.last.padRight(3, '0'));
    final milli = whole * 1000 + fraction;
    return milli > 0 && milli <= 100000000 ? milli : null;
  }

  void save() {
    if (!key.currentState!.validate()) return;
    final item = JobMaterial(
      id: widget.existing?.id,
      name: name.text.trim(),
      quantityMilli: _parseQuantity(quantity.text)!,
      unitPriceCents: Money.parseCents(unitCost.text)!,
      payer: payer,
      expenseEntryId: widget.existing?.expenseEntryId,
    );
    Navigator.pop(context, item);
  }

  @override
  Widget build(BuildContext context) {
    final locked = widget.existing?.recorded ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          locked
              ? 'Peça já lançada'
              : widget.existing == null
              ? 'Adicionar material'
              : 'Editar material',
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(18, 7, 18, 14),
        child: FilledButton.icon(
          onPressed: locked ? null : save,
          icon: const Icon(Icons.check),
          label: Text(locked ? 'Despesa já registrada' : 'Salvar peça'),
        ),
      ),
      body: Form(
        key: key,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              'O que será utilizado?',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 7),
            Text(
              'Cada peça tem custo e responsável. Você pode adicionar várias.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 22),
            TextFormField(
              controller: name,
              enabled: !locked,
              decoration: const InputDecoration(
                labelText: 'Nome da peça ou material *',
                hintText: 'Ex.: Resistência do chuveiro',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Dê um nome ao material'
                  : null,
            ),
            const SizedBox(height: 14),
            AdaptivePair(
              first: TextFormField(
                controller: quantity,
                enabled: !locked,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Quantidade *',
                  hintText: '1 ou 1,5',
                ),
                validator: (v) => _parseQuantity(v ?? '') == null
                    ? 'Quantidade inválida'
                    : null,
              ),
              second: TextFormField(
                controller: unitCost,
                enabled: !locked,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: r'Preço unitário (R$) *',
                  hintText: '25,90',
                ),
                validator: (v) =>
                    Money.parseCents(v ?? '') == null ? 'Valor inválido' : null,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Quem paga esta peça?',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'provider',
                    icon: Icon(Icons.handyman_outlined),
                    label: Text('Prestador'),
                  ),
                  ButtonSegment(
                    value: 'client',
                    icon: Icon(Icons.person_outline),
                    label: Text('Cliente'),
                  ),
                ],
                selected: {payer},
                onSelectionChanged: locked
                    ? null
                    : (value) => setState(() => payer = value.first),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              payer == 'provider'
                  ? 'A peça será descontada do lucro líquido estimado.'
                  : 'A peça será comprada pelo cliente e não reduzirá seu lucro.',
            ),
            if (locked)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Para modificar esta peça, estorne primeiro '
                  'a saída financeira correspondente.',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
