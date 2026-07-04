import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:laksana_teknik/models/company_profile.dart';
import 'package:laksana_teknik/models/document.dart';
import 'package:laksana_teknik/services/pdf_builder.dart';

// Simpan contoh PDF ke folder yang diberikan lewat --dart-define=OUT_DIR=...
// untuk pemeriksaan visual manual. Dilewati bila OUT_DIR tidak diset.
void main() {
  const outDir = String.fromEnvironment('OUT_DIR');

  test('simpan contoh PDF', () async {
    if (outDir.isEmpty) return;
    TestWidgetsFlutterBinding.ensureInitialized();
    final profile = CompanyProfile(
      email: 'info@laksanateknik.co.id',
      phone: '0812-3456-7890',
      bankName: 'BCA',
      bankAccountName: 'PT Laksana Teknik',
      bankAccountNumber: '1234567890',
      signerName: 'Nama Direktur',
    );
    for (final type in DocType.values) {
      final d = DocumentData(
        docType: type,
        docNumber: '${type.numberPrefix}/2026/001',
        clientCompany: 'PT Contoh Klien',
        clientName: 'Budi',
        clientAddress: 'Jl. Klien No. 2\nJakarta Selatan',
        clientPhone: '021-555-1234',
        projectName: 'Pengadaan Panel Listrik',
        docSubtitle: type == DocType.quote ? 'Penawaran Harga Panel' : '',
        items: [
          Item(
              name: 'Panel LVMDP 400A',
              description: 'Termasuk komponen Schneider',
              quantity: 1,
              unit: 'unit',
              price: 85000000),
          Item(name: 'Kabel NYY 4x95mm', quantity: 50, unit: 'm', price: 450000),
          Item(
              name: 'Jasa instalasi',
              quantity: 1,
              unit: 'lot',
              price: 15000000,
              discount: 10),
        ],
        useTax: true,
        useDP: true,
        dpPercent: 50,
        showGrandTotal: type == DocType.invoice,
        terms: profile.defaultTerms,
      );
      final bytes = await PdfBuilder().build(profile, d);
      final f = File('$outDir/sample_${type.name}.pdf');
      await f.writeAsBytes(bytes);
    }
  });
}
