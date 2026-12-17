import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app/app_controller.dart';
import '../core/utils/safe_image.dart';
import 'common.dart';

/// Visual identity for all generated PDFs. Settings remain local and offline.
class DocumentAppearancePage extends StatefulWidget {
  const DocumentAppearancePage({super.key, required this.controller});
  final AppController controller;

  @override
  State<DocumentAppearancePage> createState() => _DocumentAppearancePageState();
}

class _DocumentAppearancePageState extends State<DocumentAppearancePage> {
  late final TextEditingController brand;
  late final TextEditingController footer;
  late String selectedColor;
  late String selectedLayout;
  late String logoBase64;
  bool saving = false;
  bool pickingLogo = false;

  static const palette = <(String, String)>[
    ('186A60', 'Verde'),
    ('205A9C', 'Azul'),
    ('7542A0', 'Violeta'),
    ('A04836', 'Terracota'),
    ('303943', 'Grafite'),
    ('B17B28', 'Dourado'),
  ];
  static const layouts = <(String, String, String)>[
    ('classic', 'Clássico', 'Marca acima do título e linha colorida'),
    ('modern', 'Destaque', 'Faixa colorida no cabeçalho'),
    ('minimal', 'Essencial', 'Visual limpo, com mais espaço em branco'),
  ];

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    brand = TextEditingController(text: c.documentBrand);
    footer = TextEditingController(text: c.documentFooter);
    selectedColor = c.documentColor;
    selectedLayout = c.documentLayout;
    logoBase64 = c.documentLogoBase64;
    brand.addListener(_rebuildPreview);
    footer.addListener(_rebuildPreview);
  }

  void _rebuildPreview() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    brand.removeListener(_rebuildPreview);
    footer.removeListener(_rebuildPreview);
    brand.dispose();
    footer.dispose();
    super.dispose();
  }

  Color get accent => Color(0xFF000000 | int.parse(selectedColor, radix: 16));
  String get shownBrand {
    final custom = brand.text.trim();
    if (custom.isNotEmpty) return custom;
    final business = widget.controller.ownerBusiness.trim();
    if (business.isNotEmpty) return business;
    final name = widget.controller.ownerName.trim();
    return name.isNotEmpty ? name : 'Seu negócio';
  }

  Uint8List? get logoBytes {
    if (logoBase64.isEmpty) return null;
    try {
      return base64Decode(logoBase64);
    } on FormatException {
      return null;
    }
  }

  Future<void> _pickLogo() async {
    if (saving || pickingLogo) return;
    setState(() => pickingLogo = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: false,
      );
      if (result == null || result.files.isEmpty || !mounted) return;
      final file = result.files.single;
      final value = await SafeImage.prepare(
        reportedSize: file.size,
        bytes: file.bytes,
        path: file.path,
        logo: true,
      );
      if (mounted) setState(() => logoBase64 = value);
    } catch (error) {
      if (mounted) showMessage(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => pickingLogo = false);
    }
  }

  Future<void> _save() async {
    if (saving || pickingLogo) return;
    setState(() => saving = true);
    try {
      await widget.controller.saveDocumentAppearance(
        brand: brand.text,
        footer: footer.text,
        color: selectedColor,
        layout: selectedLayout,
        logoBase64: logoBase64,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        showMessage(context, friendlyError(error));
        setState(() => saving = false);
      }
    }
  }

  Widget _logo(double height) {
    final bytes = logoBytes;
    return bytes == null
        ? Icon(
            Icons.business_center_outlined,
            size: height * .68,
            color: selectedLayout == 'modern' ? Colors.white : accent,
          )
        : Image.memory(
            bytes,
            height: height,
            width: height * 1.65,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) =>
                Icon(Icons.business_center_outlined, color: accent),
          );
  }

  Widget _previewHeader() {
    final name = shownBrand;
    if (selectedLayout == 'modern') {
      return Container(
        color: accent,
        padding: const EdgeInsets.all(17),
        child: Row(
          children: [
            _logo(39),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'ORÇAMENTO DE SERVIÇO',
                    style: TextStyle(fontSize: 9, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    if (selectedLayout == 'minimal') {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 19, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _logo(31),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Orçamento de serviço',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Divider(color: Colors.grey.shade300, height: 1),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _logo(34),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Text(
            'Orçamento de serviço',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 9),
          Divider(color: accent, thickness: 2, height: 2),
        ],
      ),
    );
  }

  Widget _preview() {
    final subtle = Colors.grey.shade300;
    Widget line(double width) => Container(
      height: 5,
      width: width,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: subtle,
        borderRadius: BorderRadius.circular(3),
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: AspectRatio(
          aspectRatio: 1 / 1.414,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black12),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x17000000),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _previewHeader(),
                  const SizedBox(height: 17),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 19),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          line(115),
                          line(145),
                          const SizedBox(height: 19),
                          line(180),
                          line(95),
                          const SizedBox(height: 18),
                          Container(
                            decoration: BoxDecoration(
                              color: accent.withAlpha(22),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Valor proposto',
                                    style: TextStyle(
                                      color: Colors.black87,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                Text(
                                  'R\$ 350,00',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(17, 7, 17, 13),
                    child: Text(
                      footer.text.trim().isEmpty
                          ? 'Página 1 de 1'
                          : '${footer.text.trim()} • Página 1 de 1',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Personalizar meus PDFs')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          onPressed: saving || pickingLogo ? null : _save,
          icon: const Icon(Icons.check_circle_outline),
          label: Text(
            saving ? 'Salvando...' : 'Salvar aparência dos documentos',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(17, 10, 17, 32),
        children: [
          Text(
            'Veja como ficará seu documento',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'A prévia é ilustrativa; as informações reais do serviço '
            'aparecerão no PDF. As mudanças valem para novos documentos.',
          ),
          const SizedBox(height: 16),
          _preview(),
          const SizedBox(height: 22),
          Text('Escolha o modelo', style: theme.textTheme.titleMedium),
          const SizedBox(height: 9),
          for (final layout in layouts)
            Card(
              color: selectedLayout == layout.$1 ? accent.withAlpha(24) : null,
              child: InkWell(
                key: ValueKey('pdf_layout_${layout.$1}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => selectedLayout = layout.$1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        selectedLayout == layout.$1
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: selectedLayout == layout.$1
                            ? accent
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(layout.$2, style: theme.textTheme.titleSmall),
                            const SizedBox(height: 4),
                            Text(layout.$3, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          Text('Paleta de cores', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 12,
            children: [
              for (final item in palette)
                Tooltip(
                  message: item.$2,
                  child: InkWell(
                    key: ValueKey('pdf_color_${item.$1}'),
                    borderRadius: BorderRadius.circular(50),
                    onTap: () => setState(() => selectedColor = item.$1),
                    child: Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(
                          0xFF000000 | int.parse(item.$1, radix: 16),
                        ),
                        border: Border.all(
                          color: selectedColor == item.$1
                              ? theme.colorScheme.onSurface
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: selectedColor == item.$1
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Text('Sua marca', style: theme.textTheme.titleMedium),
          const SizedBox(height: 9),
          Wrap(
            spacing: 9,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: saving || pickingLogo ? null : _pickLogo,
                icon: const Icon(Icons.image_outlined),
                label: Text(
                  pickingLogo
                      ? 'Preparando imagem...'
                      : logoBase64.isEmpty
                      ? 'Adicionar logotipo'
                      : 'Trocar logotipo',
                ),
              ),
              if (logoBase64.isNotEmpty)
                TextButton.icon(
                  onPressed: saving || pickingLogo
                      ? null
                      : () => setState(() => logoBase64 = ''),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remover'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: brand,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Nome da marca (opcional)',
              helperText: 'Sem preencher, usa o nome do seu negócio.',
              prefixIcon: Icon(Icons.storefront_outlined),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: footer,
            maxLength: 180,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Mensagem de rodapé (opcional)',
              prefixIcon: Icon(Icons.notes_outlined),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'A marca, as cores e o modelo serão aplicados aos '
            'orçamentos, recibos e relatórios financeiros gerados daqui em diante.',
          ),
        ],
      ),
    );
  }
}
