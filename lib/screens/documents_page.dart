import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../core/documents/pdf_documents.dart';
import '../core/documents/document_store.dart';
import '../data/models.dart';
import 'common.dart';
import 'document_appearance_page.dart';

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({super.key, required this.controller});
  final AppController controller;
  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  ChartPeriod period = ChartPeriod.month;
  bool busy = false;
  final store = const DocumentStore();

  late Future<List<StoredPdf>> publicDocuments;
  late Future<List<StoredPdf>> oldDocuments;

  @override
  void initState() {
    super.initState();
    _reloadLists();
  }

  void _reloadLists() {
    publicDocuments = store.list();
    oldDocuments = store.legacyList();
  }

  void _refreshDocuments() {
    setState(_reloadLists);
  }

  Future<void> _moveOld(StoredPdf document) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await store.moveLegacyToPublic(document);
      if (!mounted) return;
      _refreshDocuments();
      showMessage(context, 'PDF movido para Documentos/Meu Ofício.');
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _make(Future<List<int>> Function() build, String name) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final data = await build();
      final file = await store.save(name, data);
      if (!mounted) return;
      _refreshDocuments();
      final share = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('PDF salvo!'),
          content: const Text(
            'O PDF está em Documentos/Meu Ofício, '
            'na pasta pública do celular. Pode encontrá-lo pelo '
            'gerenciador de arquivos, mesmo depois de desinstalar o app.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Fechar'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialog, true),
              icon: const Icon(Icons.share),
              label: const Text('Compartilhar'),
            ),
          ],
        ),
      );
      if (share == true) await store.share(file);
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final jobs = widget.controller.jobs;
    return Scaffold(
      appBar: AppBar(title: const Text('Documentos e relatórios')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 9, 18, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(21),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(23),
              color: colors.primary,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.description_outlined,
                  size: 34,
                  color: colors.onPrimary,
                ),
                const SizedBox(height: 11),
                Text(
                  'Seus documentos prontos para compartilhar',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Orçamentos, recibos e relatórios são gerados '
                  'no aparelho, mesmo sem internet.',
                  style: TextStyle(color: colors.onPrimary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      DocumentAppearancePage(controller: widget.controller),
                ),
              );
              if (mounted) setState(() {});
            },
            icon: const Icon(Icons.palette_outlined),
            label: const Text('Personalizar aparência dos PDFs'),
          ),
          const SizedBox(height: 22),
          Text(
            'Relatório financeiro',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<ChartPeriod>(
              segments: const [
                ButtonSegment(value: ChartPeriod.week, label: Text('Semana')),
                ButtonSegment(value: ChartPeriod.month, label: Text('Mês')),
                ButtonSegment(value: ChartPeriod.year, label: Text('Ano')),
              ],
              selected: {period},
              onSelectionChanged: busy
                  ? null
                  : (selected) => setState(() => period = selected.first),
            ),
          ),
          const SizedBox(height: 9),
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () => _make(
                    () => PdfDocuments.financeReport(
                      period: period,
                      points: widget.controller.chart(period),
                      entries: widget.controller.entries,
                      professionalName: widget.controller.ownerName,
                      businessName: widget.controller.ownerBusiness,
                      cnpj: widget.controller.ownerCnpj,
                      documentBrand: widget.controller.documentBrand,
                      documentFooter: widget.controller.documentFooter,
                      documentColor: widget.controller.documentColor,
                      documentLayout: widget.controller.documentLayout,
                      documentLogoBase64: widget.controller.documentLogoBase64,
                    ),
                    'relatorio_meu_oficio.pdf',
                  ),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Exportar relatório PDF'),
          ),
          const SizedBox(height: 19),
          Text(
            'Por serviço',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Orçamentos mostram itens e total contratado. '
            'Recibos refletem recebimentos manuais registrados.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (jobs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(23),
              child: Text(
                'Cadastre um serviço para emitir orçamentos e recibos.',
              ),
            )
          else
            for (final JobRecord job in jobs)
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 13, 15, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            job.iconEmoji,
                            style: const TextStyle(fontSize: 28),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  job.title,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  job.clientName,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 9,
                        runSpacing: 7,
                        children: [
                          OutlinedButton.icon(
                            onPressed: busy
                                ? null
                                : () => _make(
                                    () => PdfDocuments.quote(
                                      job,
                                      professionalName:
                                          widget.controller.ownerName,
                                      businessName:
                                          widget.controller.ownerBusiness,
                                      cnpj: widget.controller.ownerCnpj,
                                      documentBrand:
                                          widget.controller.documentBrand,
                                      documentFooter:
                                          widget.controller.documentFooter,
                                      documentColor:
                                          widget.controller.documentColor,
                                      documentLayout:
                                          widget.controller.documentLayout,
                                      documentLogoBase64:
                                          widget.controller.documentLogoBase64,
                                    ),
                                    'orcamento_${job.id}.pdf',
                                  ),
                            icon: const Icon(Icons.description_outlined),
                            label: const Text('Orçamento'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: busy || job.paidCents == 0
                                ? null
                                : () => _make(
                                    () => PdfDocuments.receipt(
                                      job,
                                      professionalName:
                                          widget.controller.ownerName,
                                      businessName:
                                          widget.controller.ownerBusiness,
                                      cnpj: widget.controller.ownerCnpj,
                                      documentBrand:
                                          widget.controller.documentBrand,
                                      documentFooter:
                                          widget.controller.documentFooter,
                                      documentColor:
                                          widget.controller.documentColor,
                                      documentLayout:
                                          widget.controller.documentLayout,
                                      documentLogoBase64:
                                          widget.controller.documentLogoBase64,
                                    ),
                                    'recibo_${job.id}.pdf',
                                  ),
                            icon: const Icon(Icons.receipt_long_outlined),
                            label: const Text('Recibo'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          if (busy)
            const Padding(
              padding: EdgeInsets.only(top: 15),
              child: Center(child: CircularProgressIndicator()),
            ),
          const SizedBox(height: 16),
          Text(
            'Meus documentos salvos',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pasta pública do celular: Documentos/Meu Ofício. '
            'Os novos arquivos aparecem no gerenciador de arquivos.',
          ),
          const SizedBox(height: 4),
          Text(
            'Os PDFs públicos permanecem após desinstalar o app. '
            'Para trocar de celular, copie essa pasta ou compartilhe '
            'os arquivos: eles não entram no backup .oficio.',
            style: theme.textTheme.bodySmall,
          ),
          FutureBuilder<List<StoredPdf>>(
            future: publicDocuments,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Não foi possível listar os documentos.');
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final saved = snapshot.data!;
              if (saved.isEmpty) {
                return const ListTile(
                  title: Text('Nenhum documento salvo ainda.'),
                );
              }
              return Column(
                children: [
                  for (final file in saved)
                    ListTile(
                      leading: const Icon(Icons.picture_as_pdf_outlined),
                      title: Text(
                        file.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        tooltip: 'Compartilhar PDF',
                        icon: const Icon(Icons.share_outlined),
                        onPressed: () async {
                          try {
                            await store.share(file);
                          } catch (e) {
                            if (context.mounted)
                              showMessage(context, friendlyError(e));
                          }
                        },
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          FutureBuilder<List<StoredPdf>>(
            future: oldDocuments,
            builder: (context, snapshot) {
              final old = snapshot.data ?? const <StoredPdf>[];
              if (old.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PDFs de versões anteriores',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Esses arquivos ainda estão na pasta privada '
                    'antiga. Mova-os para Documentos/Meu Ofício para '
                    'acessá-los pelo gerenciador do celular.',
                  ),
                  for (final pdf in old)
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: Text(
                        pdf.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: TextButton.icon(
                        onPressed: busy ? null : () => _moveOld(pdf),
                        icon: const Icon(Icons.drive_file_move_outline),
                        label: const Text('Mover'),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Documentos não fiscais. Um recibo manual não é confirmação '
            'bancária e não substitui a nota fiscal.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
