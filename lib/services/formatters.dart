/// Format angka & tanggal gaya Indonesia tanpa perlu data locale eksternal.

const List<String> _bulan = [
  '',
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// 1500000 -> "1.500.000"
String rupiah(num value) {
  final n = value.round();
  final neg = n < 0;
  final s = n.abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${neg ? '-' : ''}$buf';
}

/// Buang nol di belakang koma: 2.0 -> "2", 2.5 -> "2,5"
String angka(num value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toString().replaceAll('.', ',');
}

/// DateTime -> "4 Juli 2026"
String tanggalIndo(DateTime d) => '${d.day} ${_bulan[d.month]} ${d.year}';

/// 1..12 -> "Januari".."Desember"
String namaBulan(int m) => _bulan[m];
