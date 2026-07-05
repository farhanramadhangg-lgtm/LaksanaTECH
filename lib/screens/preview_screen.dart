import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../models/company_profile.dart';
import '../models/document.dart';
import '../services/template_service.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';
import 'pdf_view_screen.dart';

class PreviewScreen extends StatefulWidget {
  final CompanyProfile profile;
  final DocumentData document;

  const PreviewScreen({
    super.key,
    required this.profile,
    required this.document,
  });

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  final _templates = TemplateService();
  final _pdf = PdfService();
  WebViewController? _controller;

  bool _loading = true;
  bool _exporting = false;
  String? _selected; // 'sig' | 'stamp'

  DocumentData get d => widget.document;

  bool get _hasSig => d.includeSignature && widget.profile.signatureDataUri != null;
  bool get _hasStamp => d.includeStamp && widget.profile.stampDataUri != null;
  // Pengaturan posisi tanda tangan/stempel hanya tersedia di aplikasi
  // (WebView) — di web kita tampilkan preview PDF native.
  bool get _hasAdjustable => !kIsWeb && (_hasSig || _hasStamp);

  AssetTransform get _current =>
      _selected == 'stamp' ? d.stampTransform : d.sigTransform;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _loading = false;
      return;
    }
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel('FlutterBridge', onMessageReceived: _onBridge)
      ..setNavigationDelegate(
        NavigationDelegate(onPageFinished: (_) {
          if (mounted) setState(() => _loading = false);
        }),
      );
    _reload();
  }

  Future<void> _reload() async {
    final c = _controller;
    if (c == null) return;
    final html = await _templates.render(widget.profile, d, editMode: true);
    await c.loadHtmlString(html);
  }

  void _onBridge(JavaScriptMessage message) {
    try {
      final data = jsonDecode(message.message) as Map<String, dynamic>;
      final action = data['action'];
      final target = data['target'] as String?;
      if (action == 'select') {
        setState(() => _selected = target);
      } else if (action == 'updatePos') {
        final t = target == 'stamp' ? d.stampTransform : d.sigTransform;
        t.x = (data['x'] ?? t.x).toDouble();
        t.y = (data['y'] ?? t.y).toDouble();
        setState(() => _selected = target);
      }
    } catch (_) {}
  }

  void _apply(String param, double value) {
    if (_selected == null) return;
    final t = _current;
    switch (param) {
      case 'scale':
        t.scale = value;
        break;
      case 'rotation':
        t.rotation = value;
        break;
      case 'opacity':
        t.opacity = value;
        break;
    }
    _controller?.runJavaScript("updateVisual('$_selected','$param',$value)");
    setState(() {});
  }

  Future<void> _resetPosition() async {
    d.sigTransform = AssetTransform();
    d.stampTransform = AssetTransform();
    setState(() => _selected = null);
    await _reload();
  }

  String _fileName() {
    final base = '${d.docType.label}_${d.docNumber.isEmpty ? 'dokumen' : d.docNumber}';
    return '${base.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}.pdf';
  }

  Future<void> _export({required bool share}) async {
    setState(() => _exporting = true);
    try {
      final bytes = await _pdf.buildPdf(widget.profile, d);
      if (!mounted) return;
      if (share) {
        await _pdf.sharePdf(bytes, _fileName());
      } else {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PdfViewScreen(
              bytes: bytes,
              fileName: _fileName(),
              title: 'PDF ${d.docType.label}',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Preview ${d.docType.label}'),
        actions: [
          if (_hasAdjustable)
            IconButton(
              tooltip: 'Reset posisi',
              onPressed: _resetPosition,
              icon: const Icon(Icons.restart_alt),
            ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: Container(
                  color: const Color(0xFFE8ECE8),
                  child: kIsWeb ? _webPreview() : _mobilePreview(),
                ),
              ),
              if (_hasAdjustable) _adjustPanel(),
              _exportBar(),
            ],
          ),
          if (_loading || _exporting)
            Container(
              color: Colors.black26,
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 12),
                        Text(_exporting ? 'Membuat PDF...' : 'Memuat preview...'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _mobilePreview() {
    final c = _controller;
    if (c == null) return const SizedBox();
    return WebViewWidget(controller: c);
  }

  /// Di web: preview PDF native langsung (WebView tidak tersedia di browser).
  Widget _webPreview() {
    return PdfPreview(
      build: (_) => _pdf.buildPdf(widget.profile, d),
      canChangePageFormat: false,
      canChangeOrientation: false,
      canDebug: false,
      allowPrinting: true,
      allowSharing: true,
      pdfFileName: _fileName(),
      previewPageMargin: const EdgeInsets.all(12),
      scrollViewDecoration: const BoxDecoration(color: Color(0xFFE8ECE8)),
      loadingWidget: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _adjustPanel() {
    final selectedLabel = _selected == 'stamp'
        ? 'Stempel'
        : _selected == 'sig'
            ? 'Tanda Tangan'
            : null;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.open_with, size: 18, color: AppColors.brand),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  selectedLabel == null
                      ? 'Ketuk tanda tangan / stempel untuk mengatur, geser untuk memindah.'
                      : 'Mengatur: $selectedLabel',
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                ),
              ),
            ],
          ),
          if (_selected != null) ...[
            _slider('Ukuran', Icons.zoom_out_map, _current.scale, 0.3, 3.0,
                (v) => _apply('scale', v)),
            _slider('Putar', Icons.rotate_right, _current.rotation, -180, 180,
                (v) => _apply('rotation', v)),
            _slider('Transparansi', Icons.opacity, _current.opacity, 0.1, 1.0,
                (v) => _apply('opacity', v)),
          ],
        ],
      ),
    );
  }

  Widget _slider(String label, IconData icon, double value, double min,
      double max, ValueChanged<double> onChanged) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        SizedBox(
            width: 84,
            child: Text('  $label',
                style: const TextStyle(fontSize: 12))),
        Expanded(
          child: Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            activeColor: AppColors.brand,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _exportBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(18)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, -3)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _exporting ? null : () => _export(share: true),
                icon: const Icon(Icons.share),
                label: const Text('Bagikan'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.brand,
                  side: const BorderSide(color: AppColors.brand, width: 1.4),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: _exporting ? null : () => _export(share: false),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Lihat & Cetak PDF'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
