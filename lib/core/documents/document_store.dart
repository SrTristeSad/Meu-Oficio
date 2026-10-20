import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// MediaStore-backed public Documents folder on Android. New PDFs do not
/// belong to app-private storage and remain after uninstalling the app.
class StoredPdf {
  const StoredPdf({
    required this.name,
    required this.uri,
    this.legacyPrivate = false,
  });

  final String name;
  final String uri;
  final bool legacyPrivate;
}

class DocumentStore {
  const DocumentStore({
    MethodChannel channel = _bridge,
    bool? androidOverride,
  }) : _channel = channel, _androidOverride = androidOverride;

  static const folderLabel = 'Documentos/Meu Ofício';
  static const _bridge = MethodChannel(
      'com.srtriste.meu_oficio/public_documents');

  final MethodChannel _channel;
  final bool? _androidOverride;
  bool get _isAndroid => _androidOverride ?? Platform.isAndroid;

  String _cleanName(String filename) {
    final base = filename.replaceAll(RegExp(r'[^a-zA-Z0-9_.-]'), '_');
    return base.toLowerCase().endsWith('.pdf') ? base : '$base.pdf';
  }

  Future<StoredPdf> save(String filename, List<int> bytes) async {
    if (bytes.isEmpty) throw StateError('O documento está vazio.');
    if (!_isAndroid) {
      throw UnsupportedError('A pasta pública de PDFs requer Android.');
    }
    final data = await _channel.invokeMapMethod<String, String>(
      'savePdf',
      {'name': _cleanName(filename), 'bytes': Uint8List.fromList(bytes)},
    );
    if (data == null || data['uri'] == null || data['name'] == null) {
      throw StateError('O Android não confirmou o salvamento do PDF.');
    }
    return StoredPdf(name: data['name']!, uri: data['uri']!);
  }

  Future<List<StoredPdf>> list() async {
    if (!_isAndroid) return const [];
    final items = await _channel.invokeListMethod<Map<dynamic, dynamic>>(
        'listPdfs');
    if (items == null) {
      throw StateError('Não foi possível consultar os PDFs públicos.');
    }
    return [
      for (final item in items)
        if (item['name'] is String && item['uri'] is String)
          StoredPdf(name: item['name'] as String, uri: item['uri'] as String),
    ];
  }

  /// Previously generated PDFs remain recoverable, but no new documents
  /// are written to this private directory.
  Future<List<StoredPdf>> legacyList() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, 'MeuOficio', 'Documentos'));
    if (!await dir.exists()) return const [];
    final files = await dir.list().where((item) =>
        item is File && item.path.toLowerCase().endsWith('.pdf'))
        .cast<File>().toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    return [
      for (final file in files)
        StoredPdf(
          name: p.basename(file.path),
          uri: file.uri.toString(),
          legacyPrivate: true,
        ),
    ];
  }

  /// Move older app-private PDFs only on explicit request from the user.
  /// Never delete the original unless publishing the public copy succeeds.
  Future<StoredPdf> moveLegacyToPublic(StoredPdf legacy) async {
    if (!legacy.legacyPrivate) {
      throw ArgumentError('Este documento já está na pasta pública.');
    }
    final file = File.fromUri(Uri.parse(legacy.uri));
    final root = await getApplicationDocumentsDirectory();
    final permitted = p.canonicalize(
        p.join(root.path, 'MeuOficio', 'Documentos'));
    if (p.canonicalize(p.dirname(file.path)) != permitted ||
        !file.path.toLowerCase().endsWith('.pdf')) {
      throw StateError('Origem do documento não é válida.');
    }
    if (!await file.exists()) throw StateError('PDF antigo não encontrado.');
    final pdf = await save(legacy.name, await file.readAsBytes());
    await file.delete();
    return pdf;
  }

  Future<void> share(StoredPdf pdf) async {
    if (pdf.legacyPrivate) {
      final file = File.fromUri(Uri.parse(pdf.uri));
      if (!await file.exists()) {
        throw StateError('Documento antigo não encontrado.');
      }
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path)],
        text: 'Documento gerado no Meu Ofício',
      ));
      return;
    }
    await _channel.invokeMethod<void>('sharePdf', {'uri': pdf.uri});
  }
}
