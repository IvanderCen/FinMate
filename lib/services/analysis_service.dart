import '../models/transaction_model.dart';

/// Hasil hitungan pengeluaran untuk SATU bulan. Murni perhitungan di memori,
/// tidak mengakses Firestore.
class MonthAnalysis {
  final DateTime month;
  final int daysInMonth;

  /// Total pengeluaran per hari. Indeks 0 = tanggal 1.
  final List<int> dailyTotals;
  final List<bool> isWeekend;

  final int totalExpense;
  final int previousTotal; // total pengeluaran bulan sebelumnya

  final int needTotal;
  final int wantTotal;

  /// ID kategori -> total pengeluaran (seluruh / per sifat).
  final Map<String, int> categoryTotals;
  final Map<String, int> needCategories;
  final Map<String, int> wantCategories;

  const MonthAnalysis({
    required this.month,
    required this.daysInMonth,
    required this.dailyTotals,
    required this.isWeekend,
    required this.totalExpense,
    required this.previousTotal,
    required this.needTotal,
    required this.wantTotal,
    required this.categoryTotals,
    required this.needCategories,
    required this.wantCategories,
  });

  factory MonthAnalysis.from(List<TransactionModel> all, DateTime month) {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final prev = DateTime(month.year, month.month - 1);

    final daily = List<int>.filled(days, 0);
    final weekend = List<bool>.generate(
      days,
      (i) => DateTime(month.year, month.month, i + 1).weekday >= 6,
    );

    final categories = <String, int>{};
    final needs = <String, int>{};
    final wants = <String, int>{};
    var total = 0;
    var needTotal = 0;
    var wantTotal = 0;
    var previousTotal = 0;

    for (final t in all) {
      if (t.isIncome) continue;
      final d = t.createdAt;

      if (d.year == month.year && d.month == month.month) {
        total += t.amount;
        daily[d.day - 1] += t.amount;
        categories[t.categoryId] = (categories[t.categoryId] ?? 0) + t.amount;

        if (t.nature == TransactionNature.need) {
          needTotal += t.amount;
          needs[t.categoryId] = (needs[t.categoryId] ?? 0) + t.amount;
        } else if (t.nature == TransactionNature.want) {
          wantTotal += t.amount;
          wants[t.categoryId] = (wants[t.categoryId] ?? 0) + t.amount;
        }
      } else if (d.year == prev.year && d.month == prev.month) {
        previousTotal += t.amount;
      }
    }

    return MonthAnalysis(
      month: month,
      daysInMonth: days,
      dailyTotals: daily,
      isWeekend: weekend,
      totalExpense: total,
      previousTotal: previousTotal,
      needTotal: needTotal,
      wantTotal: wantTotal,
      categoryTotals: categories,
      needCategories: needs,
      wantCategories: wants,
    );
  }

  /// Tanggal dengan pengeluaran tertinggi (null bila belum ada pengeluaran).
  int? get peakDay {
    var best = -1;
    var bestValue = 0;
    for (var i = 0; i < dailyTotals.length; i++) {
      if (dailyTotals[i] > bestValue) {
        bestValue = dailyTotals[i];
        best = i;
      }
    }
    return best < 0 ? null : best + 1;
  }

  /// Kategori dengan pengeluaran terbesar (null bila kosong).
  MapEntry<String, int>? get topCategory {
    MapEntry<String, int>? top;
    for (final e in categoryTotals.entries) {
      if (top == null || e.value > top.value) top = e;
    }
    return top;
  }

  /// Persen perubahan dibanding bulan lalu. Null bila bulan lalu kosong.
  int? get changePercent {
    if (previousTotal == 0) return null;
    return ((totalExpense - previousTotal) * 100 / previousTotal).round();
  }

  /// Persen kebutuhan (0-100). Keinginan = 100 - ini.
  int get needPercent {
    final sum = needTotal + wantTotal;
    if (sum == 0) return 0;
    return (needTotal * 100 / sum).round();
  }
}
