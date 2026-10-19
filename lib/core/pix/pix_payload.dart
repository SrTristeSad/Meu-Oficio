/// Static Pix BR Code, compatible with the EMVCo merchant presented QR
/// format adopted by Banco Central do Brasil. No external payment service.
class PixPayload {
  PixPayload._();

  static String _field(String id, String value) {
    final bytes = value.codeUnits.length;
    if (bytes > 99) throw ArgumentError('Campo Pix extenso demais.');
    return '$id${bytes.toString().padLeft(2, '0')}$value';
  }

  static String _ascii(String text, int limit) {
    const from = 'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑáàâãäéèêëíìîïóòôõöúùûüçñ';
    const to = 'AAAAAEEEEIIIIOOOOOUUUUCNaaaaaeeeeiiiiooooouuuucn';
    var result = text.trim();
    for (var i = 0; i < from.length; i++) {
      result = result.replaceAll(from[i], to[i]);
    }
    result = result.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9 .-]'), ' ');
    result = result.replaceAll(RegExp(r'\s+'), ' ').trim();
    return result.length > limit ? result.substring(0, limit) : result;
  }

  static bool isValidKey(String text) {
    final key = text.trim();
    if (key.length > 77 ||
        !RegExp(r'^[\x20-\x7E]+, phone (+55...) and tax keys are accepted. EVP random
    // keys use UUID notation, with or without separators.
    return RegExp(r'^\+55[1-9][0-9]{10}$').hasMatch(key) ||
        RegExp(r'^[0-9]{11}$').hasMatch(key) ||
        RegExp(r'^[0-9]{14}$').hasMatch(key) ||
        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(key) ||
        RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
            .hasMatch(key);
  }

  static String generate({
    required String key,
    required String merchantName,
    required String city,
    int? amountCents,
  }) {
    key = key.trim();
    if (!isValidKey(key)) {
      throw ArgumentError('Informe uma chave Pix válida.');
    }
    final name = _ascii(merchantName, 25);
    final merchantCity = _ascii(city, 15);
    if (name.isEmpty || merchantCity.isEmpty) {
      throw ArgumentError('Informe nome do recebedor e cidade.');
    }
    if (amountCents != null && (amountCents <= 0 ||
        amountCents > 9999999999)) {
      throw ArgumentError('Valor de cobrança inválido.');
    }

    final account = _field('00', 'br.gov.bcb.pix') + _field('01', key);
    var payload = _field('00', '01') +
        _field('01', '11') +
        _field('26', account) +
        _field('52', '0000') +
        _field('53', '986');
    if (amountCents != null) {
      final amount = '${amountCents ~/ 100}.'
          '${(amountCents % 100).toString().padLeft(2, '0')}';
      payload += _field('54', amount);
    }
    payload += _field('58', 'BR') +
        _field('59', name) +
        _field('60', merchantCity) +
        _field('62', _field('05', '***')) +
        '6304';
    var crc = 0xFFFF;
    for (final byte in payload.codeUnits) {
      crc ^= byte << 8;
      for (var n = 0; n < 8; n++) {
        crc = (crc & 0x8000) != 0
            ? ((crc << 1) ^ 0x1021) & 0xFFFF
            : (crc << 1) & 0xFFFF;
      }
    }
    return '$payload${crc.toRadixString(16).toUpperCase().padLeft(4, '0')}';
  }
}
).hasMatch(key)) return false;
    // Pix email, phone (+55...) and tax keys are accepted. EVP random
    // keys use UUID notation, with or without separators.
    return RegExp(r'^\+55[1-9][0-9]{10}$').hasMatch(key) ||
        RegExp(r'^[0-9]{11}$').hasMatch(key) ||
        RegExp(r'^[0-9]{14}$').hasMatch(key) ||
        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(key) ||
        RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
            .hasMatch(key);
  }

  static String generate({
    required String key,
    required String merchantName,
    required String city,
    int? amountCents,
  }) {
    key = key.trim();
    if (!isValidKey(key)) {
      throw ArgumentError('Informe uma chave Pix válida.');
    }
    final name = _ascii(merchantName, 25);
    final merchantCity = _ascii(city, 15);
    if (name.isEmpty || merchantCity.isEmpty) {
      throw ArgumentError('Informe nome do recebedor e cidade.');
    }
    if (amountCents != null && (amountCents <= 0 ||
        amountCents > 9999999999)) {
      throw ArgumentError('Valor de cobrança inválido.');
    }

    final account = _field('00', 'br.gov.bcb.pix') + _field('01', key);
    var payload = _field('00', '01') +
        _field('01', '11') +
        _field('26', account) +
        _field('52', '0000') +
        _field('53', '986');
    if (amountCents != null) {
      final amount = '${amountCents ~/ 100}.'
          '${(amountCents % 100).toString().padLeft(2, '0')}';
      payload += _field('54', amount);
    }
    payload += _field('58', 'BR') +
        _field('59', name) +
        _field('60', merchantCity) +
        _field('62', _field('05', '***')) +
        '6304';
    var crc = 0xFFFF;
    for (final byte in payload.codeUnits) {
      crc ^= byte << 8;
      for (var n = 0; n < 8; n++) {
        crc = (crc & 0x8000) != 0
            ? ((crc << 1) ^ 0x1021) & 0xFFFF
            : (crc << 1) & 0xFFFF;
      }
    }
    return '$payload${crc.toRadixString(16).toUpperCase().padLeft(4, '0')}';
  }
}
