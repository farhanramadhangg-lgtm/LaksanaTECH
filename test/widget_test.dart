import 'package:flutter_test/flutter_test.dart';

import 'package:laksana_teknik/models/company_profile.dart';
import 'package:laksana_teknik/models/document.dart';
import 'package:laksana_teknik/services/pdf_builder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  DocumentData sampleDoc(DocType type) => DocumentData(
        docType: type,
        docNumber: '${type.numberPrefix}/2026/001',
        clientCompany: 'PT Contoh Klien',
        clientName: 'Budi',
        clientAddress: 'Jl. Klien No. 2\nJakarta',
        projectName: 'Proyek Uji',
        items: [
          Item(name: 'Barang A', quantity: 2, unit: 'pcs', price: 150000),
          Item(
              name: 'Jasa B',
              description: 'Termasuk pemasangan',
              quantity: 1,
              unit: 'lot',
              price: 500000,
              discount: 10),
        ],
        useTax: true,
        useDP: true,
        terms: ['Harga sudah termasuk PPN.'],
      );

  for (final type in DocType.values) {
    test('PDF ${type.label} berhasil dibuat', () async {
      final profile = CompanyProfile(
        email: 'info@laksanateknik.co.id',
        phone: '0812345678',
        bankName: 'BCA',
        bankAccountName: 'PT Laksana Teknik',
        bankAccountNumber: '1234567890',
        signerName: 'Direktur Utama',
      );
      final bytes = await PdfBuilder().build(profile, sampleDoc(type));
      expect(bytes.length, greaterThan(1000));
      // Header PDF valid
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  }
}
