import 'package:finmate/models/transaction_model.dart';
import 'package:finmate/services/analysis_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';

void main() {
  // Oktober 2026: 31 hari, tanggal 1 = Kamis.
  final oct = DateTime(2026, 10, 1);

  group('MonthAnalysis.from', () {
    test('bulan tanpa data', () {
      final a = MonthAnalysis.from(const [], oct);
      expect(a.daysInMonth, 31);
      expect(a.dailyTotals, everyElement(0));
      expect(a.totalExpense, 0);
      expect(a.peakDay, isNull);
      expect(a.topCategory, isNull);
      expect(a.changePercent, isNull);
      expect(a.needPercent, 0);
    });

    test('jumlah hari mengikuti bulan (Februari kabisat)', () {
      expect(MonthAnalysis.from(const [], DateTime(2028, 2)).daysInMonth, 29);
      expect(MonthAnalysis.from(const [], DateTime(2027, 2)).daysInMonth, 28);
    });

    test('penanda akhir pekan: 3 & 4 Oktober 2026 adalah Sabtu & Minggu', () {
      final a = MonthAnalysis.from(const [], oct);
      expect(a.isWeekend[2], isTrue); // 3 Okt
      expect(a.isWeekend[3], isTrue); // 4 Okt
      expect(a.isWeekend[0], isFalse); // 1 Okt (Kamis)
    });

    test('pemasukan diabaikan', () {
      final a = MonthAnalysis.from([
        tx(
          type: TransactionType.income,
          amount: 999999,
          at: DateTime(2026, 10, 5),
        ),
      ], oct);
      expect(a.totalExpense, 0);
    });

    test('menjumlahkan per hari dan per kategori', () {
      final a = MonthAnalysis.from([
        tx(id: '1', amount: 10000, categoryId: 'a', at: DateTime(2026, 10, 2)),
        tx(id: '2', amount: 5000, categoryId: 'a', at: DateTime(2026, 10, 2)),
        tx(id: '3', amount: 20000, categoryId: 'b', at: DateTime(2026, 10, 9)),
      ], oct);

      expect(a.totalExpense, 35000);
      expect(a.dailyTotals[1], 15000);
      expect(a.dailyTotals[8], 20000);
      expect(a.categoryTotals, {'a': 15000, 'b': 20000});
      expect(a.peakDay, 9);
      expect(a.topCategory!.key, 'b');
      expect(a.topCategory!.value, 20000);
    });

    test('transaksi bulan lain tidak masuk total bulan ini', () {
      final a = MonthAnalysis.from([
        tx(id: '1', amount: 1000, at: DateTime(2026, 10, 2)),
        tx(id: '2', amount: 9999, at: DateTime(2026, 8, 2)),
      ], oct);
      expect(a.totalExpense, 1000);
      expect(a.previousTotal, 0);
    });

    test('bulan sebelumnya dihitung, termasuk lintas tahun', () {
      final jan = DateTime(2027, 1, 1);
      final a = MonthAnalysis.from([
        tx(id: '1', amount: 40000, at: DateTime(2026, 12, 20)),
        tx(id: '2', amount: 60000, at: DateTime(2027, 1, 10)),
      ], jan);
      expect(a.previousTotal, 40000);
      expect(a.totalExpense, 60000);
      expect(a.changePercent, 50); // (60-40)/40
    });

    test('changePercent bisa negatif', () {
      final a = MonthAnalysis.from([
        tx(id: '1', amount: 100000, at: DateTime(2026, 9, 10)),
        tx(id: '2', amount: 75000, at: DateTime(2026, 10, 10)),
      ], oct);
      expect(a.changePercent, -25);
    });

    test('kebutuhan vs keinginan', () {
      final a = MonthAnalysis.from([
        tx(
          id: '1',
          amount: 30000,
          categoryId: 'm',
          nature: TransactionNature.need,
          at: DateTime(2026, 10, 3),
        ),
        tx(
          id: '2',
          amount: 10000,
          categoryId: 'b',
          nature: TransactionNature.want,
          at: DateTime(2026, 10, 4),
        ),
        tx(
          id: '3',
          amount: 5000,
          categoryId: 'x',
          at: DateTime(2026, 10, 5),
        ), // tanpa sifat
      ], oct);

      expect(a.needTotal, 30000);
      expect(a.wantTotal, 10000);
      expect(a.needPercent, 75);
      expect(a.needCategories, {'m': 30000});
      expect(a.wantCategories, {'b': 10000});
      // pengeluaran tanpa sifat tetap ada di total
      expect(a.totalExpense, 45000);
    });

    test('peakDay memilih hari pertama saat seri', () {
      final a = MonthAnalysis.from([
        tx(id: '1', amount: 10, at: DateTime(2026, 10, 6)),
        tx(id: '2', amount: 10, at: DateTime(2026, 10, 12)),
      ], oct);
      expect(a.peakDay, 6);
    });
  });
}
