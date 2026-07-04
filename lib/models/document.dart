import 'dart:convert';

/// Jenis dokumen yang bisa dibuat aplikasi.
enum DocType { invoice, quote, delivery }

extension DocTypeX on DocType {
  String get label => switch (this) {
        DocType.invoice => 'Invoice',
        DocType.quote => 'Penawaran',
        DocType.delivery => 'Surat Jalan',
      };

  String get title => switch (this) {
        DocType.invoice => 'INVOICE',
        DocType.quote => 'QUOTATION',
        DocType.delivery => 'SURAT JALAN',
      };

  String get templateAsset => switch (this) {
        DocType.invoice => 'assets/templates/invoice.html',
        DocType.quote => 'assets/templates/quote.html',
        DocType.delivery => 'assets/templates/delivery.html',
      };

  /// Awalan nomor dokumen default.
  String get numberPrefix => switch (this) {
        DocType.invoice => 'INV',
        DocType.quote => 'QT',
        DocType.delivery => 'SJ',
      };

  /// Apakah dokumen menampilkan harga (Surat Jalan tidak).
  bool get hasPricing => this != DocType.delivery;
}

/// Satu baris barang/jasa dalam dokumen.
class Item {
  String name;
  String description;
  double quantity;
  String unit;
  double price;
  double discount; // % diskon per baris

  Item({
    this.name = '',
    this.description = '',
    this.quantity = 1,
    this.unit = 'pcs',
    this.price = 0,
    this.discount = 0,
  });

  double get lineSubtotal => quantity * price;
  double get lineDiscountAmount => lineSubtotal * (discount / 100.0);
  double get lineTotal => lineSubtotal - lineDiscountAmount;

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'quantity': quantity,
        'unit': unit,
        'price': price,
        'discount': discount,
      };

  factory Item.fromJson(Map<String, dynamic> j) => Item(
        name: j['name'] ?? '',
        description: j['description'] ?? '',
        quantity: (j['quantity'] ?? 1).toDouble(),
        unit: j['unit'] ?? 'pcs',
        price: (j['price'] ?? 0).toDouble(),
        discount: (j['discount'] ?? 0).toDouble(),
      );
}

/// Posisi & tampilan tanda tangan / stempel (hasil drag di preview).
class AssetTransform {
  double x;
  double y;
  double scale;
  double rotation;
  double opacity;

  AssetTransform({
    this.x = 0,
    this.y = 0,
    this.scale = 1,
    this.rotation = 0,
    this.opacity = 1,
  });

  /// Style CSS inline yang di-bake ke template saat export PDF.
  String toCssStyle() =>
      'transform: translate(${x}px, ${y}px) scale($scale) rotate(${rotation}deg); '
      'opacity: $opacity;';

  Map<String, dynamic> toJson() => {
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
        'opacity': opacity,
      };

  String toCfgJson() => jsonEncode(toJson());

  factory AssetTransform.fromJson(Map<String, dynamic> j) => AssetTransform(
        x: (j['x'] ?? 0).toDouble(),
        y: (j['y'] ?? 0).toDouble(),
        scale: (j['scale'] ?? 1).toDouble(),
        rotation: (j['rotation'] ?? 0).toDouble(),
        opacity: (j['opacity'] ?? 1).toDouble(),
      );
}

/// Seluruh data satu dokumen yang bisa diedit pengguna.
class DocumentData {
  DocType docType;

  String docNumber;
  int dateMillis;
  String poRef;
  String docSubtitle;

  String clientCompany;
  String clientName;
  String clientAddress;
  String clientPhone;
  String projectName;

  bool titleInHeader; // true = judul di samping kop, false = di bawah kop
  double titleFontSize;
  int titleAlignIndex; // AlignOpt index

  List<Item> items;

  double globalDiscount; // nominal Rp
  bool useTax;
  double taxRate;
  bool useDP;
  double dpPercent;
  bool usePelunasan;
  double pelunasanPercent;
  bool showGrandTotal;

  List<String> terms;
  bool includeBank;

  bool includeSignature;
  bool includeStamp;
  AssetTransform sigTransform;
  AssetTransform stampTransform;

  DocumentData({
    required this.docType,
    this.docNumber = '',
    int? dateMillis,
    this.poRef = '',
    this.docSubtitle = '',
    this.clientCompany = '',
    this.clientName = '',
    this.clientAddress = '',
    this.clientPhone = '',
    this.projectName = '',
    this.titleInHeader = true,
    this.titleFontSize = 26,
    this.titleAlignIndex = 2, // kanan
    List<Item>? items,
    this.globalDiscount = 0,
    this.useTax = false,
    this.taxRate = 11,
    this.useDP = false,
    this.dpPercent = 50,
    this.usePelunasan = false,
    this.pelunasanPercent = 50,
    this.showGrandTotal = false,
    List<String>? terms,
    this.includeBank = true,
    this.includeSignature = true,
    this.includeStamp = true,
    AssetTransform? sigTransform,
    AssetTransform? stampTransform,
  })  : dateMillis = dateMillis ?? DateTime.now().millisecondsSinceEpoch,
        items = items ?? <Item>[],
        terms = terms ?? [],
        sigTransform = sigTransform ?? AssetTransform(),
        stampTransform = stampTransform ?? AssetTransform();

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(dateMillis);

