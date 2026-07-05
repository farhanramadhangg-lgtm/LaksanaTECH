import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:vector_math/vector_math_64.dart' show Matrix4;

import '../models/company_profile.dart';
import '../models/document.dart';
import 'formatters.dart';
import 'terbilang.dart';

/// Membangun PDF dokumen secara native (paket `pdf`), tanpa WebView Android.
/// Layout meniru template HTML di assets/templates (ukuran CSS px -> pt).
class PdfBuilder {
  pw.MemoryImage? _bundledLogo;

  Future<pw.MemoryImage> _defaultLogo() async {
    if (_bundledLogo != null) return _bundledLogo!;
    final data = await rootBundle.load('assets/images/logo.png');
    _bundledLogo = pw.MemoryImage(data.buffer.asUint8List());
    return _bundledLogo!;
  }

  static pw.MemoryImage? _fromDataUri(String? uri) {
    if (uri == null) return null;
    final i = uri.indexOf(',');
    if (i < 0) return null;
    try {
      return pw.MemoryImage(base64Decode(uri.substring(i + 1)));
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List> build(CompanyProfile c, DocumentData d) async {
    pw.MemoryImage? logo;
    if (c.useKop && c.useLogo) {
      logo = _fromDataUri(c.logoDataUri) ?? await _defaultLogo();
    }
    final sig = (d.includeSignature) ? _fromDataUri(c.signatureDataUri) : null;
    final stamp = (d.includeStamp) ? _fromDataUri(c.stampDataUri) : null;

    final doc = _DocPdf(c, d, logo: logo, sig: sig, stamp: stamp);
    return doc.build();
  }
}

// 1 CSS px = 0.75 pt
double _px(num v) => v * 0.75;

pw.TextAlign _textAlign(AlignOpt a) => switch (a) {
      AlignOpt.left => pw.TextAlign.left,
      AlignOpt.center => pw.TextAlign.center,
      AlignOpt.right => pw.TextAlign.right,
    };

pw.Alignment _boxAlign(AlignOpt a) => switch (a) {
      AlignOpt.left => pw.Alignment.centerLeft,
      AlignOpt.center => pw.Alignment.center,
      AlignOpt.right => pw.Alignment.centerRight,
    };

pw.CrossAxisAlignment _crossAlign(AlignOpt a) => switch (a) {
      AlignOpt.left => pw.CrossAxisAlignment.start,
      AlignOpt.center => pw.CrossAxisAlignment.center,
      AlignOpt.right => pw.CrossAxisAlignment.end,
    };

class _DocPdf {
  final CompanyProfile c;
  final DocumentData d;
  final pw.MemoryImage? logo;
  final pw.MemoryImage? sig;
  final pw.MemoryImage? stamp;

  late final PdfColor theme;
  late final PdfColor themeText;

  static const _ink = PdfColor.fromInt(0xFF333333);
  static const _border = PdfColor.fromInt(0xFFDDDDDD);
  static const _gray555 = PdfColor.fromInt(0xFF555555);
  static const _gray444 = PdfColor.fromInt(0xFF444444);
  static const _gray666 = PdfColor.fromInt(0xFF666666);
  static const _rowBg = PdfColor.fromInt(0xFFF8F9FA);
  static const _sisaBg = PdfColor.fromInt(0xFFFFF3E0);
  static const _terbilangBg = PdfColor.fromInt(0xFFD0D0D0);
  static const _lineDark = PdfColor.fromInt(0xFF333333);

  late final pw.TextStyle base; // body 13px
  late final pw.TextStyle small; // 12px
  late final pw.TextStyle boldTheme;

  _DocPdf(this.c, this.d, {this.logo, this.sig, this.stamp}) {
    theme = PdfColor.fromInt(c.themeColor | 0xFF000000);
    final argb = c.themeColor;
    final r = (argb >> 16) & 0xFF, g = (argb >> 8) & 0xFF, b = argb & 0xFF;
    final lum = 0.299 * r + 0.587 * g + 0.114 * b;
    themeText = lum > 150 ? PdfColors.black : PdfColors.white;

    base = pw.TextStyle(fontSize: _px(13), color: _ink);
    small = pw.TextStyle(fontSize: _px(12), color: _ink);
    boldTheme = pw.TextStyle(
        fontSize: _px(13), color: theme, fontWeight: pw.FontWeight.bold);
  }

  bool get pricing => d.docType.hasPricing;
  AlignOpt get titleAlign => AlignOpt.values[d.titleAlignIndex];

  Future<Uint8List> build() async {
    final doc = pw.Document();
    final clean =
        d.docType == DocType.invoice && c.invoiceStyle == InvoiceStyle.clean;
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: clean
            ? const pw.EdgeInsets.fromLTRB(
                18 * PdfPageFormat.mm, 16 * PdfPageFormat.mm,
                18 * PdfPageFormat.mm, 16 * PdfPageFormat.mm)
            : const pw.EdgeInsets.all(15 * PdfPageFormat.mm),
        theme: pw.ThemeData(defaultTextStyle: base),
        build: (_) => clean ? _cleanInvoice() : [
          _header(),
          if (!d.titleInHeader) _titleBlock(below: true),
          _metaRow(),
          if (d.docType == DocType.quote) ...[
            pw.Padding(
              padding: pw.EdgeInsets.only(bottom: _px(20)),
              child: pw.Text(
                'Dengan hormat,\nBersama ini kami sampaikan penawaran harga '
                'untuk pekerjaan/pengadaan barang sebagai berikut:',
                style: base.copyWith(lineSpacing: 3),
              ),
            ),
          ],
          if (d.docType == DocType.delivery)
            pw.Padding(
              padding: pw.EdgeInsets.only(bottom: _px(14)),
              child: pw.Text(
                  'Dengan ini kami kirimkan barang-barang tersebut di bawah ini:'),
            ),
          _itemsTable(),
          if (pricing) _subtotalRow(),
          if (pricing) pw.SizedBox(height: _px(25)),
          if (pricing) _totals(),
          if (d.docType == DocType.invoice) ...[
            pw.SizedBox(height: _px(20)),
            _terbilang(),
          ],
          if (pricing) _terms(),
          if (pricing) _bank(),
          if (d.docType == DocType.delivery)
            pw.Padding(
              padding: pw.EdgeInsets.only(top: _px(14)),
              child: pw.Text(
                'Mohon diperiksa dan ditandatangani sebagai bukti penerimaan '
                'barang,\nbahwa barang sudah diterima dan dalam keadaan baik.',
                style: base.copyWith(lineSpacing: 3),
              ),
            ),
          pw.SizedBox(height: _px(40)),
          d.docType == DocType.delivery ? _footerDelivery() : _footerSingle(),
        ],
      ),
    );
    return doc.save();
  }

