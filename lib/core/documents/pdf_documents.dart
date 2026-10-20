import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../app/app_controller.dart';
import '../../data/models.dart';
import '../utils/money.dart';

/// Generates PDFs entirely on-device. No external fonts or image downloads.
/// These are private documents, NOT official tax invoices.
class PdfDocuments {
  PdfDocuments._();

  static const PdfColor accent = PdfColor.fromInt(0xFF186A60);

  static pw.ThemeData get _theme => pw.ThemeData.withFont(
        base: pw.Font.helvetica(),
        bold: pw.Font.helveticaBold(),
      );

  static pw.MemoryImage? _logoImage(String base64) {
    if (base64.isEmpty) return null;
    try {
      return pw.MemoryImage(base64Decode(base64));
    } catch (_) {
      // Legacy or invalid settings must never prevent PDF generation.
      return null;
    }
  }

  static pw.Widget _heading(String name, String subtitle, {
    String brand = '',
    PdfColor color = accent,
    String layout = 'classic',
    String logoBase64 = '',
  }) {
    final logo = _logoImage(logoBase64);
    final company = brand.trim();

    if (layout == 'modern') {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: color, borderRadius: pw.BorderRadius.circular(5)),
            child: pw.Row(children: [
              if (logo != null) ...[
                pw.Image(logo, width: 68, height: 40,
                    fit: pw.BoxFit.contain),
                pw.SizedBox(width: 11),
              ],
              pw.Expanded(child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (company.isNotEmpty)
                    pw.Text(company, style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 13, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 5),
                  pw.Text(name, style: pw.TextStyle(
                    color: PdfColors.white, fontSize: 19,
                    fontWeight: pw.FontWeight.bold)),
                ],
              )),
            ]),
          ),
          pw.SizedBox(height: 8),
          pw.Text(subtitle, style: const pw.TextStyle(
              fontSize: 10, color: PdfColors.grey700)),
        ],
      );
    }

    final identity = pw.Row(children: [
      if (logo != null) ...[
        pw.Image(logo, width: 65, height: 37, fit: pw.BoxFit.contain),
        pw.SizedBox(width: 9),
      ],
      if (company.isNotEmpty)
        pw.Expanded(child: pw.Text(company, style: pw.TextStyle(
          color: color, fontSize: layout == 'minimal' ? 11 : 13,
          fontWeight: pw.FontWeight.bold))),
    ]);

    if (layout == 'minimal') {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (company.isNotEmpty || logo != null) identity,
          pw.SizedBox(height: 24),
          pw.Text(name, style: pw.TextStyle(
              fontSize: 22, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 5),
          pw.Text(subtitle, style: const pw.TextStyle(
              fontSize: 10, color: PdfColors.grey700)),
          pw.SizedBox(height: 12),
          pw.Divider(color: PdfColors.grey300, thickness: .7),
        ],
      );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (company.isNotEmpty || logo != null) identity,
        pw.SizedBox(height: 12),
        pw.Text(name, style: pw.TextStyle(
            fontSize: 23, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(subtitle, style: const pw.TextStyle(
            fontSize: 10, color: PdfColors.grey700)),
        pw.Divider(color: color, thickness: 1.2),
      ],
    );
  }

  static pw.Widget _detail(String label, String value) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: 104,
              child: pw.Text(label,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Expanded(child: pw.Text(value)),
          ],
        ),
      );

  static pw.Widget Function(pw.Context) _footer(String note) =>
      (context) => pw.Column(children: [
        pw.Divider(color: PdfColors.grey300),
        pw.Text(
          [
            if (note.trim().isNotEmpty) note.trim(),
            'Página ${context.pageNumber} de ${context.pagesCount}',
          ].join('  •  '),
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
      ]);

  static PdfColor _color(String hex) {
    final value = hex.replaceAll('#', '').trim();
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(value)) return accent;
    return PdfColor.fromInt(0xFF000000 | int.parse(value, radix: 16));
  }

  static pw.Widget _professional(String name, String business, String cnpj) =>
      pw.Column(children: [
        if (business.isNotEmpty) _detail('Negócio:', business),
        if (name.isNotEmpty) _detail('Profissional:', name),
        if (cnpj.isNotEmpty) _detail('CNPJ:', cnpj),
      ]);

  static Future<Uint8List> quote(JobRecord job, {
    String professionalName = '', String businessName = '', String cnpj = '',
    String documentBrand = '', String documentFooter = '',
    String documentColor = '186A60',
    String documentLayout = 'classic',
    String documentLogoBase64 = '',
  }) async {
    final doc = pw.Document(theme: _theme);
    final issued = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(42),
      footer: _footer(documentFooter),
      build: (_) => [
        _heading('Orçamento de serviço', 'Emitido em $issued',
          brand: documentBrand.isEmpty ? (businessName.isEmpty ? professionalName : businessName) : documentBrand,
          color: _color(documentColor),
          layout: documentLayout, logoBase64: documentLogoBase64),
        _professional(professionalName, businessName, cnpj),
        pw.SizedBox(height: 14),
        _detail('Cliente:', job.clientName),
        _detail('Serviço:', job.title),
        _detail('Observações:',
            job.notes.isEmpty ? 'Não informadas' : job.notes),
        _detail('Referência:', '#${job.id}'),
        if (job.materialItems.isNotEmpty) ...[
          pw.SizedBox(height: 18),
          pw.Text('Materiais do serviço',
            style: pw.TextStyle(fontSize: 14,
              fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 9),
          for (final item in job.materialItems)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 3),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(child: pw.Text(
                    '${item.name} - ${(item.quantityMilli / 1000).toStringAsFixed(2)} un.')),
                  pw.SizedBox(width: 6),
                  pw.Text(item.payer == 'client'
                    ? 'Por conta do cliente'
                    : 'Incluso no serviço',
                    style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ),
          pw.SizedBox(height: 9),
          pw.Text('Custos internos e lucro não aparecem neste orçamento. '
            'A responsabilidade dos materiais não altera automaticamente '
            'o valor contratado.',
            style: const pw.TextStyle(
              fontSize: 9, color: PdfColors.grey700)),
        ],
        pw.SizedBox(height: 20),
        pw.Container(
          padding: const pw.EdgeInsets.all(14),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Valor proposto',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Text(Money.format(job.priceCents),
                  style: pw.TextStyle(fontSize: 18,
                      fontWeight: pw.FontWeight.bold, color: _color(documentColor))),
            ],
          ),
        ),
        pw.SizedBox(height: 18),
        pw.Text('Este orçamento é uma proposta de serviço. '
          'Não equivale a nota fiscal, comprovante bancário ou '
          'contrato assinado.',
          style: const pw.TextStyle(fontSize: 10,
              color: PdfColors.grey700)),
      ],
    ));
    return doc.save();
  }

  /// Only emit a receipt for a payment recorded as received by the user.
  /// Label it as MANUAL to avoid implying bank verification.
  static Future<Uint8List> receipt(JobRecord job, {
    String professionalName = '', String businessName = '', String cnpj = '',
    String documentBrand = '', String documentFooter = '',
    String documentColor = '186A60',
    String documentLayout = 'classic',
    String documentLogoBase64 = '',
  }) async {
    if (job.paidCents <= 0) {
      throw StateError('Sem pagamento registrado para emitir recibo.');
    }
    final doc = pw.Document(theme: _theme);
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(42),
      footer: _footer(documentFooter),
      build: (_) => [
        _heading('Recibo de recebimento (registro manual)',
          'Emitido em ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
          brand: documentBrand.isEmpty ? (businessName.isEmpty ? professionalName : businessName) : documentBrand,
          color: _color(documentColor),
          layout: documentLayout, logoBase64: documentLogoBase64),
        pw.SizedBox(height: 14),
        _professional(professionalName, businessName, cnpj),
        _detail('Cliente:', job.clientName),
        _detail('Serviço:', job.title),
        _detail('Identificador:', '#${job.id}'),
        _detail('Valor do serviço:', Money.format(job.priceCents)),
        _detail('Recebido registrado:', Money.format(job.paidCents)),
        _detail('Saldo a receber:', Money.format(job.outstandingCents)),
        pw.SizedBox(height: 16),
        pw.Text('A informação de recebimento foi inserida manualmente '
          'pelo profissional. Este documento não confirma a liquidação '
          'pelo banco nem substitui documento fiscal.',
          style: const pw.TextStyle(fontSize: 10,
              color: PdfColors.grey700)),
      ],
    ));
    return doc.save();
  }

  static Future<Uint8List> financeReport({
    required ChartPeriod period,
    required List<ChartPoint> points,
    required List<FinanceEntry> entries,
    String professionalName = '', String businessName = '', String cnpj = '',
    String documentBrand = '', String documentFooter = '',
    String documentColor = '186A60',
    String documentLayout = 'classic',
    String documentLogoBase64 = '',
  }) async {
    final titles = {
      ChartPeriod.week: 'Semana atual',
      ChartPeriod.month: 'Últimos seis meses',
      ChartPeriod.year: 'Últimos quatro anos',
    };
    final now = DateTime.now();
    final from = switch (period) {
      ChartPeriod.week => DateTime(now.year, now.month,
          now.day - now.weekday + 1),
      ChartPeriod.month => DateTime(now.year, now.month - 5),
      ChartPeriod.year => DateTime(now.year - 3),
    };
    final filtered = entries.where((e) =>
        !e.isVoid &&
        e.createdAt >= from.millisecondsSinceEpoch &&
        e.createdAt <= now.millisecondsSinceEpoch).toList();
    final income = filtered.where((e) => e.type == 'income')
        .fold<int>(0, (s, e) => s + e.amountCents);
    final expense = filtered.where((e) => e.type == 'expense')
        .fold<int>(0, (s, e) => s + e.amountCents);
    final doc = pw.Document(theme: _theme);
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(38),
      footer: _footer(documentFooter),
      build: (_) => [
        _heading('Relatório financeiro', titles[period]!,
          brand: documentBrand.isEmpty ? (businessName.isEmpty ? professionalName : businessName) : documentBrand,
          color: _color(documentColor),
          layout: documentLayout, logoBase64: documentLogoBase64),
        _professional(professionalName, businessName, cnpj),
        pw.SizedBox(height: 13),
        _detail('Receitas:', Money.format(income)),
        _detail('Despesas:', Money.format(expense)),
        _detail('Resultado:', Money.format(income - expense)),
        pw.SizedBox(height: 16),
        pw.Text('Evolução do período',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 7),
        pw.TableHelper.fromTextArray(
          headers: ['Período', 'Receitas', 'Despesas', 'Resultado'],
          headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold, color: PdfColors.white),
          headerDecoration: pw.BoxDecoration(color: _color(documentColor)),
          cellAlignment: pw.Alignment.centerLeft,
          cellStyle: const pw.TextStyle(fontSize: 9),
          data: [
            for (final p in points)
              [p.label, Money.format(p.income), Money.format(p.expense),
                Money.format(p.income - p.expense)],
          ],
        ),
        pw.SizedBox(height: 20),
        pw.Text('Lançamentos realizados',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 7),
        if (filtered.isEmpty)
          pw.Text('Não há lançamentos para este período.'),
        if (filtered.isNotEmpty)
          pw.TableHelper.fromTextArray(
            headers: ['Data', 'Tipo', 'Descrição', 'Valor'],
            headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            headerDecoration: pw.BoxDecoration(color: _color(documentColor)),
            cellStyle: const pw.TextStyle(fontSize: 9),
            data: [
              for (final item in filtered)
                [
                  DateFormat('dd/MM/yyyy').format(
                    DateTime.fromMillisecondsSinceEpoch(item.createdAt)),
                  item.type == 'income' ? 'Receita' : 'Despesa',
                  item.note.isEmpty ? 'Sem descrição' : item.note,
                  Money.format(item.amountCents),
                ],
            ],
          ),
      ],
    ));
    return doc.save();
  }
}
