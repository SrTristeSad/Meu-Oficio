import 'package:flutter_test/flutter_test.dart';
import 'package:meu_oficio/core/documents/pdf_documents.dart';
import 'package:meu_oficio/data/models.dart';

void main() {
  const service = JobRecord(
    id: 1,
    clientId: 1,
    clientName: 'Cliente Exemplo',
    title: 'Conserto de tomada',
    priceCents: 15000,
    status: 'open',
    createdAt: 100,
    notes: 'Serviço de exemplo',
    paidCents: 5000,
  );

  test('gera orçamento PDF offline com estrutura válida', () async {
    final bytes = await PdfDocuments.quote(service);
    expect(bytes.length, greaterThan(100));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('recibo somente para recebimento declarado', () async {
    final bytes = await PdfDocuments.receipt(service);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    const unpaid = JobRecord(
      id: 2, clientId: null, clientName: 'Teste',
      title: 'Pendente', priceCents: 1000, status: 'open',
      createdAt: 100, notes: '', paidCents: 0,
    );
    await expectLater(PdfDocuments.receipt(unpaid), throwsStateError);
  });
}
