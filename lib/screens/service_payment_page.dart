import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../core/utils/money.dart';
import '../data/models.dart';
import 'common.dart';

class ServicePaymentPage extends StatefulWidget {
  const ServicePaymentPage({
    super.key, required this.controller, required this.job,
  });

  final AppController controller;
  final JobRecord job;

  @override
  State<ServicePaymentPage> createState() => _ServicePaymentPageState();
}

class _ServicePaymentPageState extends State<ServicePaymentPage> {
  late final TextEditingController amount;
  bool checkedBank = false;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final cents = widget.job.outstandingCents;
    amount = TextEditingController(
      text: '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}',
    );
  }

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !checkedBank) return;
    final cents = Money.parseCents(amount.text);
    if (cents == null || cents <= 0) {
      showMessage(context, 'Informe um valor de pagamento válido.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.controller.registerPayment(widget.job.id, cents);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar pagamento')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Text(job.iconEmoji, style: const TextStyle(fontSize: 46)),
                const SizedBox(height: 8),
                Text(job.title,
                  style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                Text('Total do serviço: ${Money.format(job.priceCents)}'),
                Text('Já recebido: ${Money.format(job.paidCents)}'),
                const SizedBox(height: 6),
                Text('Saldo em aberto: ${Money.format(job.outstandingCents)}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              ]),
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(
                decimal: true),
            decoration: const InputDecoration(
              labelText: r'Valor recebido (R$)',
              prefixIcon: Icon(Icons.payments_outlined),
            ),
          ),
          const SizedBox(height: 12),
          Card(child: CheckboxListTile(
            value: checkedBank,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Confirmei que recebi o dinheiro'),
            subtitle: const Text(
              'Confira o crédito no banco ou o dinheiro em mãos. '
              'Este aplicativo não verifica pagamentos automaticamente.'),
            onChanged: busy ? null : (v) =>
                setState(() => checkedBank = v ?? false),
          )),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: busy || !checkedBank ? null : save,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(busy ? 'Registrando...' : 'Confirmar recebimento'),
          ),
        ],
      ),
    );
  }
}
