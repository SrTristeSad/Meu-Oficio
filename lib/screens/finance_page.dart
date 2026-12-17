import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/documents/document_store.dart';

import '../app/app_controller.dart';
import '../core/utils/money.dart';
import '../core/documents/pdf_documents.dart';
import '../data/models.dart';
import 'common.dart';
import 'finance_entry_page.dart';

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
        AdaptivePair(
          equal: false,
          minWidth: 135,
          first: Text(
            'Movimentações e resultados',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          second: FilledButton.icon(
            onPressed: () => showAddEntrySheet(context, controller),
            icon: const Icon(Icons.add),
            label: const Text('Lançar'),
          ),
        ),
        const SizedBox(height: 14),
        AdaptivePair(
          minWidth: 135,
          first: MetricTile(
            title: 'Recebido no mês',
            value: controller.monthIncome,
            icon: Icons.south_west_rounded,
            highlight: true,
          ),
          second: MetricTile(
            title: 'Despesas do mês',
            value: controller.monthExpense,
            icon: Icons.north_east_rounded,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Resultado do mês',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ),
                    const ContextHelpButton(
                      key: ValueKey('finance_result_help'),
                      title: 'Resultado financeiro',
                      message:
                          'O resultado mensal considera o dinheiro '
                          'recebido menos as despesas pagas e registradas '
                          'no mês. Valores a receber não entram no cálculo.',
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  Money.format(controller.monthResult),
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Evolução financeira',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<ChartPeriod>(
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
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
            child: Column(
              children: [
                _SimpleChart(points: chart),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 18,
                  children: [
                    _Legend(color: colors.primary, label: 'Receitas'),
                    _Legend(color: colors.tertiary, label: 'Despesas'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            try {
              final bytes = await PdfDocuments.financeReport(
                period: period,
                points: chart,
                entries: controller.entries,
                professionalName: controller.ownerName,
                businessName: controller.ownerBusiness,
                cnpj: controller.ownerCnpj,
                documentBrand: controller.documentBrand,
                documentFooter: controller.documentFooter,
                documentColor: controller.documentColor,
                documentLayout: controller.documentLayout,
                documentLogoBase64: controller.documentLogoBase64,
              );
              final file = await const DocumentStore().save(
                'relatorio_meu_oficio.pdf',
                bytes,
              );
              if (!context.mounted) return;
              final share = await showDialog<bool>(
                context: context,
                builder: (dialog) => AlertDialog(
                  title: const Text('Relatório salvo'),
                  content: const Text(
                    'O relatório está na pasta pública '
                    'Documentos/Meu Ofício do celular. '
                    'Deseja compartilhar também?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: const Text('Depois'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: const Text('Compartilhar'),
                    ),
                  ],
                ),
              );
              if (share == true) await const DocumentStore().share(file);
            } catch (error) {
              if (context.mounted) showMessage(context, friendlyError(error));
            }
          },
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text('Salvar relatório PDF'),
        ),
        const SizedBox(height: 15),
        Text(
          'Lançamentos recentes',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (controller.entries.isEmpty)
          const EmptyMessage(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Nenhum lançamento ainda',
            description:
                'Registre um pagamento recebido ou uma despesa. '
                'Os gráficos serão atualizados automaticamente.',
          )
        else
          ...controller.entries
              .take(30)
              .map(
                (entry) => Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Icon(
                        entry.type == 'income'
                            ? Icons.south_west
                            : Icons.north_east,
                      ),
                    ),
                    title: Text(
                      entry.note.isEmpty
                          ? (entry.type == 'income' ? 'Recebimento' : 'Despesa')
                          : entry.note,
                      style: TextStyle(
                        decoration: entry.isVoid
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.isVoid
                              ? 'Estornado: ${entry.voidReason}'
                              : DateFormat('dd/MM/yyyy').format(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    entry.createdAt,
                                  ),
                                ),
                        ),
                        Text(
                          '${entry.type == 'income' ? '+' : '-'}${Money.format(entry.amountCents)}',
                          style: TextStyle(
                            decoration: entry.isVoid
                                ? TextDecoration.lineThrough
                                : null,
                            color: entry.type == 'income'
                                ? colors.primary
                                : colors.error,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    trailing: IconButton(
                      tooltip: 'Estornar lançamento',
                      onPressed: entry.isVoid
                          ? null
                          : () =>
                                showVoidEntryDialog(context, controller, entry),
                      icon: const Icon(Icons.undo_outlined, size: 19),
                    ),
                  ),
                ),
              ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 5),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}

/// Small built-in chart, no chart package or internet required.
class _SimpleChart extends StatelessWidget {
  const _SimpleChart({required this.points});
  final List<ChartPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxValue = points.fold<int>(
      1,
      (largest, p) => math.max(largest, math.max(p.income, p.expense)),
    );
    final colors = Theme.of(context).colorScheme;
    final labelSize = MediaQuery.textScalerOf(context).scale(12);
    return LayoutBuilder(
      builder: (context, constraints) {
        final chartWidth = math.max(
          constraints.maxWidth,
          points.length * math.max(24.0, labelSize * 3),
        );
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: chartWidth.toDouble(),
            height: 140 + labelSize * 2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final point in points)
                  Expanded(
                    child: Semantics(
                      container: true,
                      label:
                          '${point.label}: receitas ${Money.format(point.income)}, despesas ${Money.format(point.expense)}',
                      child: ExcludeSemantics(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: 126,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Container(
                                        height: point.income == 0
                                            ? 0.0
                                            : math.max(
                                                2.0,
                                                124.0 * point.income / maxValue,
                                              ),
                                        decoration: BoxDecoration(
                                          color: colors.primary,
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                top: Radius.circular(4),
                                              ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Flexible(
                                      child: Container(
                                        height: point.expense == 0
                                            ? 0.0
                                            : math.max(
                                                2.0,
                                                124.0 *
                                                    point.expense /
                                                    maxValue,
                                              ),
                                        decoration: BoxDecoration(
                                          color: colors.tertiary,
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                top: Radius.circular(4),
                                              ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                point.label,
                                style: Theme.of(context).textTheme.labelSmall,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> showAddEntrySheet(
  BuildContext context,
  AppController controller,
) async {
  await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => FinanceEntryPage(controller: controller)),
  );
}

Future<void> showVoidEntryDialog(
  BuildContext context,
  AppController controller,
  FinanceEntry entry,
) async {
  await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => VoidEntryPage(controller: controller, entry: entry),
    ),
  );
}
