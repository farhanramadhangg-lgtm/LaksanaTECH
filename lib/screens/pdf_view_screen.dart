import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../theme/app_theme.dart';

/// Menampilkan hasil PDF langsung di dalam aplikasi,
/// lengkap dengan tombol cetak dan bagikan.
class PdfViewScreen extends StatelessWidget {
  final Uint8List bytes;
  final String fileName;
  final String title;

  const PdfViewScreen({
    super.key,
    required this.bytes,
    required this.fileName,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Bagikan PDF',
            icon: const Icon(Icons.share),
            onPressed: () =>
                Printing.sharePdf(bytes: bytes, filename: fileName),
          ),
        ],
      ),
      body: PdfPreview(
        build: (_) async => bytes,
        pdfFileName: fileName,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        allowPrinting: true,
        allowSharing: true,
        dynamicLayout: false,
        previewPageMargin:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        scrollViewDecoration: const BoxDecoration(color: Color(0xFFDFE7DF)),
        pdfPreviewPageDecoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        actionBarTheme: const PdfActionBarTheme(
          backgroundColor: AppColors.brandDark,
          iconColor: Colors.white,
        ),
        loadingWidget: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.brand),
              SizedBox(height: 12),
              Text('Menyiapkan PDF...'),
            ],
          ),
        ),
        onPrinted: (context) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Dokumen dikirim ke printer')),
          );
        },
        onShared: (context) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PDF berhasil dibagikan')),
          );
        },
      ),
    );
  }
}
