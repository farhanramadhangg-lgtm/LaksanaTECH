import 'dart:convert';

/// Perataan teks (kiri / tengah / kanan) untuk kop surat & logo.
enum AlignOpt { left, center, right }

extension AlignOptX on AlignOpt {
  String get css => switch (this) {
        AlignOpt.left => 'left',
        AlignOpt.center => 'center',
        AlignOpt.right => 'right',
      };
  String get label => switch (this) {
        AlignOpt.left => 'Kiri',
        AlignOpt.center => 'Tengah',
        AlignOpt.right => 'Kanan',
      };
}

/// Profil perusahaan — disimpan sekali, dipakai di semua dokumen (kop surat,
/// info bank, tanda tangan, stempel, tema warna).
class CompanyProfile {
  String companyName;
  String address;
  String email;
  String phone;

  String bankName;
  String bankAccountName;
  String bankAccountNumber;

  String signerName;
  String signerPosition;
  String upPrefix;

  /// Warna tema dokumen (nilai ARGB int).
  int themeColor;

  bool useKop;
  bool useLogo;
  AlignOpt logoAlign;
  AlignOpt nameAlign;
  AlignOpt infoAlign;

  double taxRate; // % PPN default

  List<String> defaultTerms;

  /// Data URI gambar (data:image/png;base64,....). Null jika belum diatur.
  String? signatureDataUri;
  String? stampDataUri;

  /// Logo kustom pilihan pengguna. Null = pakai logo bawaan (assets).
  String? logoDataUri;

  CompanyProfile({
    this.companyName = 'PT LAKSANA TEKNIK',
    this.address = 'Jl. Contoh Alamat No. 1, Indonesia',
    this.email = '',
    this.phone = '',
    this.bankName = '',
    this.bankAccountName = '',
    this.bankAccountNumber = '',
    this.signerName = '',
    this.signerPosition = 'Direktur',
    this.upPrefix = 'Bpk/Ibu',
    this.themeColor = 0xFF27793D, // hijau Laksana Teknik
    this.useKop = true,
    this.useLogo = true,
    this.logoAlign = AlignOpt.left,
    this.nameAlign = AlignOpt.left,
    this.infoAlign = AlignOpt.left,
    this.taxRate = 11.0,
    List<String>? defaultTerms,
    this.signatureDataUri,
    this.stampDataUri,
    this.logoDataUri,
  }) : defaultTerms = defaultTerms ??
            [
              'Harga sudah termasuk PPN.',
              'Pembayaran dilakukan setelah barang/jasa diterima.',
              'Penawaran berlaku 14 hari sejak tanggal diterbitkan.',
            ];

  Map<String, dynamic> toJson() => {
        'companyName': companyName,
        'address': address,
        'email': email,
        'phone': phone,
        'bankName': bankName,
        'bankAccountName': bankAccountName,
        'bankAccountNumber': bankAccountNumber,
        'signerName': signerName,
        'signerPosition': signerPosition,
        'upPrefix': upPrefix,
        'themeColor': themeColor,
        'useKop': useKop,
        'useLogo': useLogo,
        'logoAlign': logoAlign.index,
        'nameAlign': nameAlign.index,
        'infoAlign': infoAlign.index,
        'taxRate': taxRate,
        'defaultTerms': defaultTerms,
        'signatureDataUri': signatureDataUri,
        'stampDataUri': stampDataUri,
        'logoDataUri': logoDataUri,
      };

  factory CompanyProfile.fromJson(Map<String, dynamic> j) => CompanyProfile(
        companyName: j['companyName'] ?? 'PT LAKSANA TEKNIK',
        address: j['address'] ?? '',
        email: j['email'] ?? '',
        phone: j['phone'] ?? '',
        bankName: j['bankName'] ?? '',
        bankAccountName: j['bankAccountName'] ?? '',
        bankAccountNumber: j['bankAccountNumber'] ?? '',
        signerName: j['signerName'] ?? '',
        signerPosition: j['signerPosition'] ?? 'Direktur',
        upPrefix: j['upPrefix'] ?? 'Bpk/Ibu',
        themeColor: j['themeColor'] ?? 0xFF27793D,
        useKop: j['useKop'] ?? true,
        useLogo: j['useLogo'] ?? true,
        logoAlign: AlignOpt.values[(j['logoAlign'] ?? 0) as int],
        nameAlign: AlignOpt.values[(j['nameAlign'] ?? 0) as int],
        infoAlign: AlignOpt.values[(j['infoAlign'] ?? 0) as int],
        taxRate: (j['taxRate'] ?? 11.0).toDouble(),
        defaultTerms: (j['defaultTerms'] as List?)?.cast<String>(),
        signatureDataUri: j['signatureDataUri'],
        stampDataUri: j['stampDataUri'],
        logoDataUri: j['logoDataUri'],
      );

  String encode() => jsonEncode(toJson());
  factory CompanyProfile.decode(String s) =>
      CompanyProfile.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
