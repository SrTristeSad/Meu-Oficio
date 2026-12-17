import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../app/app_controller.dart';
import '../core/utils/money.dart';
import 'common.dart';
import 'proofs_page.dart';

class PixPage extends StatefulWidget {
  const PixPage({super.key, required this.controller, this.initialJobId});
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
  bool loading = true;
  bool loadFailed = false;

  @override
  void initState() {
    super.initState();
    selectedJobId = widget.initialJobId;
    if (selectedJobId != null) {
      final matched = widget.controller.jobs.where(
        (job) => job.id == selectedJobId,
      );
      if (matched.isNotEmpty && matched.first.outstandingCents > 0) {
        final cents = matched.first.outstandingCents;
        valueInput.text =
            '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';
      }
    }
    _load();
  }

  Future<void> _load() async {
    try {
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
              ? widget.controller.ownerName
              : values[1];
          cityInput.text = values[2].isEmpty
              ? widget.controller.ownerCity
              : values[2];
          editingPix =
              values[0].isEmpty || values[1].isEmpty || values[2].isEmpty;
          loadFailed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => loadFailed = true);
    } finally {
      if (mounted) setState(() => loading = false);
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
    if (creating || loading || loadFailed) return;
    final rawValue = valueInput.text.trim();
    final amount = rawValue.isEmpty ? null : Money.parseCents(rawValue);
    if (rawValue.isNotEmpty && (amount == null || amount <= 0)) {
      showMessage(context, 'Informe um valor positivo, como 50,00.');
      return;
    }
    setState(() {
      creating = true;
      payload = null;
    });
    try {
      final code = await widget.controller.repository.generatePix(
        key: keyInput.text,
        merchantName: nameInput.text,
        city: cityInput.text,
        amountCents: amount,
        jobId: selectedJobId,
      );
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
    if (loading || loadFailed) {
      return Scaffold(
        appBar: AppBar(title: const Text('Cobrança Pix')),
        body: Center(
          child: loading
              ? const CircularProgressIndicator(
                  semanticsLabel: 'Carregando dados Pix',
                )
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Não foi possível carregar os dados Pix.',
                        textAlign: TextAlign.center,
                      ),
                      FilledButton(
                        onPressed: () {
                          setState(() {
                            loading = true;
                            loadFailed = false;
                          });
                          _load();
                        },
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
        ),
      );
    }
    final c = Theme.of(context).colorScheme;
    final eligible = widget.controller.jobs.where(
      (job) => job.outstandingCents > 0,
    );
    final current = eligible
        .where((job) => job.id == selectedJobId)
        .firstOrNull;
    final unavailable = selectedJobId != null && current == null;
    return Scaffold(
      appBar: AppBar(title: const Text('Cobrança Pix')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Gerar cobrança',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const ContextHelpButton(
                key: ValueKey('pix_intro_help'),
                title: 'Como funciona o Pix?',
                message:
                    'O Meu Ofício gera um QR Code e um código Pix '
                    'Copia e Cola com sua própria chave. O pagamento '
                    'vai para a sua conta; o aplicativo não cobra '
                    'taxas nem confirma automaticamente o recebimento.',
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!editingPix)
            Card(
              child: ListTile(
                leading: const Icon(Icons.verified_outlined),
                title: const Text('Sua chave Pix está pronta'),
                subtitle: Text(
                  keyInput.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: TextButton(
                  onPressed: creating
                      ? null
                      : () => setState(() {
                          editingPix = true;
                          payload = null;
                        }),
                  child: const Text('Editar'),
                ),
              ),
            ),
          if (editingPix) ...[
            TextField(
              enabled: !creating,
              controller: keyInput,
              decoration: const InputDecoration(
                labelText: 'Sua chave Pix *',
                hintText: 'E-mail, telefone +55 ou chave aleatória',
                prefixIcon: Icon(Icons.key_outlined),
                suffixIcon: ContextHelpButton(
                  key: ValueKey('pix_key_help'),
                  title: 'Qual chave Pix usar?',
                  message:
                      'Você pode usar e-mail, telefone com +55, '
                      'CNPJ ou chave aleatória. Por privacidade, '
                      'o aplicativo não aceita CPF como chave Pix.',
                ),
              ),
              onChanged: (_) => setState(() => payload = null),
            ),
            const SizedBox(height: 11),
            TextField(
              enabled: !creating,
              controller: nameInput,
              decoration: const InputDecoration(
                labelText: 'Nome do recebedor *',
                prefixIcon: Icon(Icons.person_outline),
              ),
              onChanged: (_) => setState(() => payload = null),
            ),
            const SizedBox(height: 11),
            TextField(
              enabled: !creating,
              controller: cityInput,
              decoration: const InputDecoration(
                labelText: 'Cidade *',
                prefixIcon: Icon(Icons.location_city_outlined),
              ),
              onChanged: (_) => setState(() => payload = null),
            ),
            const SizedBox(height: 13),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            initialValue: unavailable ? null : selectedJobId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Pedido (opcional)',
              prefixIcon: Icon(Icons.handyman_outlined),
              suffixIcon: ContextHelpButton(
                key: ValueKey('pix_job_help'),
                title: 'Vincular cobrança a um pedido',
                message:
                    'Selecione um pedido para preencher o valor '
                    'com o saldo que falta receber. Você pode alterar '
                    'o valor para cobrar apenas uma parte. '
                    'Cobrança livre não vincula um pedido.',
              ),
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Cobrança livre'),
              ),
              for (final job in eligible)
                DropdownMenuItem<int?>(
                  value: job.id,
                  child: Text(
                    '${job.clientName}: ${job.title}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: creating ? null : _chooseJob,
          ),
          const SizedBox(height: 11),
          TextField(
            enabled: !creating,
            controller: valueInput,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: selectedJobId == null
                  ? 'Valor (opcional)'
                  : 'Valor a cobrar *',
              helperText: current == null
                  ? null
                  : 'Saldo em aberto: ${Money.format(current.outstandingCents)}',
              errorText: unavailable
                  ? 'Pedido indisponível. Escolha outro pedido.'
                  : null,
              hintText: 'Ex.: 150,00',
              prefixIcon: const Icon(Icons.payments_outlined),
            ),
            onChanged: (_) => setState(() => payload = null),
          ),
          const SizedBox(height: 15),
          FilledButton.icon(
            onPressed: creating || unavailable ? null : _generate,
            icon: const Icon(Icons.qr_code_2),
            label: const Text('Gerar QR Pix e Copia e Cola'),
          ),
          if (payload != null) ...[
            const SizedBox(height: 19),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.surfaceContainerLow,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: [
                  Text(
                    'Pronto para receber',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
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
                  SelectableText(
                    payload!,
                    maxLines: 2,
                    style: const TextStyle(fontSize: 10),
                  ),
                  const SizedBox(height: 9),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      try {
                        await Clipboard.setData(ClipboardData(text: payload!));
                        if (context.mounted)
                          showMessage(context, 'Código Pix copiado.');
                      } catch (_) {
                        if (context.mounted)
                          showMessage(
                            context,
                            'Não foi possível copiar. Selecione o código manualmente.',
                          );
                      }
                    },
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copiar Pix Copia e Cola'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 17),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.attach_file),
            title: const Text('Comprovantes guardados'),
            subtitle: const Text('Anexe imagens ou PDF aos serviços'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ProofsPage(controller: widget.controller),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Confirme o recebimento no banco.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const ContextHelpButton(
                key: ValueKey('pix_payment_help'),
                title: 'Confirmação de pagamento',
                message:
                    'O QR Pix apenas solicita o pagamento. '
                    'Um print ou comprovante anexado não confirma '
                    'que o dinheiro entrou na conta. Confira o '
                    'extrato do banco antes de registrar o recebimento.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
