import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../app/app_controller.dart';
import '../core/utils/money.dart';
import '../core/documents/pdf_documents.dart';
import '../data/models.dart';
import 'common.dart';

class FinancePage extends StatefulWidget {
  const FinancePage({super.key, required this.controller});
  final AppController controller;

  @override
  State<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<FinancePage> {
  ChartPeriod period = ChartPeriod.month;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final colors = Theme.of(context).colorScheme;
    final chart = controller.chart(period);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Movimentações e resultados',
              style: Theme.of(context).textTheme.bodyMedium),
          FilledButton.icon(
            onPressed: () => showAddEntrySheet(context, controller),
            icon: const Icon(Icons.add),
            label: const Text('Lançar'),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: MetricTile(
            title: 'Recebido no mês', value: controller.monthIncome,
            icon: Icons.south_west_rounded, highlight: true)),
          Expanded(child: MetricTile(
            title: 'Despesas do mês', value: controller.monthExpense,
            icon: Icons.north_east_rounded)),
        ]),
        const SizedBox(height: 8),
        Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Resultado do mês',
                style: TextStyle(color: colors.onSurfaceVariant)),
            const SizedBox(height: 5),
            Text(Money.format(controller.monthResult),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Recebido menos despesas. Valores ainda pendentes '
                'não entram neste resultado.',
              style: Theme.of(context).textTheme.bodySmall),
          ]),
        )),
        const SizedBox(height: 20),
        Text('Evolução financeira',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        SegmentedButton<ChartPeriod>(
          segments: const [
            ButtonSegment(value: ChartPeriod.week, label: Text('Semana')),
            ButtonSegment(value: ChartPeriod.month, label: Text('Mês')),
            ButtonSegment(value: ChartPeriod.year, label: Text('Ano')),
          ],
          selected: {period},
          onSelectionChanged: (selected) {
            setState(() => period = selected.first);
          },
        ),
        const SizedBox(height: 12),
        Card(child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
          child: Column(children: [
            _SimpleChart(points: chart),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const _Legend(color: Color(0xFF137A76), label: 'Receitas'),
              const SizedBox(width: 18),
              _Legend(color: colors.tertiary, label: 'Despesas'),
            ]),
          ]),
        )),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            try {
              final bytes = await PdfDocuments.financeReport(
                  period: period, points: chart, entries: controller.entries);
              await Printing.sharePdf(
                bytes: bytes, filename: 'relatorio_meu_oficio.pdf');
            } catch (error) {
              if (context.mounted) showMessage(context, friendlyError(error));
            }
          },
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text('Compartilhar relatório em PDF'),
        ),
        const SizedBox(height: 15),
        Text('Lançamentos recentes',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (controller.entries.isEmpty)
          const EmptyMessage(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Nenhum lançamento ainda',
            description: 'Registre um pagamento recebido ou uma despesa. '
                'Os gráficos serão atualizados automaticamente.',
          )
        else
          ...controller.entries.take(30).map((entry) => Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Icon(entry.type == 'income'
                    ? Icons.south_west : Icons.north_east)),
              title: Text(
                entry.note.isEmpty
                  ? (entry.type == 'income' ? 'Recebimento' : 'Despesa')
                  : entry.note,
                style: TextStyle(decoration:
                  entry.isVoid ? TextDecoration.lineThrough : null)),
              subtitle: Text(entry.isVoid
                  ? 'Estornado: ${entry.voidReason}'
                  : DateFormat('dd/MM/yyyy').format(
                      DateTime.fromMillisecondsSinceEpoch(entry.createdAt))),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(
                  '${entry.type == 'income' ? '+' : '-'}${Money.format(entry.amountCents)}',
                  style: TextStyle(
                    decoration: entry.isVoid ? TextDecoration.lineThrough : null,
                    color: entry.type == 'income'
                        ? const Color(0xFF137A76) : colors.error,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                IconButton(
                  tooltip: 'Estornar lançamento',
                  onPressed: entry.isVoid ? null : () =>
                      showVoidEntryDialog(context, controller, entry),
                  icon: const Icon(Icons.undo_outlined, size: 19),
                ),
              ]),
            ),
          )),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 10, height: 10,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
    const SizedBox(width: 5),
    Text(label, style: Theme.of(context).textTheme.labelSmall),
  ]);
}

