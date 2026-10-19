import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Offline private document folder. Files are never sent to a server.
class DocumentStore {
  const DocumentStore();

  Future<Directory> folder() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, 'MeuOficio', 'Documentos'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> save(String filename, List<int> bytes) async {
    if (bytes.isEmpty) throw StateError('O documento está vazio.');
    final base = filename.replaceAll(RegExp(r'[^a-zA-Z0-9_.-]'), '_');
    final clean = base.toLowerCase().endsWith('.pdf') ? base : '$base.pdf';
    final dir = await folder();
    final now = DateTime.now().millisecondsSinceEpoch;
    final file = File(p.join(dir.path, '${now}_$clean'));
    final temporary = File('${file.path}.tmp');
    try {
      await temporary.writeAsBytes(Uint8List.fromList(bytes), flush: true);
      return await temporary.rename(file.path);
    } finally {
      if (await temporary.exists()) await temporary.delete();
    }
  }

  Future<List<File>> list() async {
    final dir = await folder();
    final items = await dir.list().where((x) =>
        x is File && x.path.toLowerCase().endsWith('.pdf')).cast<File>().toList();
    items.sort((a, b) => b.path.compareTo(a.path));
    return items;
  }

  Future<void> share(File file) async {
    if (!await file.exists()) throw StateError('Documento não encontrado.');
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path)],
      text: 'Documento gerado no Meu Ofício',
    ));
  }
}
