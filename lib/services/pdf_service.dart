import 'dart:typed_data';
import 'package:printing/printing.dart';

import '../models/company_profile.dart';
import '../models/document.dart';
import 'pdf_builder.dart';

/// Bangun PDF (native, tanpa WebView), lalu cetak / bagikan.
class PdfService {
  final _builder = PdfBuilder();

  Future<Uint8List> buildPdf(CompanyProfile profile, DocumentData doc) {
    return _builder.build(profile, doc);
  }

  Future<void> printPdf(Uint8List bytes, String name) {
    return Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: name,
    );
  }

  Future<void> sharePdf(Uint8List bytes, String filename) {
    return Printing.sharePdf(bytes: bytes, filename: filename);
  }
}
