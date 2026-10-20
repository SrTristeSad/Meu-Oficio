import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:meu_oficio/app/app_controller.dart';
import 'package:meu_oficio/core/documents/pdf_documents.dart';
import 'package:meu_oficio/data/app_database.dart';
import 'package:meu_oficio/data/management_repository.dart';
import 'package:meu_oficio/data/models.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    ffi.sqfliteFfiInit();
    databaseFactory = ffi.databaseFactoryFfiNoIsolate;
  });

  late Directory folder;
  late Database db;
  late AppController controller;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('oficio_pdf_style_');
    db = await const AppDatabase().open(
      pathOverride: '${folder.path}/styles.sqlite',
    );
    controller = AppController(ManagementRepository(db));
    await controller.refresh();
  });

  tearDown(() async {
    controller.dispose();
    await db.close();
    await folder.delete(recursive: true);
  });

  test('persiste paleta, modelo e logotipo no banco sem alterar perfil', () async {
    final logo = base64Encode(img.encodeJpg(img.Image(width: 4, height: 4)));
    await controller.saveDocumentAppearance(
      brand: 'Minha Oficina',
      footer: 'Obrigado pela preferência',
      color: '205A9C',
      layout: 'modern',
      logoBase64: logo,
    );

    final another = AppController(ManagementRepository(db));
    await another.refresh();
    expect(another.documentBrand, 'Minha Oficina');
    expect(another.documentFooter, 'Obrigado pela preferência');
    expect(another.documentColor, '205A9C');
    expect(another.documentLayout, 'modern');
    expect(another.documentLogoBase64, logo);
    expect(another.ownerName, isEmpty);
    another.dispose();
  });

  test('modelo inválido não grava dados parcialmente', () async {
    await expectLater(
      controller.saveDocumentAppearance(
        brand: 'Nunca salvar', footer: '',
        color: '205A9C', layout: 'desconhecido', logoBase64: '',
      ),
      throwsArgumentError,
    );
    await controller.refresh();
    expect(controller.documentBrand, isEmpty);
    expect(controller.documentLayout, 'classic');
  });

  test('modelos geram PDFs válidos com logotipo', () async {
    const job = JobRecord(
      id: 1, clientId: 1, clientName: 'Cliente Exemplo',
      title: 'Serviço de teste', priceCents: 35000,
      status: 'open', createdAt: 100,
      notes: '', paidCents: 10000,
    );
    final logo = base64Encode(img.encodeJpg(img.Image(width: 4, height: 4)));
    for (final layout in ['classic', 'modern', 'minimal']) {
      final budget = await PdfDocuments.quote(
        job, documentLayout: layout, documentColor: '205A9C',
        documentBrand: 'Meu negócio', documentLogoBase64: logo,
      );
      expect(String.fromCharCodes(budget.take(4)), '%PDF');

      final receipt = await PdfDocuments.receipt(
        job, documentLayout: layout, documentColor: '205A9C',
        documentBrand: 'Meu negócio', documentLogoBase64: logo,
      );
      expect(String.fromCharCodes(receipt.take(4)), '%PDF');

      final report = await PdfDocuments.financeReport(
        period: ChartPeriod.month,
        points: const [ChartPoint('Out', 35000, 10000)],
        entries: const [],
        documentLayout: layout, documentColor: '205A9C',
        documentBrand: 'Meu negócio', documentLogoBase64: logo,
      );
      expect(String.fromCharCodes(report.take(4)), '%PDF');
    }
  });
}
