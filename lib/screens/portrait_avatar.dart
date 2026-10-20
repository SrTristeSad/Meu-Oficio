import 'package:flutter/material.dart';

/// Original illustrated portraits, rendered as sharp vector shapes.
/// No Netflix characters or third-party artwork are copied.
class PortraitAvatar extends StatelessWidget {
  const PortraitAvatar({super.key, required this.id, this.size = 64});
  final int id;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * .24),
    child: SizedBox(
      width: size, height: size,
      child: CustomPaint(painter: _PortraitPainter(id)),
    ),
  );
}

class PortraitGalleryPage extends StatelessWidget {
  const PortraitGalleryPage({super.key, this.selected = 'portrait:0'});
  final String selected;

  static final names = List<String>.generate(60, (i) {
    const first = ['Amora', 'Bento', 'Lua', 'Nico', 'Jade', 'Ravi',
        'Mila', 'Davi', 'Lia', 'Theo', 'Aurora', 'Gael'];
    const outfits = ['Original', 'Criativo', 'Profissional',
        'Moderno', 'Descontraído'];
    return '${first[i % first.length]} · ${outfits[i ~/ first.length]}';
  });
  static const emojis = <String>[
    '👤', '👩🏽', '👨🏽', '👩🏿', '👨🏿', '👷',
    '👩‍💼', '👨‍💼', '🏪', '🏠', '🌼', '🤝',
  ];

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Escolher avatar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          Text('Sua galeria de personagens',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          const Text('60 combinações de retratos vetoriais. '
            'Você pode mudar quando quiser.'),
          const SizedBox(height: 18),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: names.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisExtent: 162,
              crossAxisSpacing: 11,
              mainAxisSpacing: 11),
            itemBuilder: (context, i) {
              final value = 'portrait:$i';
              final active = value == selected;
              return InkWell(
                onTap: () => Navigator.pop(context, value),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: active ? c.primaryContainer : c.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      width: active ? 3 : 1,
                      color: active ? c.primary : c.outlineVariant),
                  ),
                  child: Column(children: [
                    Expanded(child: FittedBox(child: PortraitAvatar(
                      id: i, size: 96))),
                    const SizedBox(height: 5),
                    Text(names[i],
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800)),
                  ]),
                ),
              );
            },
          ),
          const SizedBox(height: 25),
          Text('Ou use um símbolo',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Wrap(spacing: 9, runSpacing: 9, children: [
            for (final emoji in emojis)
              InkWell(
                onTap: () => Navigator.pop(context, emoji),
                child: Container(
                  width: 59, height: 59,
                  decoration: BoxDecoration(
                    color: c.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: selected == emoji
                        ? c.primary : c.outlineVariant,
                      width: selected == emoji ? 2.5 : 1)),
                  child: Center(child: Text(emoji,
                    style: const TextStyle(fontSize: 30))),
                ),
              ),
          ]),
        ],
      ),
    );
  }
}

class _PortraitPainter extends CustomPainter {
  const _PortraitPainter(this.index);
  final int index;

  static const back = <Color>[
    Color(0xFFDD6686), Color(0xFF6C88C8), Color(0xFF84C5BA),
    Color(0xFFE5AE61), Color(0xFF886FC1), Color(0xFF55B1AC),
    Color(0xFFE29C92), Color(0xFF6F93AE), Color(0xFFC0BB75),
    Color(0xFFB67B96), Color(0xFF71ADA1), Color(0xFFA2A5DB),
  ];
  static const skins = <Color>[
    Color(0xFF8D513B), Color(0xFFF1B990), Color(0xFFD6956F),
    Color(0xFF70402F), Color(0xFFB87556), Color(0xFF603C31),
    Color(0xFFE9AC84), Color(0xFFB2704A), Color(0xFFD98F6A),
    Color(0xFF8E5D43), Color(0xFFEFBD9C), Color(0xFF75503A),
  ];
  static const hair = <Color>[
    Color(0xFF281B28), Color(0xFF49302E), Color(0xFF322626),
    Color(0xFF1E2634), Color(0xFF552E36), Color(0xFF2B241E),
    Color(0xFF9B5430), Color(0xFF332936), Color(0xFF523629),
    Color(0xFF34292C), Color(0xFF986D49), Color(0xFF1E262B),
  ];
  static const shirts = <Color>[
    Color(0xFFFBE7A5), Color(0xFF235A68), Color(0xFFEDE8ED),
    Color(0xFFCC654D), Color(0xFF213F5C), Color(0xFFF8DA7C),
    Color(0xFF4D7563), Color(0xFFE6DAA8), Color(0xFF94527F),
    Color(0xFF425F91), Color(0xFFAC5D4A), Color(0xFFB8DDC7),
  ];

