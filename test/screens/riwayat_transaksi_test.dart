import 'package:finmate/widgets/pill_tabs.dart';
import 'package:finmate/models/saving_log.dart';
import 'package:finmate/models/transaction_model.dart';
import 'package:finmate/screens/riwayat_transaksi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';
import '../helpers/env.dart';
import '../helpers/pump.dart';
import '../helpers/skala.dart';

void main() {
  setUpAll(disableFontDownloads);

  final now = DateTime.now();

  TestEnv envWithData() {
    return TestEnv(
      initialBalance: 1000000,
      categories: [
        category(id: 'c1', name: 'Makanan'),
        category(
          id: 'g',
          name: 'Gaji',
          type: TransactionType.income,
          nature: null,
        ),
      ],
      transactions: [
        tx(id: 'e1', name: 'Kopi susu', amount: 25000, at: now),
        tx(
          id: 'i1',
          name: 'Gaji bulanan',
          amount: 3000000,
          categoryId: 'g',
          type: TransactionType.income,
          at: now,
        ),
      ],
      logs: [
        SavingLog(
          id: 'l1',
          userId: 'u1',
          goalId: 'g1',
          goalTitle: 'Laptop',
          kind: SavingLogKind.deposit,
          amount: 100000,
          savedAfter: 100000,
          createdAt: now,
        ),
      ],
    );
  }

  Future<void> open(WidgetTester tester, TestEnv env) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: RiwayatTransaksi(
          transactionService: env.transactionsService,
          categoryService: env.categoriesService,
          goalService: env.savings,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('tanpa data: tampil keadaan kosong', (tester) async {
    await open(tester, TestEnv());
    expect(find.text('Riwayat Transaksi'), findsOneWidget);
    expect(find.text('Belum ada transaksi'), findsOneWidget);
  });

  testWidgets('tab Semua menampilkan transaksi dan catatan tabungan', (
    tester,
  ) async {
    await open(tester, envWithData());
    expect(find.text('Kopi susu'), findsOneWidget);
    expect(find.text('Gaji bulanan'), findsOneWidget);
    expect(find.text('Menabung ke Laptop'), findsOneWidget);
  });

  testWidgets('tab Pemasukan hanya menampilkan pemasukan', (tester) async {
    await open(tester, envWithData());
    await tester.tap(find.text('Pemasukan').first);
    await tester.pump();

    expect(find.text('Gaji bulanan'), findsOneWidget);
    expect(find.text('Kopi susu'), findsNothing);
    expect(find.text('Menabung ke Laptop'), findsNothing);
  });

  testWidgets('tab Pengeluaran hanya menampilkan pengeluaran', (tester) async {
    await open(tester, envWithData());
    await tester.tap(find.text('Pengeluaran').first);
    await tester.pump();

    expect(find.text('Kopi susu'), findsOneWidget);
    expect(find.text('Gaji bulanan'), findsNothing);
  });

  testWidgets('tab Tabungan hanya menampilkan catatan tabungan', (
    tester,
  ) async {
    await open(tester, envWithData());
    await tester.tap(find.text('Tabungan').first);
    await tester.pump();

    expect(find.text('Menabung ke Laptop'), findsOneWidget);
    expect(find.text('Kopi susu'), findsNothing);
  });

  testWidgets('pencarian menyaring daftar', (tester) async {
    await open(tester, envWithData());
    await tester.enterText(find.byType(TextField), 'kopi');
    await tester.pump();

    expect(find.text('Kopi susu'), findsOneWidget);
    expect(find.text('Gaji bulanan'), findsNothing);
  });

  testWidgets('pencarian tanpa hasil: pesan tidak ditemukan', (tester) async {
    await open(tester, envWithData());
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.text('Transaksi tidak ditemukan'), findsOneWidget);
  });

  testWidgets('tombol filter sudah tidak ada', (tester) async {
    await open(tester, envWithData());
    expect(find.byIcon(Icons.filter_list), findsNothing);
    expect(find.byIcon(Icons.tune), findsNothing);
  });

  testWidgets('mengetuk transaksi membuka detail dengan Edit dan Hapus', (
    tester,
  ) async {
    await open(tester, envWithData());
    await tester.tap(find.text('Kopi susu'));
    await tester.pumpAndSettle();

    expect(find.text('Kategori'), findsOneWidget);
    expect(find.text('Makanan'), findsWidgets);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);
  });

  testWidgets('hapus: konfirmasi lalu transaksi di-soft-delete', (
    tester,
  ) async {
    final env = envWithData();
    await open(tester, env);

    await tester.tap(find.text('Kopi susu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus transaksi?'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(env.txRepo.deleted, ['e1']);
    expect(find.text('Transaksi Dihapus!'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('batal pada konfirmasi tidak menghapus', (tester) async {
    final env = envWithData();
    await open(tester, env);

    await tester.tap(find.text('Kopi susu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(env.txRepo.deleted, isEmpty);
  });

  group('font terbesar', () {
    Future<void> bukaBesar(WidgetTester tester) async {
      layarSempit(tester);
      final env = TestEnv();
      await tester.pumpWidget(
        appSkala(
          RiwayatTransaksi(
            transactionService: env.transactionsService,
            categoryService: env.categoriesService,
            goalService: env.savings,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('filter kategori tidak terpotong dan tidak overflow', (
      tester,
    ) async {
      await bukaBesar(tester);
      expect(tester.takeException(), isNull);
      for (final l in ['Semua', 'Pemasukan', 'Pengeluaran', 'Tabungan']) {
        expect(
          find.descendant(of: find.byType(PillTabs), matching: find.text(l)),
          findsOneWidget,
          reason: l,
        );
      }
    });

    testWidgets('filter Tabungan bisa dipilih setelah digeser', (tester) async {
      await bukaBesar(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('tab-3')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tab-3')));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('filter punya label untuk pembaca layar', (tester) async {
      final semantik = tester.ensureSemantics();
      await bukaBesar(tester);
      for (final l in ['Semua', 'Pemasukan', 'Pengeluaran', 'Tabungan']) {
        expect(find.bySemanticsLabel(l), findsWidgets, reason: l);
      }
      semantik.dispose();
    });
  });
}
