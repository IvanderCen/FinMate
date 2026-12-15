import 'package:finmate/widgets/donut_chart.dart';
import 'package:finmate/widgets/spending_bar_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  group('DonutChart', () {
    testWidgets('menampilkan teks di tengah dan memakai ukuran yang diminta', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const DonutChart(
            values: [75, 25],
            colors: [Colors.blue, Colors.orange],
            centerTitle: 'Kebutuhan',
            centerValue: '75%',
            size: 200,
          ),
        ),
      );

      expect(find.text('Kebutuhan'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      expect(tester.getSize(find.byType(DonutChart)), const Size(200, 200));
    });

    testWidgets('semua nilai 0 tetap tergambar tanpa error', (tester) async {
      await tester.pumpWidget(
        host(
          const DonutChart(
            values: [0, 0],
            colors: [Colors.blue, Colors.orange],
            centerTitle: 'Kosong',
            centerValue: '0%',
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Kosong'), findsOneWidget);
    });

    testWidgets('daftar nilai kosong tidak membuat error', (tester) async {
      await tester.pumpWidget(
        host(
          const DonutChart(
            values: [],
            colors: [],
            centerTitle: 'x',
            centerValue: 'y',
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('bisa dibangun ulang dengan nilai berbeda', (tester) async {
      Widget chart(List<double> v) => host(
        DonutChart(
          values: v,
          colors: const [Colors.blue, Colors.orange],
          centerTitle: 't',
          centerValue: 'v',
        ),
      );
      await tester.pumpWidget(chart([1, 1]));
      await tester.pumpWidget(chart([3, 1]));
      expect(tester.takeException(), isNull);
    });
  });

  group('SpendingBarChart.niceStep', () {
    test('tanpa data memakai langkah bawaan 50.000', () {
      expect(SpendingBarChart.niceStep(0), 50000);
      expect(SpendingBarChart.niceStep(-10), 50000);
    });

    final expected = <int, int>{
      3: 1,
      4: 2,
      300: 100,
      30000: 10000,
      90000: 50000,
      100000: 50000,
      150000: 50000,
      1000000: 500000,
    };
    expected.forEach((max, step) {
      test('niceStep($max) = $step', () {
        expect(SpendingBarChart.niceStep(max), step);
      });
    });

    test('3 garis bantu selalu cukup menampung nilai tertinggi', () {
      for (var max = 1; max < 3000000; max += 7919) {
        expect(
          SpendingBarChart.niceStep(max) * 3,
          greaterThanOrEqualTo(max),
          reason: 'max=$max',
        );
      }
    });

    test('langkah berbentuk 1, 2, atau 5 x 10^n', () {
      for (var max = 1; max < 3000000; max += 12347) {
        var s = SpendingBarChart.niceStep(max);
        while (s % 10 == 0 && s > 10) {
          s ~/= 10;
        }
        expect([1, 2, 5, 10], contains(s), reason: 'max=$max');
      }
    });
  });

  group('SpendingBarChart widget', () {
    List<int> values() => List<int>.generate(31, (i) => i == 8 ? 90000 : 0);
    List<bool> weekends() =>
        List<bool>.generate(31, (i) => (i + 1) % 7 == 0 || (i + 1) % 7 == 6);

    testWidgets('label sumbu Y mengikuti langkah bulat', (tester) async {
      await tester.pumpWidget(
        host(
          SizedBox(
            width: 360,
            child: SpendingBarChart(values: values(), isWeekend: weekends()),
          ),
        ),
      );

      for (final label in ['0', '50K', '100K', '150K']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('label sumbu X pada tanggal 1, 8, 15, 22, 29', (tester) async {
      await tester.pumpWidget(
        host(
          SizedBox(
            width: 360,
            child: SpendingBarChart(values: values(), isWeekend: weekends()),
          ),
        ),
      );

      for (final day in ['1', '8', '15', '22', '29']) {
        expect(find.text(day), findsOneWidget, reason: day);
      }
      expect(find.text('2'), findsNothing);
    });

    testWidgets('batang akhir pekan memakai warna berbeda', (tester) async {
      final w = weekends();
      await tester.pumpWidget(
        host(
          SizedBox(
            width: 360,
            child: SpendingBarChart(values: values(), isWeekend: w),
          ),
        ),
      );

      int countColor(Color c) => find
          .byWidgetPredicate(
            (x) =>
                x is Container &&
                x.decoration is BoxDecoration &&
                (x.decoration as BoxDecoration).color == c,
          )
          .evaluate()
          .length;

      const chart = SpendingBarChart(values: [], isWeekend: []);
      expect(countColor(chart.weekendColor), w.where((e) => e).length);
      expect(countColor(chart.weekdayColor), w.where((e) => !e).length);
    });

    testWidgets('data kosong tidak membuat error', (tester) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 360,
            child: SpendingBarChart(values: [], isWeekend: []),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('150K'), findsOneWidget); // 3 x 50.000 bawaan
    });
  });
}
