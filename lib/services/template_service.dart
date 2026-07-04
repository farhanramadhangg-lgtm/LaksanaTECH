import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:mustache_template/mustache_template.dart';

import '../models/company_profile.dart';
import '../models/document.dart';
import 'formatters.dart';
import 'terbilang.dart';

/// Merender template HTML dokumen (Mustache) menjadi HTML final,
/// baik untuk preview interaktif (editMode) maupun untuk export PDF.
class TemplateService {
  static const _cdnScript =
      '<script src="https://cdn.jsdelivr.net/npm/interactjs/dist/interact.min.js"></script>';

  String? _logoDataUri;
  String? _interactJs;
  final Map<DocType, String> _templateCache = {};

  Future<String> _logo() async {
    if (_logoDataUri != null) return _logoDataUri!;
    final bytes = await rootBundle.load('assets/images/logo.png');
    _logoDataUri =
        'data:image/png;base64,${base64Encode(bytes.buffer.asUint8List())}';
    return _logoDataUri!;
  }

  Future<String> _interact() async {
    _interactJs ??= await rootBundle.loadString('assets/js/interact.min.js');
    return _interactJs!;
  }

  Future<String> _template(DocType t) async {
    return _templateCache[t] ??= await rootBundle.loadString(t.templateAsset);
  }

