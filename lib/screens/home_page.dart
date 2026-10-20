import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../app/design.dart';
import '../core/utils/money.dart';
import 'avatar_widgets.dart';
import 'common.dart';

/// Focused daily workspace: large typographic balance, cash-flow distinction
/// and tactile shortcuts. No fictional chart points or decorative fake data.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.navigateTo,
  });
  final AppController controller;
  final ValueChanged<int> navigateTo;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  ChartPeriod period = ChartPeriod.month;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final navigateTo = widget.navigateTo;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final received = controller.amountFor(period, 'income');
    final spent = controller.amountFor(period, 'expense');
    final materialSpent = controller.materialExpenseFor(period);
    final net = received - spent;
    final pending = controller.receivables;
    final active = controller.activeJobs;
    final waitingPayment = controller.jobs.where((job) =>
        job.outstandingCents > 0).length;
    final now = DateTime.now();
    final appointmentsToday = controller.jobs.where((job) {
      if (job.status != 'open' || job.scheduledAt == null) return false;
      final day = DateTime.fromMillisecondsSinceEpoch(job.scheduledAt!);
      return day.year == now.year && day.month == now.month &&
          day.day == now.day;
    }).length;
    final ratio = received + pending == 0
        ? 0.0 : received / (received + pending);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 7, 18, 32),
      children: [
        Row(children: [
          CustomerAvatar(
            name: controller.ownerName,
            emoji: controller.ownerAvatar,
            photoBase64: controller.ownerPhotoBase64,
            radius: 25),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SEU ESPAÇO DE TRABALHO',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: c.primary, fontWeight: FontWeight.w900,
                  letterSpacing: 1.25)),
              const SizedBox(height: 3),
              Text(controller.ownerName.isEmpty
                  ? 'Um bom dia de trabalho.'
                  : controller.ownerName,
                style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900),
                overflow: TextOverflow.ellipsis),
            ],
          )),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: c.primaryContainer.withAlpha(120),
              borderRadius: BorderRadius.circular(24)),
            child: Row(children: [
              const Icon(Icons.lock_outline, size: 13),
              const SizedBox(width: 4),
              Text('LOCAL', style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w900)),
            ]),
          ),
        ]),
        const SizedBox(height: 18),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<ChartPeriod>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ChartPeriod.week, label: Text('Semana')),
            ButtonSegment(value: ChartPeriod.month, label: Text('Mês')),
            ButtonSegment(value: ChartPeriod.year, label: Text('Ano')),
          ],
          selected: {period},
          onSelectionChanged: (values) => setState(() => period = values.first),
        ),
        ),
        const SizedBox(height: 14),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: OfDesign.deepTeal,
            borderRadius: BorderRadius.circular(25)),
          child: Stack(children: [
            Positioned(
              right: -80, top: -68,
              child: Container(
                height: 230, width: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withAlpha(14), width: 39)),
              ),
            ),
            Positioned(
              right: -19, bottom: -74,
              child: Container(
                height: 158, width: 158,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2C6B5E).withAlpha(180)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(23),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.bolt_rounded,
                      color: OfDesign.coral, size: 23),
                    const SizedBox(width: 6),
                    const Expanded(child: Text('RESULTADO DO PERÍODO',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Color(0xFFB9DECF),
                        fontSize: 11, fontWeight: FontWeight.w800,
                        letterSpacing: 2))),
                    const Icon(Icons.arrow_upward,
                      color: Color(0xFFB9DECF), size: 18),
                  ]),
                  const SizedBox(height: 18),
                  Row(children: [
                    const Expanded(child: Text('Lucro líquido registrado',
                      style: TextStyle(color: Colors.white70, fontSize: 14))),
                    ContextHelpButton(
                      key: const ValueKey('home_profit_help'),
                      title: 'Como é calculado o resultado?',
                      message: 'Resultado = valores recebidos menos despesas '
                          'pagas e registradas no período. '
                          'O saldo de pagamentos pendentes não entra no '
                          'resultado. A barra compara o recebido com o '
                          'recebido mais o saldo a receber.',
                      color: Colors.white70,
                    ),
                  ]),
                  const SizedBox(height: 5),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    child: FittedBox(
                      key: ValueKey('${period.name}-$net'),
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(Money.format(net),
                        style: const TextStyle(color: Colors.white,
                          fontWeight: FontWeight.w900, fontSize: 40,
                          letterSpacing: -1.6)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    const Text('Recebido',
                      style: TextStyle(color: Color(0xFFD8E7E0), fontSize: 12)),
                    const Spacer(),
                    Text(Money.format(received),
                      style: const TextStyle(color: Colors.white,
                        fontWeight: FontWeight.w800)),
                  ]),
                  const SizedBox(height: 15),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: LinearProgressIndicator(
                      value: ratio.clamp(0.0, 1.0).toDouble(),
                      minHeight: 6,
                      backgroundColor: Colors.white.withAlpha(39),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        OfDesign.coral)),
                  ),

                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 13),
        Row(children: [
          Expanded(child: _MiniLedger(
            icon: Icons.schedule_rounded,
            title: 'A receber (total)', amount: Money.format(pending),
            color: const Color(0xFFE29A55))),
          const SizedBox(width: 9),
          Expanded(child: _MiniLedger(
            icon: Icons.arrow_outward_rounded,
            title: 'Gastos registrados', amount: Money.format(spent),
            color: const Color(0xFF6DAA96),
            helpTitle: 'Detalhes das despesas',
            helpMessage: 'Materiais comprados: ${Money.format(materialSpent)}.\n'
                'Outras despesas: ${Money.format(spent - materialSpent)}.\n'
                'Total: ${Money.format(spent)}.',
          )),
        ]),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: Text('Vamos ao trabalho',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900))),
          Text('$active em aberto', style: theme.textTheme.labelMedium
              ?.copyWith(color: c.primary)),
        ]),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, constraints) {
          final narrow = constraints.maxWidth < 340;
          final tiles = <Widget>[
            _ActionTile(label: 'Clientes', icon: Icons.person_add_alt_1_rounded,
                number: '01', onTap: () => navigateTo(1)),
            _ActionTile(label: 'Serviços', icon: Icons.build_circle_outlined,
                number: '02', onTap: () => navigateTo(2)),
            _ActionTile(label: 'Finanças', icon: Icons.payments_outlined,
                number: '03', onTap: () => navigateTo(3)),
          ];
          if (narrow) {
            return Column(children: [
              for (final tile in tiles) ...[
                SizedBox(width: double.infinity, child: tile),
                const SizedBox(height: 9),
              ],
            ]);
          }
          return Row(children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0) const SizedBox(width: 9),
              Expanded(child: tiles[i]),
            ],
          ]);
        }),
        const SizedBox(height: 26),
        Row(children: [
          Expanded(child: Text('O que está acontecendo',
            maxLines: 2, overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900))),
          TextButton(
            onPressed: () => navigateTo(2),
            child: const Text('Ver pedidos →')),
        ]),
        if (appointmentsToday > 0)
          Card(child: ListTile(
            leading: const Icon(Icons.event_available_outlined),
            title: Text('$appointmentsToday serviço(s) previsto(s) para hoje'),
            subtitle: const Text('Veja seus compromissos em Pedidos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => navigateTo(2),
          )),
        if (waitingPayment > 0)
          Card(child: ListTile(
            leading: const Icon(Icons.pending_actions_outlined),
            title: Text('$waitingPayment pedido(s) com pagamento pendente'),
            subtitle: Text('Saldo total: ${Money.format(pending)}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => navigateTo(2),
          )),
        if (controller.jobs.isEmpty)
          const EmptyMessage(
            icon: Icons.handyman_outlined,
            title: 'Tudo começa com um serviço.',
            description: 'Registre o primeiro trabalho. '
              'Os valores exibidos aqui virão apenas dos seus dados.',
          )
        else
          for (final job in controller.jobs.where((j) => j.status == 'open').take(4))
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: c.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18)),
              child: InkWell(
                onTap: () => navigateTo(2),
                child: Row(children: [
                  Container(
                    height: 53, width: 53,
                    decoration: BoxDecoration(
                      color: c.primaryContainer.withAlpha(145),
                      borderRadius: BorderRadius.circular(16)),
                    child: Center(child: Text(job.iconEmoji,
                      style: const TextStyle(fontSize: 25)))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(job.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Text('${job.clientName} • Falta receber ${Money.format(job.outstandingCents)}',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall),
                    ],
                  )),
                  const SizedBox(width: 7),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(Money.format(job.priceCents),
                        style: const TextStyle(fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(job.status == 'completed' ? 'CONCLUÍDO'
                          : job.status == 'cancelled' ? 'CANCELADO' : 'EM ABERTO',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: c.primary, fontSize: 9,
                          fontWeight: FontWeight.w900)),
                    ],
                  ),
                ]),
              ),
            ),
      ],
    );
  }
}

class _MiniLedger extends StatelessWidget {
  const _MiniLedger({
    required this.title, required this.amount,
    required this.icon, required this.color,
    this.helpTitle, this.helpMessage,
  });
  final String? helpTitle;
  final String? helpMessage;
  final String title;
  final String amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(21)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(icon, color: color, size: 25),
          if (helpTitle != null && helpMessage != null) ...[
            const Spacer(),
            ContextHelpButton(
              key: const ValueKey('home_expenses_help'),
              title: helpTitle!,
              message: helpMessage!,
            ),
          ],
        ]),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(amount,
            style: const TextStyle(fontSize: 22,
              fontWeight: FontWeight.w900)),
        ),
      ],
    ),
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.label, required this.icon,
    required this.number, required this.onTap,
  });
  final String label;
  final String number;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(17),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary,
                size: 24),
              const Spacer(),
              Text(number, style: Theme.of(context).textTheme.labelSmall),
            ]),
            const SizedBox(height: 18),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12,
                fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    ),
  );
}
