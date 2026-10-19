import 'dart:convert';

import 'package:flutter/material.dart';

import 'portrait_avatar.dart';
import 'open_source_avatar.dart';

/// The optional photo is a small JPEG persisted inside SQLite, so it travels
/// with the encrypted backup. Emojis are the offline, zero-permission fallback.
class CustomerAvatar extends StatelessWidget {
  const CustomerAvatar({
    super.key,
    required this.name,
    required this.emoji,
    required this.photoBase64,
    this.radius = 24,
  });

  final String name;
  final String emoji;
  final String photoBase64;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    ImageProvider? provider;
    if (photoBase64.isNotEmpty) {
      try {
        provider = MemoryImage(base64Decode(photoBase64));
      } on FormatException {
        provider = null;
      }
    }
    if (provider == null && emoji.startsWith('dice:peeps:')) {
      final id = int.tryParse(emoji.substring('dice:peeps:'.length));
      if (id != null && id >= 0 && id < OpenPeepsAvatar.gallerySize) {
        return OpenPeepsAvatar(id: id, size: radius * 2);
      }
    }
    if (provider == null && emoji.startsWith('portrait:')) {
      final id = int.tryParse(emoji.substring('portrait:'.length)) ?? 0;
      return PortraitAvatar(id: id, size: radius * 2);
    }
    if (provider != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius * .48),
        child: SizedBox(
          width: radius * 2,
          height: radius * 2,
          child: Image(image: provider, fit: BoxFit.cover),
        ),
      );
    }
    return CircleAvatar(
      radius: radius, backgroundColor: scheme.primaryContainer,
      child: Text(
        emoji.isEmpty ? (name.isEmpty ? '?' : name.substring(0, 1).toUpperCase()) : emoji,
        style: TextStyle(fontSize: radius * .86),
      ),
    );
  }
}

class EmojiChooser extends StatelessWidget {
  const EmojiChooser({
    super.key,
    required this.choices,
    required this.value,
    required this.onSelected,
  });

  final List<String> choices;
  final String value;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 7,
        runSpacing: 7,
        children: [
          for (final emoji in choices)
            ChoiceChip(
              key: ValueKey(emoji),
              label: Text(emoji, style: const TextStyle(fontSize: 23)),
              selected: value == emoji,
              onSelected: (_) => onSelected(emoji),
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.all(7),
            ),
        ],
      );
}
