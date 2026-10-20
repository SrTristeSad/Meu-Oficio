import 'package:dicebear_core/dicebear_core.dart' as dice;
import 'package:dicebear_styles/open_peeps.dart' show openPeeps;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Official DiceBear generator + Open Peeps (Pablo Stanley, CC0 1.0).
/// Everything is rendered on-device; no remote avatar service is called.
/// Old `portrait:<n>` IDs continue to work through `PortraitAvatar`.
class OpenPeepsAvatar extends StatelessWidget {
  const OpenPeepsAvatar({super.key, required this.id, this.size = 64});

  static const gallerySize = 120;
  static final dice.Style _style = dice.Style.parse(openPeeps);
  static final Map<int, String> _svgCache = <int, String>{};
  static const backgrounds = <Color>[
    Color(0xFFE8F5EC), Color(0xFFFCE8DE), Color(0xFFE8EAFB),
    Color(0xFFFFF0C9), Color(0xFFE7F5F7), Color(0xFFF5E7F5),
    Color(0xFFEBF1FA), Color(0xFFE9F4DA),
  ];
  final int id;
  final double size;

  static String _avatarSvg(int id) {
    if (id < 0 || id >= gallerySize) {
      throw RangeError.range(id, 0, gallerySize - 1, 'id');
    }
    return _svgCache.putIfAbsent(id, () {
      final seed = 'meu-oficio-open-peeps-${id * 7919 + 97}';
      return dice.Avatar(_style, <String, Object>{
        'seed': seed, 'size': 128,
      }).svg.replaceAll('<metadata/>', '');
    });
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .24),
      child: SizedBox(
        width: size, height: size,
        child: ColoredBox(
          color: backgrounds[id % backgrounds.length],
          child: SvgPicture.string(
            _avatarSvg(id),
            width: size, height: size,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

/// 120 deterministic illustrated people, loaded lazily in a virtualized grid.
class OpenAvatarGalleryPage extends StatefulWidget {
  const OpenAvatarGalleryPage({super.key, this.selected = 'dice:peeps:0'});
  final String selected;

  @override
  State<OpenAvatarGalleryPage> createState() => _OpenAvatarGalleryPageState();
}

class _OpenAvatarGalleryPageState extends State<OpenAvatarGalleryPage> {
  int section = 0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const ranges = <int>[0, 40, 80];
    final first = ranges[section];
    return Scaffold(
      appBar: AppBar(title: const Text('Escolher avatar')),
      body: Column(children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 12, 18, 7),
          child: Text('120 personagens desenhados à mão. '
            'Escolha o que combina com você ou use uma foto. '
            'A galeria funciona mesmo sem internet.'),
        ),
        const SizedBox(height: 7),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 0, label: Text('1–40')),
              ButtonSegment(value: 1, label: Text('41–80')),
              ButtonSegment(value: 2, label: Text('81–120')),
            ],
            selected: {section},
            onSelectionChanged: (value) =>
                setState(() => section = value.first),
          ),
        ),
        const SizedBox(height: 11),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 5, 16, 28),
            itemCount: 40,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 150,
              mainAxisExtent: 151,
              mainAxisSpacing: 9,
              crossAxisSpacing: 9,
            ),
            itemBuilder: (context, index) {
              final id = first + index;
              final value = 'dice:peeps:$id';
              final selected = value == widget.selected;
              return Material(
                color: selected ? scheme.primaryContainer :
                    scheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: selected ? scheme.primary : scheme.outlineVariant,
                    width: selected ? 2.5 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.pop(context, value),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(children: [
                      Expanded(child: FittedBox(
                        child: OpenPeepsAvatar(id: id, size: 100))),
                      const SizedBox(height: 5),
                      Text('Retrato ${id + 1}',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700),
                      ),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
        const SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 2, 12, 8),
            child: Text('Open Peeps · Pablo Stanley · CC0 1.0',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11)),
          ),
        ),
      ]),
    );
  }
}
