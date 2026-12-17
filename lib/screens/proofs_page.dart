import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app/app_controller.dart';
import '../data/models.dart';
import 'common.dart';

/// Proofs are user attachments only; no OCR, payment matching or automatic
/// bank verification. Content is saved offline and included in the backup.
class ProofsPage extends StatefulWidget {
  const ProofsPage({super.key, required this.controller});
  final AppController controller;
  @override
  State<ProofsPage> createState() => _ProofsPageState();
}

class _ProofsPageState extends State<ProofsPage> {
  int? selectedJobId;
  List<PaymentProof> proofs = const [];
  bool busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller.jobs.isNotEmpty) {
      selectedJobId = widget.controller.jobs.first.id;
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final id = selectedJobId;
    if (id == null) {
      if (mounted) setState(() => proofs = const []);
      return;
    }
    try {
      final list = await widget.controller.repository.proofsForJob(id, includeContent: false);
      if (mounted && selectedJobId == id) {
        setState(() => proofs = list);
      }
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    }
  }

  Future<void> _attach() async {
    final job = selectedJobId;
    if (job == null || busy) return;
    setState(() => busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
        withData: false,
        allowMultiple: false,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      if (file.size > 1250000 || file.size == 0) {
        throw ArgumentError('Comprovante precisa ter até 1,25 MB.');
      }
      final data = file.bytes ??
          (file.path == null
              ? throw StateError('Arquivo não disponível.')
              : await File(file.path!).readAsBytes());
      if (data.length > 1250000) {
        throw ArgumentError('Comprovante muito grande.');
      }
      final extension = file.extension?.toLowerCase() ?? '';
      final mime = switch (extension) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'pdf' => 'application/pdf',
        _ => throw ArgumentError('Formato não permitido.'),
      };
      await widget.controller.addProof(
        jobId: job,
        fileName: file.name,
        mimeType: mime,
        base64Content: base64Encode(data),
      );
      await _refresh();
      if (mounted) showMessage(context, 'Comprovante guardado neste aparelho.');
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _delete(PaymentProof proof) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Apagar anexo?'),
        content: Text('Remover ${proof.fileName} do serviço?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await widget.controller.removeProof(proof.id);
    await _refresh();
  }

  Future<void> _open(PaymentProof proof) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final full = await widget.controller.repository.proofById(proof.id);
      if (!mounted) return;
      if (full == null) throw StateError('Comprovante não encontrado.');
      final bytes = base64Decode(full.contentBase64);
    if (proof.mimeType == 'application/pdf') {
      await SharePlus.instance.share(ShareParams(
        title: proof.fileName,
        files: [XFile.fromData(bytes, mimeType: 'application/pdf')],
        fileNameOverrides: [proof.fileName],
      ));
      return;
    }
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (dialog) =>
      Dialog(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(proof.fileName),
            const SizedBox(height: 10),
            Image.memory(bytes, width: 320, height: 400,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                const Text('Imagem danificada.')),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Fechar')),
          ]),
        ),
      ),
    );
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Comprovantes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 9, 18, 28),
        children: [
          Text('Guarde junto ao serviço',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Fotos e arquivos PDF ficam no aparelho e são incluídos '
              'no backup criptografado.',
            style: theme.textTheme.bodyMedium),
          const SizedBox(height: 17),
          if (widget.controller.jobs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Cadastre primeiro um serviço. '
                  'Depois será possível vincular comprovantes a ele.'),
            )
          else ...[
            DropdownButtonFormField<int>(
              key: ValueKey(selectedJobId),
              initialValue: selectedJobId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Serviço',
                prefixIcon: Icon(Icons.work_outline)),
              items: [
                for (final job in widget.controller.jobs)
                  DropdownMenuItem<int>(
                    value: job.id, child: Text(job.title,
                      overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (id) {
                setState(() {
                  selectedJobId = id;
                  proofs = const [];
                });
                _refresh();
              },
            ),
            const SizedBox(height: 13),
            FilledButton.icon(
              onPressed: busy ? null : _attach,
              icon: const Icon(Icons.attach_file),
              label: const Text('Anexar foto ou PDF'),
            ),
            const SizedBox(height: 15),
            Text('${proofs.length} arquivo(s)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800)),
            for (final proof in proofs)
              Card(child: ListTile(
                leading: Icon(proof.mimeType == 'application/pdf'
                    ? Icons.picture_as_pdf_outlined
                    : Icons.image_outlined),
                title: Text(proof.fileName),
                subtitle: const Text('Anexo manual, não verificado pelo banco'),
                trailing: IconButton(
                  tooltip: 'Remover',
                  onPressed: busy ? null : () => _delete(proof),
                  icon: const Icon(Icons.delete_outline)),
                onTap: () => _open(proof),
              )),
          ],
          const SizedBox(height: 16),
          Text('Atenção: um comprovante anexado não confirma a entrada '
              'de dinheiro. Só marque um pagamento como recebido depois '
              'de conferir no extrato bancário.',
            style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
