import 'dart:async';

import 'package:finmate/models/transaction_model.dart';
import 'package:finmate/screens/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';
import '../helpers/env.dart';
import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  Future<void> open(
    WidgetTester tester,
    TestEnv env, {
    Stream<String?>? photo,
    VoidCallback? onTargets,
    VoidCallback? onTransactions,
    VoidCallback? onBudget,
  }) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomePage(
            authService: env.auth,
            transactionService: env.transactionsService,
            goalService: env.savings,
            budgetService: env.budgets,
            photoStream: photo ?? Stream<String?>.value(null),
            onSeeAllTargets: onTargets,
            onSeeAllTransactions: onTransactions,
            onOpenBudget: onBudget,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('menyapa dengan nama depan pengguna', (tester) async {
    await open(tester, TestEnv());
    expect(find.text('Hai, Tester'), findsOneWidget);
    expect(find.text('Semangat kelola keuangan hari ini!'), findsOneWidget);
  });

  testWidgets('tanpa data: tampil keadaan kosong', (tester) async {
    await open(tester, TestEnv());
    expect(find.text('Belum ada transaksi.'), findsOneWidget);
    expect(find.textContaining('Belum ada budget bulan ini'), findsOneWidget);
    expect(
      find.text('Belum ada target tabungan. Tambahkan target pertamamu.'),
      findsOneWidget,
    );
  });

  testWidgets('saldo = saldo awal + pemasukan - pengeluaran - tabungan', (
    tester,
  ) async {
    final now = DateTime.now();
    final env = TestEnv(
      initialBalance: 1000000,
      transactions: [
        tx(id: 'a', type: TransactionType.income, amount: 500000, at: now),
        tx(id: 'b', type: TransactionType.expense, amount: 200000, at: now),
      ],
      goals: [goal(current: 100000)],
    );
    await open(tester, env);

    // 1.000.000 + 500.000 - 200.000 - 100.000 = 1.200.000
    expect(find.text('Saldo Tersisa'), findsOneWidget);
    expect(find.text('Rp 1.200.000,00'), findsOneWidget);
    expect(find.text('Pemasukan Bulan ini'), findsOneWidget);
    expect(find.text('Pengeluaran Bulan ini'), findsOneWidget);
    expect(find.text('Rp 500.000'), findsWidgets);
    expect(find.text('Rp 200.000'), findsWidgets);
  });

  testWidgets('tombol mata menyembunyikan dan menampilkan saldo', (
    tester,
  ) async {
    final env = TestEnv(initialBalance: 750000);
    await open(tester, env);

    expect(find.text('Rp 750.000,00'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(find.text('••••••••'), findsOneWidget);
    expect(find.text('Rp 750.000,00'), findsNothing);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();
    expect(find.text('Rp 750.000,00'), findsOneWidget);
  });

  testWidgets('transaksi terakhir dan target tampil', (tester) async {
    final env = TestEnv(
      initialBalance: 1000000,
      transactions: [
        tx(name: 'Makan Siang', amount: 25000, at: DateTime.now()),
      ],
      goals: [goal(title: 'Beli Laptop', target: 5000000, current: 1000000)],
    );
    await open(tester, env);

    expect(find.text('Transaksi Terakhir'), findsOneWidget);
    expect(find.text('Makan Siang'), findsOneWidget);
    expect(find.text('Target Tabungan'), findsOneWidget);
    expect(find.text('Beli Laptop'), findsOneWidget);
    expect(find.textContaining('Hari ini'), findsWidgets);
  });

  testWidgets('"Lihat Semuanya" memanggil callback tab', (tester) async {
    var targets = 0;
    var transactions = 0;
    final env = TestEnv(
      initialBalance: 1000000,
      transactions: [tx(at: DateTime.now())],
      goals: [goal()],
    );
    await open(
      tester,
      env,
      onTargets: () => targets++,
      onTransactions: () => transactions++,
    );

    final seeAll = find.text('Lihat Semuanya');
    expect(seeAll, findsWidgets);
    await tester.tap(seeAll.first);
    await tester.pump();
    await tester.tap(seeAll.last);
    await tester.pump();

    expect(targets + transactions, greaterThan(0));
  });

  testWidgets('kartu budget memanggil onOpenBudget', (tester) async {
    var opened = 0;
    await open(tester, TestEnv(), onBudget: () => opened++);

    await tester.tap(find.text('Budget Bulanan'));
    await tester.pump();
    expect(opened, 1);
  });

  testWidgets('tanpa foto: avatar memakai inisial nama', (tester) async {
    await open(tester, TestEnv());
    expect(find.text('T'), findsOneWidget);
  });

  testWidgets('foto base64 rusak tidak membuat halaman crash', (tester) async {
    final controller = StreamController<String?>();
    addTearDown(controller.close);
    await open(tester, TestEnv(), photo: controller.stream);

    controller.add('%%bukan-base64%%');
    await tester.pump();

    expect(find.text('Hai, Tester'), findsOneWidget);
    expect(find.text('T'), findsOneWidget);
  });
}
