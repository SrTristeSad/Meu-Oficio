import 'dart:convert';

import 'package:flutter/material.dart';
import '../data/models.dart';
import '../data/management_repository.dart';


/// The optional photo is a small JPEG persisted inside SQLite, so it travels
/// with the encrypted backup. Emojis are the offline, zero-permission fallback.
class CustomerAvatar extends StatefulWidget {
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
  State<CustomerAvatar> createState() => _CustomerAvatarState();
}

class _CustomerAvatarState extends State<CustomerAvatar> {
  MemoryImage? provider;

  void _decode() {
    try {
      provider = widget.photoBase64.isEmpty
          ? null : MemoryImage(base64Decode(widget.photoBase64));
    } on FormatException {
      provider = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(covariant CustomerAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoBase64 != widget.photoBase64) _decode();
  }

  @override
  Widget build(BuildContext context) {
    final image = provider;
    final radius = widget.radius;
    if (image != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius * .48),
        child: SizedBox(
          width: radius * 2,
          height: radius * 2,
          child: Image(image: ResizeImage(image, width: (radius * 2 * MediaQuery.devicePixelRatioOf(context)).ceil()),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Icon(Icons.person, size: radius)),
        ),
      );
    }
    // Neutral placeholder for profiles without a personal photo.
    // Legacy avatar identifiers remain stored in SQLite, but are no longer
    // presented as selectable illustrated avatars.
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFD8E5F4),
      child: Icon(Icons.person, size: radius * 1.65,
          color: const Color(0xFF829FBE)),
    );
  }
}

/// Only mounted client cards request photos. A changed record invalidates the
/// old future even when the client ID stays the same.
class StoredClientAvatar extends StatefulWidget {
  const StoredClientAvatar({super.key, required this.client,
      required this.repository, this.radius = 24});

  final ClientRecord client;
  final ManagementRepository repository;
  final double radius;

  @override
  State<StoredClientAvatar> createState() => _StoredClientAvatarState();
}

class _StoredClientAvatarState extends State<StoredClientAvatar> {
  Future<ClientRecord?>? photo;

  void _load() {
    photo = widget.client.hasPhoto && widget.client.photoBase64.isEmpty
        ? widget.repository.clientById(widget.client.id) : null;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant StoredClientAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.client != widget.client || oldWidget.repository != widget.repository) _load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ClientRecord?>(
    future: photo,
    builder: (context, snapshot) => CustomerAvatar(
      name: widget.client.name, emoji: widget.client.avatarEmoji,
      photoBase64: snapshot.connectionState == ConnectionState.done
          ? snapshot.data?.photoBase64 ?? widget.client.photoBase64
          : widget.client.photoBase64,
      radius: widget.radius,
    ),
  );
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