  // ============================================================
  //  GAYA MINIMALIS (clean) — meniru contoh invoice profesional
  // ============================================================

  static const _cleanInk = PdfColor.fromInt(0xFF2B2B2B);
  static const _cleanGray = PdfColor.fromInt(0xFF8A8A8A);
  static const _cleanBand = PdfColor.fromInt(0xFFF2F3F4);
  static const _cleanLine = PdfColor.fromInt(0xFFE3E5E7);

  /// Warna tema dicerahkan menuju putih (aksen halus, tidak mencolok).
  PdfColor _tint(PdfColor col, double t) => PdfColor(
        col.red + (1 - col.red) * t,
        col.green + (1 - col.green) * t,
        col.blue + (1 - col.blue) * t,
      );

  /// "Rp2.080.000,00"
  String _rp2(num v) => 'Rp${rupiah(v)},00';

  pw.TextStyle get _cBase =>
      pw.TextStyle(fontSize: _px(12.5), color: _cleanInk);
  pw.TextStyle get _cSmall =>
      pw.TextStyle(fontSize: _px(11.5), color: _cleanInk);

  List<pw.Widget> _cleanInvoice() {
    return [
      _cleanHeader(),
      pw.SizedBox(height: _px(6)),
      pw.Container(height: _px(2), color: theme),
      pw.SizedBox(height: _px(14)),
      _cleanKepada(),
      pw.SizedBox(height: _px(18)),
      _cleanItems(),
      pw.SizedBox(height: _px(16)),
      _cleanTotals(),
      pw.SizedBox(height: _px(10)),
      _cleanPayable(),
      pw.SizedBox(height: _px(22)),
      _cleanNotes(),
      pw.SizedBox(height: _px(26)),
      _cleanAgreement(),
      pw.SizedBox(height: _px(34)),
      _cleanSignatures(),
    ];
  }

