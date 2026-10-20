import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/core/documents/document_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.srtriste.meu_oficio/public_documents');
  const store = DocumentStore(channel: channel, androidOverride: true);
  final messenger = TestDefaultBinaryMessengerBinding.instance
      .defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('PDF é enviado ao Android para a pasta pública, sem gravação privada',
      () async {
    final contents = Uint8List.fromList([37, 80, 68, 70, 45]);
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'savePdf');
      final args = call.arguments as Map<dynamic, dynamic>;
      expect(args['name'], 'orcamento_1.pdf');
      expect(args['bytes'], contents);
      return <String, String>{
        'name': '123_orcamento_1.pdf',
        'uri': 'content://media/external_primary/file/44',
      };
    });
    final file = await store.save('orcamento 1', contents);
    expect(file.name, '123_orcamento_1.pdf');
    expect(file.uri, 'content://media/external_primary/file/44');
    expect(file.legacyPrivate, isFalse);
  });

  test('lista os documentos públicos e compartilha seu URI', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'listPdfs') {
        return <Map<String, String>>[
          {'name': 'orcamento.pdf', 'uri': 'content://media/external/file/4'}
        ];
      }
      if (call.method == 'sharePdf') {
        expect((call.arguments as Map)['uri'],
          'content://media/external/file/4');
        return null;
      }
      throw StateError('Método inesperado: ${call.method}');
    });

    final pdfs = await store.list();
    expect(pdfs, hasLength(1));
    expect(pdfs.single.name, 'orcamento.pdf');
    await store.share(pdfs.single);
    expect(calls, ['listPdfs', 'sharePdf']);
  });

  test('recusa salvar PDF vazio', () async {
    await expectLater(store.save('vazio.pdf', const []), throwsStateError);
  });

  test('propaga falha de publicação em vez de salvar ocultamente', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(
        code: 'PUBLIC_PDF_ERROR',
        message: 'Não foi possível gravar na pasta Documentos.',
      );
    });
    await expectLater(
        store.save('teste.pdf', [37, 80, 68, 70]), throwsA(isA<PlatformException>()));
  });
}
