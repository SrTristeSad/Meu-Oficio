import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Restrict disk reads and decoded pixels independently. A small compressed
/// file can otherwise allocate a huge image on a low-memory phone.
class SafeImage {
  static const maxFileBytes = 5 * 1024 * 1024;
  static const maxPixels = 16 * 1000 * 1000;
  static const maxDimension = 8192;

  static Future<String> prepare({
    required int reportedSize,
    Uint8List? bytes,
    String? path,
    required bool logo,
  }) async {
    if (reportedSize > maxFileBytes) {
      throw const FormatException('Escolha uma imagem com até 5 MB.');
    }
    if (bytes == null) {
      if (path == null) {
        throw const FormatException('Não foi possível ler a imagem.');
      }
      final file = File(path);
      if (await file.length() > maxFileBytes) {
        throw const FormatException('Escolha uma imagem com até 5 MB.');
      }
      final buffer = BytesBuilder(copy: false);
      await for (final chunk in file.openRead()) {
        if (buffer.length + chunk.length > maxFileBytes) {
          throw const FormatException('Escolha uma imagem com até 5 MB.');
        }
        buffer.add(chunk);
      }
      bytes = buffer.takeBytes();
    }
    if (bytes.isEmpty || bytes.length > maxFileBytes) {
      throw const FormatException('Arquivo vazio ou acima de 5 MB.');
    }
    return compute(_prepareThumbnail, (bytes: bytes, logo: logo));
  }

  /// Synchronous worker, also usable by focused unit tests.
  static String thumbnail(Uint8List bytes, {required bool logo}) {
    if (bytes.isEmpty || bytes.length > maxFileBytes) {
      throw const FormatException('Arquivo vazio ou acima de 5 MB.');
    }
    final img.Decoder decoder;
    if (bytes.length >= 2 && bytes[0] == 0xff && bytes[1] == 0xd8) {
      decoder = img.JpegDecoder(maxPixels: maxPixels);
    } else if (img.PngDecoder().isValidFile(bytes)) {
      decoder = img.PngDecoder(maxPixels: maxPixels);
    } else {
      throw const FormatException('Use uma imagem JPEG ou PNG válida.');
    }
    final img.DecodeInfo? info;
    try {
      info = decoder.startDecode(bytes);
    } on img.ImageException {
      throw const FormatException(
        'Imagem inválida ou com resolução acima de 16 megapixels.',
      );
    }
    if (info == null || info.width <= 0 || info.height <= 0) {
      throw const FormatException('Use uma imagem JPEG ou PNG válida.');
    }
    if (info.width > maxDimension ||
        info.height > maxDimension ||
        info.width * info.height > maxPixels) {
      throw const FormatException(
        'Imagem com resolução muito grande. Reduza para até 16 megapixels.',
      );
    }
    if (info.numFrames != 1) {
      throw const FormatException('Escolha uma imagem estática, sem animação.');
    }
    final img.Image? original;
    try {
      original = decoder.decodeFrame(0);
    } on img.ImageException {
      throw const FormatException(
        'Não foi possível abrir a imagem com segurança.',
      );
    }
    if (original == null) {
      throw const FormatException('Não foi possível abrir a imagem.');
    }
    final limit = logo ? 360 : 240;
    final resized = original.width <= limit && original.height <= limit
        ? original
        : original.width >= original.height
        ? img.copyResize(original, width: limit)
        : img.copyResize(original, height: limit);
    final result = base64Encode(
      img.encodeJpg(resized, quality: logo ? 80 : 75),
    );
    if (result.length > (logo ? 160000 : 400000)) {
      throw const FormatException(
        'A imagem continua grande demais após a redução.',
      );
    }
    return result;
  }
}

String _prepareThumbnail(({Uint8List bytes, bool logo}) input) =>
    SafeImage.thumbnail(input.bytes, logo: input.logo);
