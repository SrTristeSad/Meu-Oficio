import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:meu_oficio/core/utils/safe_image.dart';

int crc32(Uint8List bytes) {
  var crc = 0xffffffff;
  for (final byte in bytes) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = (crc >> 1) ^ ((crc & 1) == 1 ? 0xedb88320 : 0);
    }
  }
  return (crc ^ 0xffffffff) & 0xffffffff;
}

void main() {
  test(
    'foto JPEG e logotipo PNG são reduzidos sem aumentar pequena imagem',
    () {
      final photo = img.Image(width: 600, height: 400);
      final raw = img.encodeJpg(photo);
      final prepared = img.decodeJpg(
        base64Decode(SafeImage.thumbnail(raw, logo: false)),
      )!;
      expect(prepared.width, 240);
      expect(prepared.height, 160);

      final logo = img.Image(width: 200, height: 100);
      final small = img.decodeJpg(
        base64Decode(SafeImage.thumbnail(img.encodePng(logo), logo: true)),
      )!;
      expect(small.width, 200);
      expect(small.height, 100);
    },
  );

  test('arquivo inválido, GIF e PNG de resolução extrema são recusados', () {
    expect(
      () => SafeImage.thumbnail(Uint8List.fromList([1, 2, 3]), logo: false),
      throwsFormatException,
    );
    expect(
      () => SafeImage.thumbnail(
        img.encodeGif(img.Image(width: 2, height: 2)),
        logo: false,
      ),
      throwsFormatException,
    );
    // Preserve the valid IHDR CRC but declare a 9000 × 9000 image. No giant
    // decoded pixels are ever created by the test.
    final png = img.encodePng(img.Image(width: 1, height: 1));
    final data = ByteData.sublistView(png);
    data.setUint32(16, 9000);
    data.setUint32(20, 9000);
    data.setUint32(29, crc32(Uint8List.sublistView(png, 12, 29)));
    expect(() => SafeImage.thumbnail(png, logo: false), throwsFormatException);
  });

  test(
    'tamanho real de arquivo e bytes é validado mesmo com metadado incorreto',
    () async {
      final directory = await Directory.systemTemp.createTemp('oficio_image_');
      try {
        final file = File('${directory.path}/large.png');
        final handle = await file.open(mode: FileMode.write);
        await handle.truncate(SafeImage.maxFileBytes + 1);
        await handle.close();
        await expectLater(
          SafeImage.prepare(reportedSize: 1, path: file.path, logo: false),
          throwsFormatException,
        );
        await expectLater(
          SafeImage.prepare(
            reportedSize: 1,
            bytes: Uint8List(SafeImage.maxFileBytes + 1),
            logo: false,
          ),
          throwsFormatException,
        );
      } finally {
        await directory.delete(recursive: true);
      }
    },
  );

  test('processamento de imagem pode rodar em isolate', () async {
    final raw = img.encodePng(img.Image(width: 20, height: 10));
    final result = await SafeImage.prepare(
      reportedSize: raw.length,
      bytes: raw,
      logo: false,
    );
    expect(img.decodeJpg(base64Decode(result))!.width, 20);
  });
}