  // ---- perhitungan total ----
  double get subtotal => items.fold(0.0, (s, it) => s + it.lineTotal);
  bool get hasAnyItemDiscount => items.any((it) => it.discount > 0);
  double get afterGlobalDiscount => subtotal - globalDiscount;
  double get taxAmount => useTax ? afterGlobalDiscount * (taxRate / 100.0) : 0;
  double get totalAmount => afterGlobalDiscount + taxAmount;
  double get dpAmount => useDP ? totalAmount * (dpPercent / 100.0) : 0;
  double get pelunasanAmount =>
      usePelunasan ? totalAmount * (pelunasanPercent / 100.0) : 0;
  double get sisaBayar => totalAmount - dpAmount;

  Map<String, dynamic> toJson() => {
        'docType': docType.index,
        'docNumber': docNumber,
        'dateMillis': dateMillis,
        'poRef': poRef,
        'docSubtitle': docSubtitle,
        'clientCompany': clientCompany,
        'clientName': clientName,
        'clientAddress': clientAddress,
        'clientPhone': clientPhone,
        'projectName': projectName,
        'titleInHeader': titleInHeader,
        'titleFontSize': titleFontSize,
        'titleAlignIndex': titleAlignIndex,
        'items': items.map((e) => e.toJson()).toList(),
        'globalDiscount': globalDiscount,
        'useTax': useTax,
        'taxRate': taxRate,
        'useDP': useDP,
        'dpPercent': dpPercent,
        'usePelunasan': usePelunasan,
        'pelunasanPercent': pelunasanPercent,
        'showGrandTotal': showGrandTotal,
        'terms': terms,
        'includeBank': includeBank,
        'includeSignature': includeSignature,
        'includeStamp': includeStamp,
        'sigTransform': sigTransform.toJson(),
        'stampTransform': stampTransform.toJson(),
      };

  factory DocumentData.fromJson(Map<String, dynamic> j) => DocumentData(
        docType: DocType.values[(j['docType'] ?? 0) as int],
        docNumber: j['docNumber'] ?? '',
        dateMillis: j['dateMillis'],
        poRef: j['poRef'] ?? '',
        docSubtitle: j['docSubtitle'] ?? '',
        clientCompany: j['clientCompany'] ?? '',
        clientName: j['clientName'] ?? '',
        clientAddress: j['clientAddress'] ?? '',
        clientPhone: j['clientPhone'] ?? '',
        projectName: j['projectName'] ?? '',
        titleInHeader: j['titleInHeader'] ?? true,
        titleFontSize: (j['titleFontSize'] ?? 26).toDouble(),
        titleAlignIndex: j['titleAlignIndex'] ?? 2,
        items: (j['items'] as List?)
            ?.map((e) => Item.fromJson(e as Map<String, dynamic>))
            .toList(),
        globalDiscount: (j['globalDiscount'] ?? 0).toDouble(),
        useTax: j['useTax'] ?? false,
        taxRate: (j['taxRate'] ?? 11).toDouble(),
        useDP: j['useDP'] ?? false,
        dpPercent: (j['dpPercent'] ?? 50).toDouble(),
        usePelunasan: j['usePelunasan'] ?? false,
        pelunasanPercent: (j['pelunasanPercent'] ?? 50).toDouble(),
        showGrandTotal: j['showGrandTotal'] ?? false,
        terms: (j['terms'] as List?)?.cast<String>(),
        includeBank: j['includeBank'] ?? true,
        includeSignature: j['includeSignature'] ?? true,
        includeStamp: j['includeStamp'] ?? true,
        sigTransform: j['sigTransform'] != null
            ? AssetTransform.fromJson(j['sigTransform'] as Map<String, dynamic>)
            : null,
        stampTransform: j['stampTransform'] != null
            ? AssetTransform.fromJson(
                j['stampTransform'] as Map<String, dynamic>)
            : null,
      );

  String encode() => jsonEncode(toJson());
  factory DocumentData.decode(String s) =>
      DocumentData.fromJson(jsonDecode(s) as Map<String, dynamic>);
}

/// Ringkasan dokumen tersimpan (untuk daftar riwayat).
class SavedDocument {
  final String id;
  final DocumentData data;
  final int savedAtMillis;

  SavedDocument({required this.id, required this.data, required this.savedAtMillis});

  Map<String, dynamic> toJson() => {
        'id': id,
        'savedAtMillis': savedAtMillis,
        'data': data.toJson(),
      };

  factory SavedDocument.fromJson(Map<String, dynamic> j) => SavedDocument(
        id: j['id'],
        savedAtMillis: j['savedAtMillis'] ?? 0,
        data: DocumentData.fromJson(j['data'] as Map<String, dynamic>),
      );
}
