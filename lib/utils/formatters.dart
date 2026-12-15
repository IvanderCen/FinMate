/// Format tampilan yang dipakai bersama oleh beberapa halaman.
library;

const List<String> _namaBulan = [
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

/// 1500000 -> "Rp 1.500.000". Dengan [decimals]: "Rp 1.500.000,00".
String formatRupiah(num value, {bool decimals = false}) {
  final digits = value.toInt().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => '.',
  );
  return decimals ? 'Rp $digits,00' : 'Rp $digits';
}

/// DateTime(2026, 1, 5) -> "05 Januari 2026". Dengan padDay false: "5 Januari 2026".
String formatDateId(DateTime date, {bool padDay = true}) {
  final day = padDay ? date.day.toString().padLeft(2, '0') : '${date.day}';
  return '$day ${_namaBulan[date.month - 1]} ${date.year}';
}

/// Waktu transaksi: "Hari ini, 09.05", "Kemarin, 21.30", atau "5 Januari 2026, 08.00".
/// [now] hanya untuk pengujian.
String formatTransactionTime(DateTime d, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  final time =
      '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
  if (diff == 0) return 'Hari ini, $time';
  if (diff == 1) return 'Kemarin, $time';
  return '${formatDateId(d, padDay: false)}, $time';
}

const List<String> _satuan = [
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

String _sisa(int sisa) => sisa == 0 ? '' : ' ${_terbilang(sisa)}';

String _terbilang(int n) {
  if (n < 12) return _satuan[n];
  if (n < 20) return '${_satuan[n - 10]} belas';
  if (n < 100) return '${_satuan[n ~/ 10]} puluh${_sisa(n % 10)}';
  if (n < 200) return 'seratus${_sisa(n - 100)}';
  if (n < 1000) return '${_satuan[n ~/ 100]} ratus${_sisa(n % 100)}';
  if (n < 2000) return 'seribu${_sisa(n - 1000)}';
  if (n < 1000000) return '${_terbilang(n ~/ 1000)} ribu${_sisa(n % 1000)}';
  if (n < 1000000000) {
    return '${_terbilang(n ~/ 1000000)} juta${_sisa(n % 1000000)}';
  }
  if (n < 1000000000000) {
    return '${_terbilang(n ~/ 1000000000)} miliar${_sisa(n % 1000000000)}';
  }
  return '${_terbilang(n ~/ 1000000000000)} triliun'
      '${_sisa(n % 1000000000000)}';
}

/// 1500000 -> "Satu juta lima ratus ribu rupiah". Nilai negatif dianggap nol.
String terbilangRupiah(int value) {
  final teks = value <= 0 ? 'nol' : _terbilang(value);
  return '${teks[0].toUpperCase()}${teks.substring(1)} rupiah';
}
