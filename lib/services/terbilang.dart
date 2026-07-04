/// Konversi angka ke kata (Bahasa Indonesia). Contoh:
/// 2500000 -> "dua juta lima ratus ribu".

const List<String> _angka = [
  '',
  'satu',
  'dua',
  'tiga',
  'empat',
  'lima',
  'enam',
  'tujuh',
  'delapan',
  'sembilan',
  'sepuluh',
  'sebelas',
];

String _terbilang(int n) {
  if (n < 12) return _angka[n];
  if (n < 20) return '${_terbilang(n - 10)} belas';
  if (n < 100) return '${_terbilang(n ~/ 10)} puluh ${_terbilang(n % 10)}';
  if (n < 200) return 'seratus ${_terbilang(n - 100)}';
  if (n < 1000) return '${_terbilang(n ~/ 100)} ratus ${_terbilang(n % 100)}';
  if (n < 2000) return 'seribu ${_terbilang(n - 1000)}';
  if (n < 1000000) {
    return '${_terbilang(n ~/ 1000)} ribu ${_terbilang(n % 1000)}';
  }
  if (n < 1000000000) {
    return '${_terbilang(n ~/ 1000000)} juta ${_terbilang(n % 1000000)}';
  }
  if (n < 1000000000000) {
    return '${_terbilang(n ~/ 1000000000)} miliar '
        '${_terbilang(n % 1000000000)}';
  }
  return '${_terbilang(n ~/ 1000000000000)} triliun '
      '${_terbilang(n % 1000000000000)}';
}

String _clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

/// "nol" untuk 0. Selalu lowercase, spasi rapi.
String terbilang(num number) {
  final n = number.round().abs();
  if (n == 0) return 'nol';
  return _clean(_terbilang(n));
}

String _titleCase(String s) => s
    .split(' ')
    .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');

/// "Dua Juta Lima Ratus Ribu Rupiah"
String terbilangRupiah(num number) => '${_titleCase(terbilang(number))} Rupiah';