  // ---------- util warna ----------
  static String hexColor(int argb) =>
      '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  static String textColorFor(int argb) {
    final r = (argb >> 16) & 0xFF;
    final g = (argb >> 8) & 0xFF;
    final b = argb & 0xFF;
    final lum = 0.299 * r + 0.587 * g + 0.114 * b;
    return lum > 150 ? '#000000' : '#FFFFFF';
  }

  static String? _nz(String s) => s.trim().isEmpty ? null : s.trim();
  static String _brs(String s) =>
      const LineSplitter().convert(s).join('<br>');

  static bool _isIdentity(AssetTransform t) =>
      t.x == 0 && t.y == 0 && t.scale == 1 && t.rotation == 0 && t.opacity == 1;

  /// Bangun context Mustache dari profil + dokumen.
  Map<String, dynamic> buildContext(
    CompanyProfile c,
    DocumentData d, {
    required bool editMode,
  }) {
    final theme = hexColor(c.themeColor);
    final themeText = textColorFor(c.themeColor);

    final visibleItems =
        d.items.where((it) => it.name.trim().isNotEmpty).toList();
    final items = <Map<String, dynamic>>[];
    for (var i = 0; i < visibleItems.length; i++) {
      final it = visibleItems[i];
      items.add({
        'rowNumber': i + 1,
        'name': it.name,
        'hasDescription': _nz(it.description) == null ? null : true,
        'description': _nz(it.description) == null ? null : _brs(it.description),
        'quantity': angka(it.quantity),
        'unit': it.unit,
        'priceBeforeDiscount': rupiah(it.price),
        'showDiscountColumn': d.hasAnyItemDiscount ? true : null,
        'discount': angka(it.discount),
        'total': rupiah(it.lineTotal),
      });
    }

    final hasSignature = d.includeSignature && c.signatureDataUri != null;
    final hasStamp = d.includeStamp && c.stampDataUri != null;
    final sigStyle =
        (!editMode && !_isIdentity(d.sigTransform)) ? d.sigTransform.toCssStyle() : '';
    final stampStyle = (!editMode && !_isIdentity(d.stampTransform))
        ? d.stampTransform.toCssStyle()
        : '';

    final bankName =
        (d.includeBank && _nz(c.bankName) != null) ? c.bankName.trim() : null;

    return {
      // margin (pakai padding .page saja)
      'marginTop': '0', 'marginRight': '0', 'marginBottom': '0', 'marginLeft': '0',

      // tema
      'themeColor': theme,
      'themeTextColor': themeText,

      // kop surat
      'useKop': c.useKop ? true : null,
      'useLogo': (c.useKop && c.useLogo) ? true : null,
      'logoBase64': (c.useKop && c.useLogo) ? '__LOGO__' : null,
      'logoCenter': c.logoAlign == AlignOpt.center ? true : null,
      'logoRight': c.logoAlign == AlignOpt.right ? true : null,
      'companyName': c.companyName,
      'companyAddress': c.address.replaceAll('\n', ' '),
      'companyEmail': _nz(c.email),
      'companyPhone': _nz(c.phone),
      'companyNameAlign': c.nameAlign.css,
      'companyInfoAlign': c.infoAlign.css,

      // judul dokumen
      'titleInHeader': d.titleInHeader ? true : null,
      'titleBelowHeader': d.titleInHeader ? null : true,
      'titleAlign': AlignOpt.values[d.titleAlignIndex].css,
      'titleFontSize': angka(d.titleFontSize),
      'hasDocSubtitle': _nz(d.docSubtitle) == null ? null : true,
      'docSubtitle': _nz(d.docSubtitle),

      // klien
      'hasClientCompany': _nz(d.clientCompany) == null ? null : true,
      'clientCompany': d.clientCompany,
      'clientAddress':
          _nz(d.clientAddress) == null ? null : _brs(d.clientAddress),
      'clientPhone': _nz(d.clientPhone),
      'upPrefix': c.upPrefix,
      'clientName': _nz(d.clientName) ?? '-',
      'hasProjectName': _nz(d.projectName) == null ? null : true,
      'projectName': d.projectName,

      // meta
      'docNumber': _nz(d.docNumber) ?? '-',
      'date': tanggalIndo(d.date),
      'hasPoRef': _nz(d.poRef) == null ? null : true,
      'poRef': d.poRef,

      // items
      'items': items,
      'hasAnyDiscount': d.hasAnyItemDiscount ? true : null,

      // totals
      'subtotal': rupiah(d.subtotal),
      'hasGlobalDiscount': d.globalDiscount > 0 ? true : null,
      'globalDiscountAmount': rupiah(d.globalDiscount),
      'useTax': d.useTax ? true : null,
      'taxRate': angka(d.taxRate),
      'taxAmount': rupiah(d.taxAmount),
      'totalAmount': rupiah(d.totalAmount),
      'useDP': d.useDP ? true : null,
      'dpPercent': angka(d.dpPercent),
      'dpAmount': rupiah(d.dpAmount),
      'usePelunasan': d.usePelunasan ? true : null,
      'pelunasanPercent': angka(d.pelunasanPercent),
      'pelunasanAmount': rupiah(d.pelunasanAmount),
      'sisaBayar': rupiah(d.sisaBayar),
      'showGrandTotal': d.showGrandTotal ? true : null,
      'grandTotalAmount': rupiah(d.totalAmount),
      'totalAmountWords': terbilangRupiah(d.totalAmount),

      // terms
      'hasTerms': d.terms.where((e) => e.trim().isNotEmpty).isEmpty ? null : true,
      'terms': d.terms.where((e) => e.trim().isNotEmpty).toList(),

      // bank
      'bankName': bankName,
      'bankAccountName': c.bankAccountName,
      'bankAccountNumber': c.bankAccountNumber,

      // tanda tangan & stempel
      'hasSignature': hasSignature ? true : null,
      'signatureBase64': hasSignature ? c.signatureDataUri : null,
      'sigStyle': sigStyle,
      'hasStamp': hasStamp ? true : null,
      'stampBase64': hasStamp ? c.stampDataUri : null,
      'stampStyle': stampStyle,
      'signerName': _nz(c.signerName) ?? '(..............)',
      'signerPosition': _nz(c.signerPosition),

      // edit mode
      'editMode': editMode ? true : null,
      'stampCfgJson': d.stampTransform.toCfgJson(),
      'sigCfgJson': d.sigTransform.toCfgJson(),
    };
  }

  /// Render HTML final.
  Future<String> render(
    CompanyProfile c,
    DocumentData d, {
    required bool editMode,
  }) async {
    final src = await _template(d.docType);
    final ctx = buildContext(c, d, editMode: editMode);

    final tpl = Template(src, htmlEscapeValues: true, lenient: true);
    var html = tpl.renderString(ctx);

    // sisipkan logo: pakai logo kustom pengguna bila ada, jika tidak logo bawaan
    if (html.contains('__LOGO__')) {
      final logo = c.logoDataUri ?? await _logo();
      html = html.replaceAll('__LOGO__', logo);
    }

    // inline interact.js agar tidak butuh koneksi internet saat edit
    if (editMode && html.contains(_cdnScript)) {
      html = html.replaceFirst(
          _cdnScript, '<script>${await _interact()}</script>');
    }
    return html;
  }
}