  pw.Widget _cleanHeader() {
    final infoLines = <String>[
      if (c.address.trim().isNotEmpty) c.address.trim(),
      if (c.phone.trim().isNotEmpty) c.phone.trim(),
    ];
    final right = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Text('Invoice',
            style: pw.TextStyle(
                fontSize: _px(26),
                color: _cleanInk,
                fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: _px(6)),
        pw.Text(c.companyName,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(
                fontSize: _px(13), fontWeight: pw.FontWeight.bold)),
        if (c.email.trim().isNotEmpty)
          pw.Text(c.email.trim(),
              style: pw.TextStyle(
                  fontSize: _px(11),
                  color: _cleanGray,
                  fontStyle: pw.FontStyle.italic)),
        if (infoLines.isNotEmpty) pw.SizedBox(height: _px(8)),
        for (final line in infoLines)
          pw.Text(line,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(fontSize: _px(11), color: _cleanGray)),
      ],
    );

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (c.useKop && c.useLogo && logo != null)
          pw.Container(
            constraints:
                pw.BoxConstraints(maxHeight: _px(90), maxWidth: _px(150)),
            child: pw.Image(logo!, fit: pw.BoxFit.contain),
          ),
        pw.Expanded(child: pw.SizedBox()),
        right,
      ],
    );
  }

  pw.Widget _cleanKepada() {
    final hasCompany = d.clientCompany.trim().isNotEmpty;
    final clientName = d.clientName.trim();
    final left = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Kepada',
            style: pw.TextStyle(
                fontSize: _px(12), fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: _px(3)),
        if (hasCompany)
          pw.Text(d.clientCompany.trim(), style: _cSmall),
        if (clientName.isNotEmpty)
          pw.Text('${c.upPrefix}. $clientName',
              style: _cSmall.copyWith(color: _cleanGray)),
        if (d.clientAddress.trim().isNotEmpty)
          pw.Text(d.clientAddress.trim().replaceAll('\n', ', '),
              style: _cSmall.copyWith(color: _cleanGray)),
        if (d.clientPhone.trim().isNotEmpty)
          pw.Text(d.clientPhone.trim(),
              style: _cSmall.copyWith(color: _cleanGray)),
      ],
    );

    pw.Widget metaRow(String label, String value, {bool boldValue = false}) {
      return pw.Padding(
        padding: pw.EdgeInsets.only(bottom: _px(2)),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style: pw.TextStyle(
                    fontSize: _px(11.5), fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(width: _px(14)),
            pw.SizedBox(
              width: _px(120),
              child: pw.Text(value,
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(
                      fontSize: _px(11.5),
                      color: boldValue ? _cleanInk : _cleanGray,
                      fontWeight: boldValue
                          ? pw.FontWeight.bold
                          : pw.FontWeight.normal)),
            ),
          ],
        ),
      );
    }

    final right = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        metaRow('Nomor',
            d.docNumber.trim().isEmpty ? '-' : d.docNumber.trim(),
            boldValue: true),
        metaRow('Tanggal', tanggalIndo(d.date)),
        if (d.poRef.trim().isNotEmpty) metaRow('No. PO', d.poRef.trim()),
      ],
    );

    return pw.Container(
      color: _cleanBand,
      padding: pw.EdgeInsets.symmetric(horizontal: _px(16), vertical: _px(14)),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(child: left),
          pw.SizedBox(width: _px(12)),
          right,
        ],
      ),
    );
  }

  // lebar kolom tabel (pt) — kolom Barang mengisi sisa via Expanded
  static final _cwQty = _px(55);
  static final _cwHarga = _px(120);
  static final _cwJumlah = _px(130);

  pw.Widget _cleanItems() {
    pw.Widget headCell(String t, pw.TextAlign a, double? w) {
      final txt = pw.Text(t,
          textAlign: a,
          style: pw.TextStyle(
              fontSize: _px(11.5),
              fontWeight: pw.FontWeight.bold,
              color: _cleanInk));
      return w == null ? pw.Expanded(child: txt) : pw.SizedBox(width: w, child: txt);
    }

    final header = pw.Padding(
      padding: pw.EdgeInsets.only(bottom: _px(8)),
      child: pw.Row(children: [
        headCell('Barang', pw.TextAlign.left, null),
        headCell('Qty', pw.TextAlign.center, _cwQty),
        headCell('Harga', pw.TextAlign.right, _cwHarga),
        headCell('Jumlah', pw.TextAlign.right, _cwJumlah),
      ]),
    );

    final items = _visibleItems;
    final rows = <pw.Widget>[];
    for (final it in items) {
      rows.add(pw.Padding(
        padding: pw.EdgeInsets.symmetric(vertical: _px(7)),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(it.name,
                      style: _cSmall.copyWith(fontWeight: pw.FontWeight.bold)),
                  if (it.description.trim().isNotEmpty)
                    pw.Text(it.description.trim(),
                        style: pw.TextStyle(
                            fontSize: _px(10), color: _cleanGray)),
                ],
              ),
            ),
            pw.SizedBox(
                width: _cwQty,
                child: pw.Text(angka(it.quantity),
                    textAlign: pw.TextAlign.center, style: _cSmall)),
            pw.SizedBox(
                width: _cwHarga,
                child: pw.Text(_rp2(it.price),
                    textAlign: pw.TextAlign.right, style: _cSmall)),
            pw.SizedBox(
                width: _cwJumlah,
                child: pw.Text(_rp2(it.lineTotal),
                    textAlign: pw.TextAlign.right, style: _cSmall)),
          ],
        ),
      ));
      rows.add(pw.Container(height: 0.7, color: _cleanLine));
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        header,
        pw.Container(height: _px(1.2), color: theme),
        ...rows,
      ],
    );
  }

  pw.Widget _cleanTotals() {
    pw.Widget line(String label, String value,
        {bool bold = false, PdfColor? valueColor}) {
      return pw.Padding(
        padding: pw.EdgeInsets.only(bottom: _px(5)),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            pw.Text(label,
                style: pw.TextStyle(
                    fontSize: _px(12),
                    color: _cleanInk,
                    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
            pw.SizedBox(width: _px(30)),
            pw.SizedBox(
              width: _cwJumlah,
              child: pw.Text(value,
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(
                      fontSize: _px(12),
                      color: valueColor ?? _cleanInk,
                      fontWeight:
                          bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
            ),
          ],
        ),
      );
    }

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.SizedBox(
          width: _px(300),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              line('Subtotal', _rp2(d.subtotal)),
              line('Discount',
                  d.globalDiscount > 0 ? '- ${_rp2(d.globalDiscount)}' : '0,00'),
              if (d.useTax)
                line('PPN ${angka(d.taxRate)}%', _rp2(d.taxAmount)),
              pw.Container(
                width: _px(230),
                margin: pw.EdgeInsets.symmetric(vertical: _px(4)),
                height: 0.7,
                color: _cleanLine,
              ),
              line('Total', _rp2(d.totalAmount), bold: true),
              if (d.useDP)
                line('DP (${angka(d.dpPercent)}%)', _rp2(d.dpAmount)),
              if (d.useDP && !d.usePelunasan)
                line('Sisa', _rp2(d.sisaBayar),
                    bold: true, valueColor: theme),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _cleanPayable() {
    final due =
        (d.useDP && !d.usePelunasan) ? d.sisaBayar : d.totalAmount;
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Container(
          width: _px(300),
          padding:
              pw.EdgeInsets.symmetric(horizontal: _px(16), vertical: _px(12)),
          decoration: pw.BoxDecoration(
            color: _tint(theme, 0.90),
            border: pw.Border(left: pw.BorderSide(color: theme, width: _px(3))),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Jumlah yang Harus Dibayar',
                  style: pw.TextStyle(fontSize: _px(11.5), color: _cleanGray)),
              pw.SizedBox(height: _px(4)),
              pw.Text('Rp ${rupiah(due)}',
                  style: pw.TextStyle(
                      fontSize: _px(22),
                      color: theme,
                      fontWeight: pw.FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _cleanNotes() {
    final lines = <String>[];
    if (d.includeBank && c.bankName.trim().isNotEmpty) {
      final parts = <String>['Pembayaran ditransfer ke ${c.bankName.trim()}'];
      if (c.bankAccountNumber.trim().isNotEmpty) {
        parts.add('No. Rek ${c.bankAccountNumber.trim()}');
      }
      if (c.bankAccountName.trim().isNotEmpty) {
        parts.add('a.n. ${c.bankAccountName.trim()}');
      }
      lines.add(parts.join(' '));
    }
    lines.addAll(d.terms.where((e) => e.trim().isNotEmpty).map((e) => e.trim()));
    if (lines.isEmpty) return pw.SizedBox();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Catatan :',
            style: pw.TextStyle(fontSize: _px(13), color: _cleanInk)),
        pw.SizedBox(height: _px(4)),
        for (final l in lines)
          pw.Padding(
            padding: pw.EdgeInsets.only(bottom: _px(2)),
            child: pw.Text(l,
                style: pw.TextStyle(fontSize: _px(11), color: _cleanGray)),
          ),
      ],
    );
  }

  pw.Widget _cleanAgreement() {
    return pw.Text(
      'Dengan menandatangani dokumen ini, pelanggan setuju dengan layanan dan '
      'persyaratan yang tercantum dalam dokumen ini.',
      style: pw.TextStyle(fontSize: _px(10.5), color: _cleanGray),
    );
  }

  pw.Widget _cleanSignatures() {
    final signer = c.signerName.trim().isEmpty
        ? c.companyName.trim()
        : c.signerName.trim();
    final client = d.clientCompany.trim().isNotEmpty
        ? d.clientCompany.trim()
        : (d.clientName.trim().isNotEmpty ? d.clientName.trim() : '(..............)');

    // area tanda tangan/stempel penerbit (kiri)
    final issuerArea = _stampArea();

    pw.Widget column({
      required String heading,
      required pw.Widget area,
      required pw.Widget bottom,
    }) {
      return pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(heading,
                textAlign: pw.TextAlign.center,
                style:
                    _cSmall.copyWith(fontWeight: pw.FontWeight.bold)),
            area,
            pw.Container(
              width: _px(170),
              height: 0.8,
              color: _cleanLine,
            ),
            pw.SizedBox(height: _px(4)),
            bottom,
          ],
        ),
      );
    }

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        column(
          heading: signer,
          area: issuerArea,
          bottom: pw.Text(tanggalIndo(d.date),
              style: pw.TextStyle(fontSize: _px(10.5), color: _cleanGray)),
        ),
        pw.SizedBox(width: _px(30)),
        column(
          heading: client,
          area: pw.SizedBox(height: 66 + 2 * _px(10)),
          bottom: pw.Text('(        /        /        )',
              style: pw.TextStyle(fontSize: _px(10.5), color: _cleanGray)),
        ),
      ],
    );
  }

  // ---------- header / kop ----------

  pw.Widget _header() {
    final kop = c.useKop ? _kop() : pw.SizedBox();
    final child = d.titleInHeader
        ? pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: kop),
              pw.Expanded(child: _titleBlock(below: false)),
            ],
          )
        : kop;
    return pw.Container(
      padding: pw.EdgeInsets.only(bottom: _px(15)),
      margin: pw.EdgeInsets.only(bottom: _px(20)),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: theme, width: _px(3))),
      ),
      child: child,
    );
  }

  pw.Widget _kop() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        if (logo != null)
          pw.Align(
            alignment: _boxAlign(c.logoAlign),
            child: pw.Container(
              margin: pw.EdgeInsets.only(bottom: _px(8)),
              constraints: pw.BoxConstraints(
                  maxHeight: _px(78), maxWidth: _px(220)),
              child: pw.Image(logo!, fit: pw.BoxFit.contain),
            ),
          ),
        pw.Padding(
          padding: pw.EdgeInsets.only(bottom: _px(8)),
          child: pw.Text(
            c.companyName,
            textAlign: _textAlign(c.nameAlign),
            style: pw.TextStyle(
                fontSize: _px(22),
                color: theme,
                fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Text(
          [
            c.address.replaceAll('\n', ' '),
            if (c.email.trim().isNotEmpty) 'Email: ${c.email.trim()}',
            if (c.phone.trim().isNotEmpty) 'Telp: ${c.phone.trim()}',
          ].join('\n'),
          textAlign: _textAlign(c.infoAlign),
          style: pw.TextStyle(fontSize: _px(12), color: _gray555),
        ),
      ],
    );
  }

  pw.Widget _titleBlock({required bool below}) {
    final ts = _px(d.titleFontSize);
    final subSize = ts * 0.55;
    final subtitle = d.docSubtitle.trim();
    return pw.Container(
      margin: below ? pw.EdgeInsets.symmetric(vertical: _px(12)) : null,
      child: pw.Column(
        crossAxisAlignment: _crossAlign(titleAlign),
        children: [
          pw.Text(
            d.docType.title,
            textAlign: _textAlign(titleAlign),
            style: pw.TextStyle(
                fontSize: ts, color: theme, fontWeight: pw.FontWeight.bold),
          ),
          if (d.docType == DocType.quote)
            pw.Padding(
              padding: pw.EdgeInsets.only(top: _px(2)),
              child: pw.Text(
                'PENAWARAN',
                textAlign: _textAlign(titleAlign),
                style: pw.TextStyle(
                    fontSize: subSize,
                    color: theme,
                    letterSpacing: subSize * 0.3),
              ),
            ),
          if (d.docType != DocType.delivery && subtitle.isNotEmpty)
            pw.Padding(
              padding: pw.EdgeInsets.only(top: _px(2)),
              child: pw.Text(subtitle,
                  textAlign: _textAlign(titleAlign),
                  style: pw.TextStyle(fontSize: _px(14), color: theme)),
            ),
        ],
      ),
    );
  }

  // ---------- meta / klien ----------

  pw.TextSpan _b(String s) => pw.TextSpan(text: s, style: boldTheme);

  pw.Widget _metaRow() {
    final hasCompany = d.clientCompany.trim().isNotEmpty;
    final clientName = d.clientName.trim().isEmpty ? '-' : d.clientName.trim();
    final spans = <pw.TextSpan>[
      _b('Kepada Yth:\n'),
      if (hasCompany) ...[
        _b(d.clientCompany.trim()),
        const pw.TextSpan(text: '\n'),
        if (d.clientAddress.trim().isNotEmpty)
          pw.TextSpan(text: '${d.clientAddress.trim()}\n'),
        if (d.clientPhone.trim().isNotEmpty)
          pw.TextSpan(text: '${d.clientPhone.trim()}\n'),
        pw.TextSpan(text: '\nUP : ${c.upPrefix}. $clientName'),
      ] else ...[
        pw.TextSpan(text: 'UP : ${c.upPrefix}. '),
        _b(clientName),
        if (d.clientPhone.trim().isNotEmpty)
          pw.TextSpan(text: '\n${d.clientPhone.trim()}'),
      ],
      if (d.projectName.trim().isNotEmpty) ...[
        const pw.TextSpan(text: '\nProyek : '),
        _b(d.projectName.trim()),
      ],
    ];

    final numberLabel =
        d.docType == DocType.invoice ? 'No. Invoice:' : 'Nomor :';
    final docNumber = d.docNumber.trim().isEmpty ? '-' : d.docNumber.trim();

    pw.Widget metaLine(String label, String value) => pw.Padding(
          padding: pw.EdgeInsets.only(bottom: _px(4)),
          child: pw.RichText(
            textAlign: pw.TextAlign.right,
            text: pw.TextSpan(style: base, children: [
              _b('$label '),
              pw.TextSpan(text: value),
            ]),
          ),
        );

    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: _px(25)),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.RichText(
                text: pw.TextSpan(
                    style: base.copyWith(lineSpacing: 2), children: spans)),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              metaLine(numberLabel, docNumber),
              metaLine('Tanggal:', tanggalIndo(d.date)),
              if (d.poRef.trim().isNotEmpty)
                metaLine('PO Ref:', d.poRef.trim()),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- tabel barang ----------

  List<Item> get _visibleItems =>
      d.items.where((it) => it.name.trim().isNotEmpty).toList();

  pw.Widget _cell(pw.Widget child, {pw.Alignment align = pw.Alignment.centerLeft}) {
    return pw.Container(
      padding: pw.EdgeInsets.symmetric(horizontal: _px(12), vertical: _px(10)),
      alignment: align,
      child: child,
    );
  }

  pw.Widget _headCell(String text) => pw.Container(
        padding:
            pw.EdgeInsets.symmetric(horizontal: _px(4), vertical: _px(10)),
        alignment: pw.Alignment.center,
        child: pw.Text(text,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
                fontSize: _px(12),
                color: themeText,
                fontWeight: pw.FontWeight.bold)),
      );

  pw.Widget _nameCell(Item it) {
    final desc = it.description.trim();
    return _cell(pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(it.name,
            style: small.copyWith(fontWeight: pw.FontWeight.bold)),
        if (desc.isNotEmpty)
          pw.Padding(
            padding: pw.EdgeInsets.only(top: _px(2)),
            child: pw.Text(desc,
                style: pw.TextStyle(fontSize: _px(12) - 2, color: _gray444)),
          ),
      ],
    ));
  }

  pw.Widget _itemsTable() {
    final items = _visibleItems;
    final showDisc = pricing && d.hasAnyItemDiscount;

    final columnWidths = <int, pw.TableColumnWidth>{};
    final headers = <pw.Widget>[];
    if (pricing) {
      var col = 0;
      columnWidths[col++] = pw.FixedColumnWidth(_px(40));
      columnWidths[col++] = const pw.FlexColumnWidth();
      columnWidths[col++] = pw.FixedColumnWidth(_px(60));
      columnWidths[col++] = pw.FixedColumnWidth(_px(60));
      columnWidths[col++] = pw.FixedColumnWidth(_px(130));
      if (showDisc) columnWidths[col++] = pw.FixedColumnWidth(_px(70));
      columnWidths[col++] = pw.FixedColumnWidth(_px(130));
      headers.addAll([
        _headCell('No'),
        _headCell('Deskripsi Barang'),
        _headCell('Qty'),
        _headCell('Satuan'),
        _headCell('Harga Satuan'),
        if (showDisc) _headCell('Diskon'),
        _headCell('Jumlah'),
      ]);
    } else {
      columnWidths.addAll({
        0: pw.FixedColumnWidth(_px(40)),
        1: const pw.FlexColumnWidth(2),
        2: pw.FixedColumnWidth(_px(80)),
        3: pw.FixedColumnWidth(_px(60)),
        4: const pw.FlexColumnWidth(1.2),
      });
      headers.addAll([
        _headCell('No'),
        _headCell('Deskripsi Barang'),
        _headCell('Qty'),
        _headCell('Satuan'),
        _headCell('Keterangan'),
      ]);
    }

    pw.Widget center(String s) =>
        _cell(pw.Text(s, style: small), align: pw.Alignment.topCenter);
    pw.Widget right(String s) => _cell(
        pw.Text(s, style: small, textAlign: pw.TextAlign.right),
        align: pw.Alignment.topRight);

    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: pw.BoxDecoration(color: theme),
        children: headers,
      ),
      for (var i = 0; i < items.length; i++)
        pw.TableRow(children: [
          center('${i + 1}'),
          _nameCell(items[i]),
          center(angka(items[i].quantity)),
          center(items[i].unit),
          if (pricing) right('Rp ${rupiah(items[i].price)}'),
          if (showDisc) center('${angka(items[i].discount)}%'),
          if (pricing) right('Rp ${rupiah(items[i].lineTotal)}'),
          if (!pricing) _cell(pw.SizedBox(height: _px(30))),
        ]),
    ];

    return pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.75),
      columnWidths: columnWidths,
      children: rows,
    );
  }

  /// Baris SUBTOTAL menyatu di bawah tabel (meniru baris colspan di HTML).
  pw.Widget _subtotalRow() {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border(
          left: const pw.BorderSide(color: _border, width: 0.75),
          right: const pw.BorderSide(color: _border, width: 0.75),
          bottom: const pw.BorderSide(color: _border, width: 0.75),
          top: pw.BorderSide(color: _border, width: _px(2)),
        ),
      ),
      child: pw.Row(children: [
        pw.Expanded(
          child: _cell(
              pw.Text('SUBTOTAL :',
                  textAlign: pw.TextAlign.right, style: boldTheme),
              align: pw.Alignment.centerRight),
        ),
        pw.Container(
          width: _px(130),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
                left: pw.BorderSide(color: _border, width: 0.75)),
          ),
          child: _cell(
              pw.Text('Rp ${rupiah(d.subtotal)}',
                  style: small.copyWith(fontWeight: pw.FontWeight.bold),
                  textAlign: pw.TextAlign.right),
              align: pw.Alignment.centerRight),
        ),
      ]),
    );
  }

  // ---------- totals ----------

  pw.Widget _totalLine(
    String label,
    String value, {
    PdfColor? bg,
    PdfColor? labelColor,
    PdfColor? valueColor,
    bool valueBold = false,
    double? fontSize,
    double? padV,
  }) {
    final fs = fontSize ?? _px(13);
    return pw.Container(
      color: bg ?? _rowBg,
      padding: pw.EdgeInsets.symmetric(
          horizontal: _px(12), vertical: padV ?? _px(8)),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label,
              style: pw.TextStyle(
                  fontSize: fs,
                  color: labelColor ?? theme,
                  fontWeight: pw.FontWeight.bold)),
          pw.Text(value,
              style: pw.TextStyle(
                  fontSize: fs,
                  color: valueColor ?? _ink,
                  fontWeight:
                      valueBold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ],
      ),
    );
  }

  pw.Widget _totals() {
    // Row tidak bisa dipecah antar halaman -> blok total selalu utuh.
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.SizedBox(
        width: _px(300),
        child: pw.Column(children: [
          if (d.globalDiscount > 0)
            _totalLine('Diskon :', '- Rp ${rupiah(d.globalDiscount)}'),
          if (d.useTax)
            _totalLine('PPN ${angka(d.taxRate)}% :', 'Rp ${rupiah(d.taxAmount)}'),
          _totalLine('TOTAL :', 'Rp ${rupiah(d.totalAmount)}',
              bg: theme,
              labelColor: themeText,
              valueColor: themeText,
              valueBold: true),
          if (d.useDP)
            _totalLine('DP (${angka(d.dpPercent)}%) :', 'Rp ${rupiah(d.dpAmount)}'),
          if (d.usePelunasan)
            _totalLine('Pelunasan (${angka(d.pelunasanPercent)}%) :',
                'Rp ${rupiah(d.pelunasanAmount)}'),
          if (d.useDP && !d.usePelunasan)
            _totalLine('Sisa Pembayaran :', 'Rp ${rupiah(d.sisaBayar)}',
                bg: _sisaBg, valueColor: theme, valueBold: true),
          if (d.showGrandTotal)
            _totalLine('GRAND TOTAL :', 'Rp ${rupiah(d.totalAmount)}',
                bg: theme,
                labelColor: themeText,
                valueColor: themeText,
                valueBold: true,
                fontSize: _px(16),
                padV: _px(14)),
        ]),
        ),
      ],
    );
  }

  pw.Widget _terbilang() {
    pw.Widget row(pw.Widget child, {PdfColor? bg}) => pw.Container(
          width: double.infinity,
          color: bg,
          padding:
              pw.EdgeInsets.symmetric(horizontal: _px(12), vertical: _px(10)),
          alignment: pw.Alignment.center,
          child: child,
        );
    // Dibungkus Row agar tidak terpotong pergantian halaman.
    return pw.Row(children: [
      pw.Expanded(
        child: pw.Container(
          decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _border, width: 0.75)),
          child: pw.Column(children: [
            row(
              pw.Text('TERBILANG',
                  style: pw.TextStyle(
                      fontSize: _px(15),
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.black)),
              bg: _terbilangBg,
            ),
            pw.Container(height: 0.75, color: _border, width: double.infinity),
            row(
              pw.Text('"${terbilangRupiah(d.totalAmount)}"',
                  textAlign: pw.TextAlign.center,
                  style: base.copyWith(fontStyle: pw.FontStyle.italic)),
            ),
          ]),
        ),
      ),
    ]);
  }

  // ---------- terms & bank ----------

  pw.Widget _terms() {
    final terms = d.terms.where((e) => e.trim().isNotEmpty).toList();
    if (terms.isEmpty) return pw.SizedBox();
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: _px(10)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Padding(
            padding: pw.EdgeInsets.only(bottom: _px(6)),
            child: pw.Text('Terms of Requirements:', style: boldTheme),
          ),
          for (final t in terms)
            pw.Padding(
              padding: pw.EdgeInsets.only(left: _px(6), bottom: _px(2)),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('-  ', style: small),
                  pw.Expanded(
                      child: pw.Text(t.trim(),
                          style: small.copyWith(color: PdfColors.black))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  pw.Widget _bank() {
    if (!d.includeBank || c.bankName.trim().isEmpty) return pw.SizedBox();
    final boldSmall = pw.TextStyle(
        fontSize: _px(12), color: theme, fontWeight: pw.FontWeight.bold);
    pw.TextSpan bs(String s) => pw.TextSpan(text: s, style: boldSmall);
    // Dibungkus Row agar kotak bank tidak terbelah pergantian halaman.
    return pw.Row(children: [
      pw.Expanded(
        child: pw.Container(
          margin: pw.EdgeInsets.only(top: _px(20)),
          padding: pw.EdgeInsets.all(_px(12)),
          decoration: pw.BoxDecoration(
            color: _rowBg,
            borderRadius: pw.BorderRadius.circular(_px(5)),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Padding(
                padding: pw.EdgeInsets.only(bottom: _px(6)),
                child:
                    pw.Text('Pembayaran dapat ditransfer ke:', style: boldSmall),
              ),
              pw.RichText(
                text: pw.TextSpan(
                  style: small.copyWith(lineSpacing: 2.5),
                  children: [
                    const pw.TextSpan(text: 'Bank: '),
                    bs(c.bankName.trim()),
                    const pw.TextSpan(text: '\nA/N: '),
                    bs(c.bankAccountName.trim()),
                    const pw.TextSpan(text: '\nNo. Rek: '),
                    bs(c.bankAccountNumber.trim()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ]);
  }

  // ---------- tanda tangan & stempel ----------

  static bool _isIdentity(AssetTransform t) =>
      t.x == 0 && t.y == 0 && t.scale == 1 && t.rotation == 0 && t.opacity == 1;

  Matrix4 _matrix(AssetTransform t, {double extraDx = 0}) {
    final m = Matrix4.identity();
    m.translateByDouble(_px(t.x) + extraDx, -_px(t.y), 0, 1);
    m.scaleByDouble(t.scale, t.scale, t.scale, 1);
    m.rotateZ(-t.rotation * math.pi / 180);
    return m;
  }

  /// Area tanda tangan + stempel, meniru .stamp-area pada template.
  pw.Widget _stampArea() {
    const areaW = 187.5; // 250px
    const areaH = 66.0;
    final children = <pw.Widget>[];

    if (sig != null) {
      pw.Widget w = pw.SizedBox(
        width: _px(200),
        height: areaH,
        child: pw.Image(sig!, fit: pw.BoxFit.contain),
      );
      final t = d.sigTransform;
      if (!_isIdentity(t)) {
        w = pw.Transform(
            transform: _matrix(t), alignment: pw.Alignment.center, child: w);
        if (t.opacity < 1) w = pw.Opacity(opacity: t.opacity, child: w);
      }
      children.add(pw.Center(child: w));
    }

    if (stamp != null) {
      const stampW = 112.5; // 150px
      const stampH = 60.0; // 80px
      pw.Widget w = pw.SizedBox(
        width: stampW,
        height: stampH,
        child: pw.Image(stamp!, fit: pw.BoxFit.contain),
      );
      final t = d.stampTransform;
      var opacity = 0.85;
      if (!_isIdentity(t)) {
        // Saat digeser, transform CSS menggantikan translateX(-50%),
        // jadi titik acuannya bergeser setengah lebar stempel ke kanan.
        w = pw.Transform(
            transform: _matrix(t, extraDx: stampW / 2),
            alignment: pw.Alignment.center,
            child: w);
        opacity = 0.85 * t.opacity;
      }
      children.add(pw.Positioned(
        left: (areaW - stampW) / 2,
        bottom: -_px(10),
        child: pw.Opacity(opacity: opacity, child: w),
      ));
    }

    return pw.Container(
      width: areaW,
      height: areaH,
      margin: pw.EdgeInsets.symmetric(vertical: _px(10)),
      child: pw.Stack(
        overflow: pw.Overflow.visible,
        alignment: pw.Alignment.center,
        children: children,
      ),
    );
  }

  pw.Widget _signBlock({
    required String heading,
    required pw.Widget area,
    required pw.Widget name,
    pw.Widget? position,
  }) {
    return pw.SizedBox(
      width: 187.5,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(heading, textAlign: pw.TextAlign.center),
          area,
          pw.Container(
            padding: pw.EdgeInsets.only(top: _px(5)),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                  top: pw.BorderSide(color: _lineDark, width: 0.75)),
            ),
            child: pw.Column(children: [
              name,
              if (position != null) position,
            ]),
          ),
        ],
      ),
    );
  }

  String get _signerName =>
      c.signerName.trim().isEmpty ? '(..............)' : c.signerName.trim();

  pw.Widget _footerSingle() {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        _signBlock(
        heading: 'Hormat Kami,',
        area: _stampArea(),
        name: pw.Text(_signerName,
            textAlign: pw.TextAlign.center, style: boldTheme),
        position: c.signerPosition.trim().isEmpty
            ? null
            : pw.Text(c.signerPosition.trim(),
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: _px(11), color: _gray666)),
        ),
      ],
    );
  }

  pw.Widget _footerDelivery() {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _signBlock(
          heading: 'Penerima,',
          area: pw.SizedBox(height: 66 + 2 * _px(10)),
          name: pw.Text('(..............)', textAlign: pw.TextAlign.center),
        ),
        _signBlock(
          heading: 'Pengirim,',
          area: _stampArea(),
          name: pw.Text(_signerName,
              textAlign: pw.TextAlign.center, style: boldTheme),
        ),
      ],
    );
  }
}
