import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../core/utils/money.dart';
import '../data/models.dart';
import 'common.dart';

class FinanceEntryPage extends StatefulWidget {
  const FinanceEntryPage({
    super.key,
    required this.controller,
    this.initialJobId,
  });
  final AppController controller;
  final int? initialJobId;

  @override
  State<FinanceEntryPage> createState() => _FinanceEntryPageState();
}

class _FinanceEntryPageState extends State<FinanceEntryPage> {
  final amount = TextEditingController();
  final note = TextEditingController();
  late String type;
  int? jobId;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    jobId = widget.initialJobId;
    type = jobId == null ? 'income' : 'expense';
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    final cents = Money.parseCents(amount.text);
    if (cents == null || cents <= 0) {
      showMessage(context, 'Informe um valor positivo, como 100,50.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.controller.addEntry(
        type,
        cents,
        note.text,
        jobId: type == 'expense' ? jobId : null,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        showMessage(context, friendlyError(error));
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Novo lançamento')),
    body: ListView(
      padding: const EdgeInsets.all(19),
      children: [
        Text(
          'Tipo de movimentação',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'income',
                label: Text('Receita'),
                icon: Icon(Icons.south_west),
              ),
              ButtonSegment(
                value: 'expense',
                label: Text('Despesa'),
                icon: Icon(Icons.north_east),
              ),
            ],
            selected: {type},
            onSelectionChanged: (selected) => setState(() {
              type = selected.first;
              if (type == 'income') jobId = null;
            }),
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: r'Valor (R$) *',
            hintText: '150,00',
            prefixIcon: Icon(Icons.payments_outlined),
          ),
        ),
        const SizedBox(height: 13),
        TextField(
          controller: note,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Descrição / motivo',
            hintText: 'Ex.: Material, mão de obra, adiantamento...',
            prefixIcon: Icon(Icons.notes_outlined),
          ),
        ),
        const SizedBox(height: 12),
        if (type == 'expense') ...[
          DropdownButtonFormField<int?>(
            key: ValueKey('expense-order-$jobId'),
            initialValue:
                widget.controller.jobs.any(
                  (job) => job.id == jobId && job.status != 'cancelled',
                )
                ? jobId
                : null,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Vincular gasto a um pedido (opcional)',
              prefixIcon: Icon(Icons.assignment_outlined),
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Despesa geral do negócio'),
              ),
              for (final job in widget.controller.jobs.where(
                (j) => j.status != 'cancelled',
              ))
                DropdownMenuItem<int?>(
                  value: job.id,
                  child: Text(
                    '${job.clientName} · ${job.title}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) => setState(() => jobId = id),
          ),
          const SizedBox(height: 9),
          const Text(
            'O gasto vinculado reduz o lucro estimado do pedido. '
            'Não altera o preço combinado com o cliente.',
          ),
        ] else
          const Text(
            'Receita geral não quita um pedido. '
            'Para registrar pagamento do cliente, abra o pedido e toque em Receber.',
          ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: busy ? null : save,
          icon: const Icon(Icons.check_circle_outline),
          label: Text(busy ? 'Salvando...' : 'Salvar lançamento'),
        ),
      ],
    ),
  );
}

class VoidEntryPage extends StatefulWidget {
  const VoidEntryPage({
    super.key,
    required this.controller,
    required this.entry,
  });
  final AppController controller;
  final FinanceEntry entry;

  @override
  State<VoidEntryPage> createState() => _VoidEntryPageState();
}

class _VoidEntryPageState extends State<VoidEntryPage> {
  final reason = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await widget.controller.voidEntry(widget.entry.id, reason.text);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        showMessage(context, friendlyError(error));
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Corrigir lançamento')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Valor registrado',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  Money.format(widget.entry.amountCents),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 9),
                const Text(
                  'O lançamento não será apagado. '
                  'Ficará marcado como estornado e fora dos totais, '
                  'preservando o histórico.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 17),
        TextField(
          controller: reason,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Motivo do estorno *',
            hintText: 'Ex.: Valor registrado incorretamente',
            prefixIcon: Icon(Icons.notes_outlined),
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: busy ? null : save,
          icon: const Icon(Icons.undo_outlined),
          label: Text(busy ? 'Estornando...' : 'Confirmar estorno'),
        ),
      ],
    ),
  );
}
