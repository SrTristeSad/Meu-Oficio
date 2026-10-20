import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../app/app_controller.dart';
import '../core/pix/pix_payload.dart';
import '../core/utils/money.dart';
import 'common.dart';
import 'proofs_page.dart';

class PixPage extends StatefulWidget {
  const PixPage({
    super.key, required this.controller, this.initialJobId,
  });
  final AppController controller;
  final int? initialJobId;

  @override
  State<PixPage> createState() => _PixPageState();
}

class _PixPageState extends State<PixPage> {
  final keyInput = TextEditingController();
  final nameInput = TextEditingController();
  final cityInput = TextEditingController();
  final valueInput = TextEditingController();
  int? selectedJobId;
  String? payload;
  bool creating = false;
  bool editingPix = true;

  @override
  void initState() {
    super.initState();
    selectedJobId = widget.initialJobId;
    if (selectedJobId != null) {
      final matched = widget.controller.jobs.where(
          (job) => job.id == selectedJobId);
      if (matched.isNotEmpty && matched.first.outstandingCents > 0) {
        final cents = matched.first.outstandingCents;
        valueInput.text =
            '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';
      }
    }
    _load();
  }

  Future<void> _load() async {
    final repo = widget.controller.repository;
    final values = await Future.wait([
      repo.getSetting('pix_key'),
      repo.getSetting('pix_name'),
      repo.getSetting('pix_city'),
    ]);
    if (mounted) {
      setState(() {
        keyInput.text = values[0];
        nameInput.text = values[1].isEmpty
            ? widget.controller.ownerName : values[1];
        cityInput.text = values[2].isEmpty
            ? widget.controller.ownerCity : values[2];
        editingPix = values[0].isEmpty || values[1].isEmpty || values[2].isEmpty;
      });
    }
  }

  @override
  void dispose() {
    keyInput.dispose();
    nameInput.dispose();
    cityInput.dispose();
    valueInput.dispose();
    super.dispose();
  }

  void _chooseJob(int? id) {
    final match = widget.controller.jobs.where((job) => job.id == id);
    setState(() {
      selectedJobId = id;
      payload = null;
      if (match.isNotEmpty && match.first.outstandingCents > 0) {
        final cents = match.first.outstandingCents;
        valueInput.text =
            '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';
      } else {
        valueInput.clear();
      }
    });
  }

  Future<void> _generate() async {
    if (creating) return;
    final rawValue = valueInput.text.trim();
    final amount = rawValue.isEmpty ? null : Money.parseCents(rawValue);
    if (rawValue.isNotEmpty && (amount == null || amount <= 0)) {
      showMessage(context, 'Informe um valor positivo, como 50,00.');
      return;
    }
    String code;
    try {
      code = PixPayload.generate(
        key: keyInput.text, merchantName: nameInput.text,
        city: cityInput.text, amountCents: amount,
      );
    } catch (error) {
      showMessage(context, friendlyError(error));
      return;
    }
    setState(() => creating = true);
    try {
      final repo = widget.controller.repository;
      await repo.setSetting('pix_key', keyInput.text);
      await repo.setSetting('pix_name', nameInput.text);
      await repo.setSetting('pix_city', cityInput.text);
      if (mounted) {
        setState(() {
          payload = code;
          editingPix = false;
        });
      }
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Cobrança Pix')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: c.primary, borderRadius: BorderRadius.circular(23)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.qr_code_2, color: Colors.white, size: 35),
                const SizedBox(height: 12),
                Text('Seu dinheiro. Sua chave Pix.',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white, fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                const Text('O código vai diretamente para sua conta. '
                  'Não cobramos nem intermediamos o pagamento.',
                  style: TextStyle(color: Colors.white)),
              ]),
          ),
          const SizedBox(height: 17),
          if (!editingPix)
            Card(child: ListTile(
              leading: const Icon(Icons.verified_outlined),
              title: const Text('Sua chave Pix está pronta'),
              subtitle: Text(keyInput.text,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: TextButton(
                onPressed: () => setState(() => editingPix = true),
                child: const Text('Editar')),
            )),
          if (editingPix) ...[
          TextField(
            controller: keyInput,
            decoration: const InputDecoration(
              labelText: 'Sua chave Pix *',
              hintText: 'E-mail, telefone +55 ou chave aleatória',
              prefixIcon: Icon(Icons.key_outlined)),
            onChanged: (_) => setState(() => payload = null),
          ),
          const SizedBox(height: 6),
          const Text('Por privacidade, use e-mail, telefone, CNPJ ou chave '
              'aleatória. CPF não é aceito como chave neste aplicativo.'),
          const SizedBox(height: 11),
          TextField(
            controller: nameInput,
            decoration: const InputDecoration(
              labelText: 'Nome do recebedor *',
              prefixIcon: Icon(Icons.person_outline)),
            onChanged: (_) => setState(() => payload = null),
          ),
          const SizedBox(height: 11),
          TextField(
            controller: cityInput,
            decoration: const InputDecoration(
              labelText: 'Cidade *',
              prefixIcon: Icon(Icons.location_city_outlined)),
            onChanged: (_) => setState(() => payload = null),
          ),
          const SizedBox(height: 13),
          ],
          const SizedBox(height: 12),
          Text('Escolha um pedido para preencher automaticamente o saldo a receber.'),
          DropdownButtonFormField<int?>(
            initialValue: selectedJobId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Pedido do cliente (opcional)',
              prefixIcon: Icon(Icons.handyman_outlined)),
            items: [
              const DropdownMenuItem<int?>(
                value: null, child: Text('Cobrança livre')),
              for (final job in widget.controller.jobs)
                DropdownMenuItem<int?>(
                  value: job.id, child: Text('${job.clientName}: ${job.title}',
                    overflow: TextOverflow.ellipsis)),
            ],
            onChanged: _chooseJob,
          ),
          const SizedBox(height: 11),
          TextField(
            controller: valueInput,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Valor (opcional)',
              hintText: 'Ex.: 150,00',
              prefixIcon: Icon(Icons.payments_outlined)),
            onChanged: (_) => setState(() => payload = null),
          ),
          const SizedBox(height: 15),
          FilledButton.icon(
            onPressed: creating ? null : _generate,
            icon: const Icon(Icons.qr_code_2),
            label: const Text('Gerar QR Pix e Copia e Cola'),
          ),
          if (payload != null) ...[
            const SizedBox(height: 19),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.surfaceContainerLow,
                borderRadius: BorderRadius.circular(22)),
              child: Column(children: [
                Text('Pronto para receber',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(12),
                  child: QrImageView(
                    data: payload!,
                    version: QrVersions.auto,
                    size: 232,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                SelectableText(payload!, maxLines: 2,
                  style: const TextStyle(fontSize: 10)),
                const SizedBox(height: 9),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: payload!));
                    if (context.mounted) {
                      showMessage(context, 'Código Pix copiado.');
                    }
                  },
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Copiar Pix Copia e Cola'),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 17),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.attach_file),
            title: const Text('Comprovantes guardados'),
            subtitle: const Text('Anexe imagens ou PDF aos serviços'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context,
              MaterialPageRoute<void>(builder: (_) =>
                ProofsPage(controller: widget.controller))),
          ),
          const SizedBox(height: 8),
          Text('Pix é uma solicitação de pagamento. Um print ou '
            'comprovante anexado não prova que você recebeu. '
            'Confira no banco antes de registrar o recebimento.',
            style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
