import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/extensions/plugin_contract.dart';
import '../../core/extensions/ui_plugin.dart';
import '../../data/models.dart';

/// Free, offline agenda: reads existing jobs without changing their status.
class AgendaPlugin implements OfUiPlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
    id: 'oficio.agenda',
    displayName: 'Agenda de serviços',
    description: 'Veja compromissos de hoje, próximos serviços e atrasos.',
    version: '1.0.0',
    requestedCapabilities: {PluginCapability.readServices},
    minCoreApiVersion: 1,
  );

  @override
  Future<void> activate(PluginContext context) async {
    await context.readServices();
  }

  @override
  Widget buildPage(PluginContext data) => _AgendaPage(data: data);
}

class _AgendaPage extends StatefulWidget {
  const _AgendaPage({required this.data});
  final PluginContext data;

  @override
  State<_AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<_AgendaPage> {
  late Future<List<JobRecord>> _jobs = widget.data.readServices();

  void _reload() => setState(() => _jobs = widget.data.readServices());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agenda de serviços'),
        actions: [IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Atualizar agenda', onPressed: _reload)]),
      body: FutureBuilder<List<JobRecord>>(
        future: _jobs,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Não foi possível consultar a agenda. '
                'Verifique as permissões do plugin.'),
            ));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final today = DateUtils.dateOnly(DateTime.now());
          final jobs = snapshot.data!.where((j) =>
              j.status == 'open' && j.scheduledAt != null).toList()
            ..sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));
          final overdue = <JobRecord>[];
          final scheduledToday = <JobRecord>[];
          final next = <JobRecord>[];
          for (final job in jobs) {
            final date = DateUtils.dateOnly(
                DateTime.fromMillisecondsSinceEpoch(job.scheduledAt!));
            if (date.isBefore(today)) {
              overdue.add(job);
            } else if (date == today) {
              scheduledToday.add(job);
            } else {
              next.add(job);
            }
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
            children: [
              Text('Meus compromissos',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              const Text('Organizado pelos pedidos existentes. '
                'Nenhum agendamento é enviado para a internet.'),
              const SizedBox(height: 18),
              _countCard(Icons.today_outlined, 'Hoje', scheduledToday.length),
              _countCard(Icons.warning_amber_outlined,
                  'Atrasados', overdue.length),
              _countCard(Icons.event_outlined,
                  'Próximos', next.length),
              const SizedBox(height: 16),
              if (jobs.isEmpty)
                const Card(child: Padding(
                  padding: EdgeInsets.all(22),
                  child: Text('Nenhum serviço agendado. '
                    'Defina uma data ao criar ou editar um pedido.'))),
              if (overdue.isNotEmpty)
                _section('Precisam de atenção', overdue),
              if (scheduledToday.isNotEmpty)
                _section('Agendados para hoje', scheduledToday),
              if (next.isNotEmpty)
                _section('Próximos serviços', next),
            ],
          );
        },
      ),
    );
  }

  Widget _countCard(IconData icon, String label, int count) => Card(
    child: ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: Text('$count', style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold)),
    ),
  );

  Widget _section(String title, List<JobRecord> jobs) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 9),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.bold)),
      ),
      for (final job in jobs)
        Card(child: ListTile(
          leading: const Icon(Icons.handyman_outlined),
          title: Text(job.title),
          subtitle: Text('${job.clientName} · '
              '${DateFormat('dd/MM/yyyy').format(
                DateTime.fromMillisecondsSinceEpoch(job.scheduledAt!))}'),
          isThreeLine: false,
        )),
    ],
  );
}
