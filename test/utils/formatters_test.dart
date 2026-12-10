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
}