  void paintOval(Canvas canvas, Rect rect, Color color) =>
      canvas.drawOval(rect, Paint()..color = color);

  void paintRound(Canvas canvas, Rect rect, Color color, double radius) =>
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius)),
        Paint()..color = color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final int i = index < 0 ? 0 : index;
    final variant = i ~/ 12;
    final base = i % 12;
    final bg = back[(base + variant * 3) % back.length];
    final skin = skins[base];
    final dark = hair[(base + variant * 5) % hair.length];
    final shirt = shirts[(base + variant * 7) % shirts.length];
    final paint = Paint();

    paint.shader = LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [bg, Color.lerp(bg, Colors.black, .17)!],
    ).createShader(const Rect.fromLTWH(0, 0, 100, 100));
    canvas.drawRect(const Rect.fromLTWH(0, 0, 100, 100), paint);
    paint.shader = null;

    paintOval(canvas, const Rect.fromLTWH(-24, -35, 95, 86),
        Colors.white.withAlpha(25));
    paintOval(canvas, const Rect.fromLTWH(63, 18, 50, 50),
        Colors.white.withAlpha(20));
    paintOval(canvas, const Rect.fromLTWH(3, 72, 96, 82), shirt);

    // Neck and shirt neckline.
    paintRound(canvas, const Rect.fromLTWH(40, 67, 20, 20), skin, 8);
    paintOval(canvas, const Rect.fromLTWH(33, 79, 34, 29),
        Color.lerp(shirt, Colors.white, .23)!);

    final longHair = {0, 2, 4, 6, 8, 9, 10}.contains(base) && variant != 3;
    if (longHair) {
      paintRound(canvas, const Rect.fromLTWH(22, 19, 56, 73), dark, 23);
    } else {
      paintOval(canvas, const Rect.fromLTWH(25, 20, 50, 43), dark);
    }

    // Ears and head.
    paintOval(canvas, const Rect.fromLTWH(25, 48, 12, 20), skin);
    paintOval(canvas, const Rect.fromLTWH(63, 48, 12, 20), skin);
    paintOval(canvas, const Rect.fromLTWH(30, 29, 40, 51), skin);
    // Natural forehead shading.
    paintOval(canvas, const Rect.fromLTWH(36, 34, 29, 11),
        Colors.white.withAlpha(20));

    // Hairstyles (side part, curls, fringe, afro, undercut).
    switch ((base + variant) % 6) {
      case 0:
        paintOval(canvas, const Rect.fromLTWH(27, 18, 50, 29), dark);
        paintOval(canvas, const Rect.fromLTWH(21, 28, 19, 37), dark);
        break;
      case 1:
        paintOval(canvas, const Rect.fromLTWH(25, 18, 52, 25), dark);
        paintRound(canvas, const Rect.fromLTWH(24, 28, 16, 19), dark, 7);
        break;
      case 2:
        paintOval(canvas, const Rect.fromLTWH(25, 17, 50, 32), dark);
        paintOval(canvas, const Rect.fromLTWH(27, 22, 34, 18), dark);
        break;
      case 3:
        for (var k = 0; k < 6; k++) {
          paintOval(canvas, Rect.fromLTWH(20 + k * 9, 18 + (k % 2) * 3, 23, 23), dark);
        }
        break;
      case 4:
        paintRound(canvas, const Rect.fromLTWH(27, 19, 47, 23), dark, 10);
        paintOval(canvas, const Rect.fromLTWH(26, 31, 19, 17), dark);
        break;
      case 5:
        paintOval(canvas, const Rect.fromLTWH(27, 18, 47, 25), dark);
        paintOval(canvas, const Rect.fromLTWH(53, 23, 26, 24), dark);
        break;
    }

    // Eyes with small warm highlights.
    paintOval(canvas, const Rect.fromLTWH(39, 52, 4, 5), const Color(0xFF312625));
    paintOval(canvas, const Rect.fromLTWH(57, 52, 4, 5), const Color(0xFF312625));
    paintOval(canvas, const Rect.fromLTWH(39.7, 52.7, 1.5, 1.5), Colors.white);
    paintOval(canvas, const Rect.fromLTWH(57.7, 52.7, 1.5, 1.5), Colors.white);
    paintOval(canvas, const Rect.fromLTWH(33, 60, 11, 5),
        const Color(0xFFE48B83).withAlpha(90));
    paintOval(canvas, const Rect.fromLTWH(56, 60, 11, 5),
        const Color(0xFFE48B83).withAlpha(90));
    paintOval(canvas, const Rect.fromLTWH(49, 60, 3, 5),
        Color.lerp(skin, dark, .21)!);

    final smile = Path()
      ..moveTo(44, 68)
      ..quadraticBezierTo(50, 74 + (i % 3), 57, 68);
    canvas.drawPath(smile, Paint()
      ..color = Color.lerp(dark, skin, .4)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round);

    // A few distinctive original accessories.
    if (base == 1 || base == 7 || base == 10 || variant == 2) {
      final glass = Paint()
        ..color = const Color(0xFF263B47)
        ..strokeWidth = 2.3
        ..style = PaintingStyle.stroke;
      canvas.drawRRect(RRect.fromLTRBR(33, 47, 47, 60,
          const Radius.circular(5)), glass);
      canvas.drawRRect(RRect.fromLTRBR(53, 47, 67, 60,
          const Radius.circular(5)), glass);
      canvas.drawLine(const Offset(47, 52), const Offset(53, 52), glass);
    }
    if ((base == 3 || base == 5) && variant != 4) {
      paintRound(canvas, const Rect.fromLTWH(24, 24, 55, 13),
          const Color(0xFFE7D0A7), 6);
      paintRound(canvas, const Rect.fromLTWH(40, 29, 46, 9),
          const Color(0xFFD9BB8C), 4);
    }
    if (base == 0 || base == 4 || base == 9) {
      paintOval(canvas, const Rect.fromLTWH(28, 63, 4, 8),
          const Color(0xFFF6CD80));
      paintOval(canvas, const Rect.fromLTWH(69, 63, 4, 8),
          const Color(0xFFF6CD80));
    }
    // Accessories help distinguish more than a simple palette change.
    if (variant == 1) {
      final earring = const Color(0xFFF6D586);
      paintOval(canvas, const Rect.fromLTWH(27, 62, 4, 7), earring);
      paintOval(canvas, const Rect.fromLTWH(69, 62, 4, 7), earring);
      paintRound(canvas, const Rect.fromLTWH(30, 84, 40, 5), earring, 2);
    }
    if (variant == 2) {
      // Shirt collar and necktie.
      final collar = Color.lerp(shirt, Colors.white, .8)!;
      paintOval(canvas, const Rect.fromLTWH(32, 77, 17, 14), collar);
      paintOval(canvas, const Rect.fromLTWH(51, 77, 17, 14), collar);
      paintRound(canvas, const Rect.fromLTWH(47, 81, 6, 12),
          const Color(0xFFAD5B4A), 2);
    }
    if (variant == 3) {
      // Headset with side padding.
      final headset = Paint()
        ..color = const Color(0xFF223E48)
        ..style = PaintingStyle.stroke ..strokeWidth = 3.5;
      canvas.drawArc(const Rect.fromLTWH(23, 21, 54, 60),
          3.1, 3.05, false, headset);
      paintRound(canvas, const Rect.fromLTWH(22, 48, 9, 20),
          const Color(0xFF263F4A), 3);
      paintRound(canvas, const Rect.fromLTWH(69, 48, 9, 20),
          const Color(0xFF263F4A), 3);
    }
    if (variant == 4) {
      // Bright headband, a backpack strap and a small badge.
      paintRound(canvas, const Rect.fromLTWH(26, 28, 49, 6),
          const Color(0xFFF4C866), 2);
      paintRound(canvas, const Rect.fromLTWH(23, 79, 10, 26),
          const Color(0xFF364A56), 4);
      paintOval(canvas, const Rect.fromLTWH(68, 85, 11, 11),
          const Color(0xFFF7DC95));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PortraitPainter oldDelegate) =>
      oldDelegate.index != index;
}
