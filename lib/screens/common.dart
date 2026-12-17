import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/utils/money.dart';

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.highlight = false,
  });
  final String title;
  final int value;
  final IconData icon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: highlight ? color.primary : color.onSurfaceVariant,
            ),
            const SizedBox(height: 10),
            Text(title, style: TextStyle(color: color.onSurfaceVariant)),
            const SizedBox(height: 5),
            FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                Money.format(value),
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyMessage extends StatelessWidget {
  const EmptyMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 46, horizontal: 24),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 50, color: theme.colorScheme.primary),
            const SizedBox(height: 14),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 7),
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact contextual help. Explanations stay out of the main layout until
/// the user intentionally taps the question-mark icon.
class ContextHelpButton extends StatelessWidget {
  const ContextHelpButton({
    super.key,
    required this.title,
    required this.message,
    this.color,
    this.tooltip,
  });

  final String title;
  final String message;
  final Color? color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip ?? 'Ajuda: $title',
    icon: Icon(Icons.help_outline_rounded, color: color),
    iconSize: 19,
    onPressed: () => showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Fechar'),
          ),
        ],
      ),
    ),
  );
}

void showMessage(BuildContext context, String text) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(SnackBar(content: Text(text)));
}

String friendlyError(Object error) {
  if (error is PlatformException) {
    return switch (error.code) {
      'PERMISSION_DENIED' =>
        'Permita o acesso nas configurações do Android e tente novamente.',
      'BUSY' => 'Aguarde a operação em andamento.',
      'PUBLIC_PDF_ERROR' => 'Não foi possível acessar os PDFs. Verifique o armazenamento e tente novamente.',
      'PUBLIC_SAVE_ERROR' => 'Não foi possível salvar o PDF. Verifique o espaço disponível e tente novamente.',
      'PUBLIC_LIST_ERROR' =>
        'Não foi possível consultar os documentos. Tente novamente.',
      'PUBLIC_SHARE_ERROR' =>
        'Não foi possível compartilhar o PDF. Tente novamente.',
      _ => 'Não foi possível acessar o recurso do aparelho. Tente novamente.',
    };
  }
  if (error is FormatException) {
    return error.source == null
        ? error.message
        : 'O arquivo ou os dados informados estão em um formato inválido.';
  }
  if (error is ArgumentError) {
    return error.message?.toString() ?? 'Dados inválidos.';
  }
  if (error is StateError &&
      !const ['No element', 'Too many elements'].contains(error.message)) {
    return error.message;
  }
  return 'Não foi possível concluir a operação. Tente novamente.';
}

/// Two related regions stay side by side on ordinary screens and stack when
/// the available space or the system's text size requires more room.
class AdaptivePair extends StatelessWidget {
  const AdaptivePair({
    super.key,
    required this.first,
    required this.second,
    this.gap = 8,
    this.minWidth = 155,
    this.equal = true,
  });
  final Widget first;
  final Widget second;
  final double gap;
  final double minWidth;
  final bool equal;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final stacked = constraints.maxWidth < minWidth * 2 * scale + gap;
      if (stacked) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            first,
            SizedBox(height: gap),
            second,
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: first),
          SizedBox(width: gap),
          if (equal) Expanded(child: second) else second,
        ],
      );
    },
  );
}
