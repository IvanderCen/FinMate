import 'package:finmate/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatRupiah', () {
    test('nol', () => expect(formatRupiah(0), 'Rp 0'));
    test('ratusan tanpa pemisah', () => expect(formatRupiah(750), 'Rp 750'));
    test('ribuan', () => expect(formatRupiah(1500), 'Rp 1.500'));
    test('jutaan', () => expect(formatRupiah(1500000), 'Rp 1.500.000'));
    test('desimal dibulatkan ke bawah', () {
      expect(formatRupiah(12345.9), 'Rp 12.345');
    });
  });

  group('formatDateId', () {
    test('hari satu digit diberi nol di depan', () {
      expect(formatDateId(DateTime(2026, 1, 5)), '05 Januari 2026');
    });
    test('hari dua digit', () {
      expect(formatDateId(DateTime(2026, 12, 31)), '31 Desember 2026');
    });
    test('semua bulan punya nama', () {
      for (var m = 1; m <= 12; m++) {
        expect(formatDateId(DateTime(2026, m, 10)), isNot(contains('null')));
      }
    });
  });

  test('formatRupiah dengan decimals menambah ,00', () {
    expect(formatRupiah(1200000, decimals: true), 'Rp 1.200.000,00');
  });

  test('formatDateId tanpa padDay tidak memberi nol di depan', () {
    expect(formatDateId(DateTime(2026, 1, 5), padDay: false), '5 Januari 2026');
  });

  group('formatTransactionTime', () {
    final now = DateTime(2026, 12, 10, 12);

    test('hari ini', () {
      expect(
        formatTransactionTime(DateTime(2026, 12, 10, 9, 5), now: now),
        'Hari ini, 09.05',
      );
    });
    test('kemarin', () {
      expect(
        formatTransactionTime(DateTime(2026, 12, 9, 21, 30), now: now),
        'Kemarin, 21.30',
      );
    });
    test('lebih lama memakai tanggal', () {
      expect(
        formatTransactionTime(DateTime(2026, 1, 5, 8), now: now),
        '5 Januari 2026, 08.00',
      );
    });
  });

  group('terbilangRupiah', () {
    const kasus = {
      0: 'Nol rupiah',
      1: 'Satu rupiah',
      11: 'Sebelas rupiah',
      15: 'Lima belas rupiah',
      20: 'Dua puluh rupiah',
      21: 'Dua puluh satu rupiah',
      100: 'Seratus rupiah',
      101: 'Seratus satu rupiah',
      250: 'Dua ratus lima puluh rupiah',
      1000: 'Seribu rupiah',
      1500: 'Seribu lima ratus rupiah',
      2000: 'Dua ribu rupiah',
      11000: 'Sebelas ribu rupiah',
      25000: 'Dua puluh lima ribu rupiah',
      100000: 'Seratus ribu rupiah',
      101000: 'Seratus satu ribu rupiah',
      1500000: 'Satu juta lima ratus ribu rupiah',
      50000000: 'Lima puluh juta rupiah',
      1000000000: 'Satu miliar rupiah',
      2500000000: 'Dua miliar lima ratus juta rupiah',
      2000000000000: 'Dua triliun rupiah',
    };
    kasus.forEach((angka, teks) {
      test('$angka', () => expect(terbilangRupiah(angka), teks));
    });
    test('negatif dianggap nol', () {
      expect(terbilangRupiah(-5), 'Nol rupiah');
    });
  });
}