/// Small built-in chart, no chart package or internet required.
class _SimpleChart extends StatelessWidget {
  const _SimpleChart({required this.points});
  final List<ChartPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxValue = points.fold<int>(1, (largest, p) =>
        math.max(largest, math.max(p.income, p.expense)));
    final expenseColor = Theme.of(context).colorScheme.tertiary;
    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final point in points)
            Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                SizedBox(height: 126, child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(child: Container(
                      height: point.income == 0 ? 0.0 : math.max(2.0, 124.0 * point.income / maxValue),
                      decoration: const BoxDecoration(
                        color: Color(0xFF137A76),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    )),
                    const SizedBox(width: 2),
                    Flexible(child: Container(
                      height: point.expense == 0 ? 0.0 : math.max(2.0, 124.0 * point.expense / maxValue),
                      decoration: BoxDecoration(
                        color: expenseColor,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                    )),
                  ],
                )),
                const SizedBox(height: 7),
                Text(point.label,
                  style: Theme.of(context).textTheme.labelSmall,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1),
              ]),
            )),
        ],
      ),
    );
  }
}

Future<void> showAddEntrySheet(
    BuildContext context, AppController controller) async {
  final amount = TextEditingController();
  final note = TextEditingController();
  var type = 'income';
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
            Text('Novo lançamento',
              style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 14),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'income', label: Text('Receita')),
                ButtonSegment(value: 'expense', label: Text('Despesa')),
              ],
              selected: {type},
              onSelectionChanged: (s) => setModalState(() => type = s.first),
            ),
            const SizedBox(height: 14),
            TextField(controller: amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Valor (R\$) *', hintText: '150,00')),
            const SizedBox(height: 12),
            TextField(controller: note,
              decoration: const InputDecoration(
                labelText: 'Descrição', hintText: 'Ex.: Compra de material')),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: busy ? null : () async {
                final cents = Money.parseCents(amount.text);
                if (cents == null || cents <= 0) {
                  showMessage(sheetContext, 'Informe um valor positivo.');
                  return;
                }
                setModalState(() => busy = true);
                try {
                  await controller.addEntry(type, cents, note.text);
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                  if (context.mounted) showMessage(context, 'Lançamento salvo.');
                } catch (error) {
                  if (sheetContext.mounted) {
                    showMessage(sheetContext, friendlyError(error));
                    setModalState(() => busy = false);
                  }
                }
              },
              child: Text(busy ? 'Salvando...' : 'Salvar lançamento'),
            ),
          ],
        )),
      ),
    ),
  );
  amount.dispose();
  note.dispose();
}


Future<void> showVoidEntryDialog(
    BuildContext context, AppController controller, FinanceEntry entry) async {
  final reason = TextEditingController();
  var busy = false;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title: const Text('Corrigir lançamento'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('O valor ${Money.format(entry.amountCents)} não será apagado. '
            'Ficará marcado como estornado, preservando o histórico.'),
          const SizedBox(height: 12),
          TextField(controller: reason, autofocus: true,
            decoration: const InputDecoration(labelText: 'Motivo da correção')),
        ]),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: busy ? null : () async {
              setState(() => busy = true);
              try {
                await controller.voidEntry(entry.id, reason.text);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) {
                  showMessage(context, 'Lançamento estornado com histórico.');
                }
              } catch (error) {
                if (dialogContext.mounted) {
                  setState(() => busy = false);
                  showMessage(dialogContext, friendlyError(error));
                }
              }
            },
            child: const Text('Confirmar estorno'),
          ),
        ],
      ),
    ),
  );
  reason.dispose();
}
