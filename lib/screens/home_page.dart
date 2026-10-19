import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../app/design.dart';
import '../core/utils/money.dart';
import 'common.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.navigateTo,
  });

  final AppController controller;
  final ValueChanged<int> navigateTo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nameStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.bold,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        Text('Seu negócio em um só lugar',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: OfDesign.deepTeal,
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(children: [
                Icon(Icons.trending_up_rounded, color: Colors.white70),
                SizedBox(width: 9),
                Text('Recebido neste mês',
                  style: TextStyle(color: Colors.white70)),
              ]),
              const SizedBox(height: 10),
              Text(Money.format(controller.monthIncome),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              Text('Resultado após despesas: ${Money.format(controller.monthResult)}',
                style: const TextStyle(color: Colors.white)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: MetricTile(title: 'A receber',
              value: controller.receivables, icon: Icons.schedule_outlined)),
          Expanded(
            child: MetricTile(title: 'Despesas do mês',
              value: controller.monthExpense, icon: Icons.north_east_rounded)),
        ]),
        const SizedBox(height: 18),
        Text('Ações rápidas', style: nameStyle),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _Action(
            icon: Icons.person_add_alt_1_outlined,
            label: 'Clientes',
            onTap: () => navigateTo(1))),
          Expanded(child: _Action(
            icon: Icons.add_task_outlined,
            label: 'Serviços',
            onTap: () => navigateTo(2))),
          Expanded(child: _Action(
            icon: Icons.payments_outlined,
            label: 'Recebimentos',
            onTap: () => navigateTo(3))),
        ]),
        const SizedBox(height: 23),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Serviços recentes', style: nameStyle),
          TextButton(onPressed: () => navigateTo(2),
            child: const Text('Ver todos')),
        ]),
        if (controller.jobs.isEmpty)
          const EmptyMessage(
            icon: Icons.work_outline,
            title: 'Seu primeiro serviço começa aqui',
            description: 'Cadastre um cliente e registre um trabalho. '
                'Os resultados aparecerão automaticamente.',
          )
        else
          ...controller.jobs.take(3).map((job) => Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Text(job.iconEmoji,
                  style: const TextStyle(fontSize: 23)),
              ),
              title: Text(job.title),
              subtitle: Text(job.clientName),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Money.format(job.priceCents),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(job.status == 'completed' ? 'Concluído'
                      : job.status == 'cancelled' ? 'Cancelado' : 'Em aberto',
                    style: theme.textTheme.labelSmall),
                ],
              ),
              onTap: () => navigateTo(2),
            ),
          )),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ExpandedlessCard(icon: icon, label: label, onTap: onTap);
  }
}

class ExpandedlessCard extends StatelessWidget {
  const ExpandedlessCard({
    super.key, required this.icon, required this.label, required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 4),
          child: Column(children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 9),
            Text(label, style: Theme.of(context).textTheme.labelSmall,
              textAlign: TextAlign.center),
          ]),
        ),
      ),
    );
  }
}
