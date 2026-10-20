import 'package:flutter/material.dart';
import '../app/design.dart';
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
            Icon(icon, color: highlight ? OfDesign.teal : color.onSurfaceVariant),
            const SizedBox(height: 10),
            Text(title, style: TextStyle(color: color.onSurfaceVariant)),
            const SizedBox(height: 5),
            FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(Money.format(value),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      )),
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
            Text(title, style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center),
            const SizedBox(height: 7),
            Text(description,
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center),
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
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));
}

String friendlyError(Object error) {
  if (error is FormatException) return error.message;
  if (error is ArgumentError) return error.message?.toString() ?? 'Dados inválidos.';
  if (error is StateError) return error.message;
  return 'Não foi possível concluir a operação. Tente novamente.';
}
