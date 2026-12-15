import 'package:finmate/widgets/pill_tabs.dart';
import 'package:finmate/models/transaction_model.dart';
import 'package:finmate/screens/analisis_page.dart';
import 'package:finmate/widgets/money_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';
import '../helpers/env.dart';
import '../helpers/keypad.dart';
import '../helpers/pump.dart';
import '../helpers/skala.dart';

void main() {
  setUpAll(disableFontDownloads);

  Future<void> open(WidgetTester tester, TestEnv env) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: AnalisisPage(
          transactionService: env.transactionsService,
          categoryService: env.categoriesService,
          budgetService: env.budgets,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('judul dan tiga tab tampil', (tester) async {
    await open(tester, TestEnv());
    expect(find.text('Analisis Keuangan'), findsOneWidget);
    expect(find.text('Rangkuman'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    expect(find.text('Need vs Wants'), findsOneWidget);
  });

  testWidgets('Rangkuman tanpa pengeluaran: pesan kosong', (tester) async {
    await open(tester, TestEnv());
    expect(find.text('Belum ada pengeluaran bulan ini.'), findsWidgets);
    expect(find.text('Pola Pengeluaran'), findsOneWidget);
    expect(find.text('Kategori Terbesar'), findsOneWidget);
  });

  testWidgets('tab Budget tanpa budget: ajakan Atur Budget', (tester) async {
    await open(tester, TestEnv());
    await tester.tap(find.text('Budget'));
    await tester.pump();

    expect(find.text('Atur Budget'), findsOneWidget);
    expect(find.textContaining('Belum ada budget untuk'), findsOneWidget);
  });

  testWidgets('Atur Budget: nominal diisi lewat keypad lalu disimpan', (
    tester,
  ) async {
    final env = TestEnv(
      initialBalance: 1000000,
      categories: [category(id: 'c1', name: 'Makanan')],
    );
    await open(tester, env);
    await tester.tap(find.text('Budget'));
    await tester.pump();
    await tester.tap(find.text('Atur Budget'));
    await tester.pumpAndSettle();

    final kolom = find.widgetWithText(MoneyField, 'Makanan');
    expect(
      find.descendant(of: kolom, matching: find.text('Tanpa budget')),
      findsOneWidget,
    );
    await isiLewatKeypad(tester, kolom, 500000);
    expect(find.text('Rp 500.000'), findsOneWidget);

    await tester.tap(find.text('Simpan'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(env.budgetRepo.upserts!.single.amountLimit, 500000);
    expect(find.text('Budget Disimpan!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('tab Need vs Wants menampilkan kebutuhan dan keinginan', (
    tester,
  ) async {
    final now = DateTime.now();
    final env = TestEnv(
      initialBalance: 1000000,
      categories: [
        category(id: 'c1', name: 'Makanan'),
        category(id: 'c2', name: 'Belanja', nature: TransactionNature.want),
      ],
      transactions: [
        tx(
          id: '1',
          amount: 30000,
          categoryId: 'c1',
          nature: TransactionNature.need,
          at: now,
        ),
        tx(
          id: '2',
          amount: 10000,
          categoryId: 'c2',
          nature: TransactionNature.want,
          at: now,
        ),
      ],
    );
    await open(tester, env);
    await tester.tap(find.text('Need vs Wants'));
    await tester.pump();

    expect(find.text('Total Pengeluaran'), findsOneWidget);
    expect(find.text('Kebutuhan'), findsWidgets);
    expect(find.text('Keinginan'), findsWidgets);
  });

  group('font terbesar', () {
    Future<void> bukaBesar(WidgetTester tester) async {
      layarSempit(tester);
      final env = TestEnv();
      await tester.pumpWidget(
        appSkala(
          AnalisisPage(
            transactionService: env.transactionsService,
            categoryService: env.categoriesService,
            budgetService: env.budgets,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('tab tidak terpotong dan tidak overflow', (tester) async {
      await bukaBesar(tester);
      expect(tester.takeException(), isNull);
      for (final l in ['Rangkuman', 'Budget', 'Need vs Wants']) {
        expect(
          find.descendant(of: find.byType(PillTabs), matching: find.text(l)),
          findsOneWidget,
          reason: l,
        );
      }
    });

    testWidgets('tab Need vs Wants bisa dibuka setelah digeser', (
      tester,
    ) async {
      await bukaBesar(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-2')));
      await tester.pump();
      expect(find.text('Total Pengeluaran'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tab punya label untuk pembaca layar', (tester) async {
      final semantik = tester.ensureSemantics();
      await bukaBesar(tester);
      expect(find.bySemanticsLabel('Rangkuman'), findsWidgets);
      expect(find.bySemanticsLabel('Budget'), findsWidgets);
      expect(find.bySemanticsLabel('Need vs Wants'), findsWidgets);
      semantik.dispose();
    });
  });
}
