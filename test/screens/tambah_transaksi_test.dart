import 'package:finmate/models/transaction_model.dart';
import 'package:finmate/screens/tambah_transaksi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';
import '../helpers/env.dart';
import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  TestEnv env0({TransactionModel? existing}) => TestEnv(
        initialBalance: 100000,
        categories: [category(id: 'c1', name: 'Makanan')],
        transactions: existing == null ? null : [existing],
      );

  Future<void> open(
    WidgetTester tester,
    TestEnv env, {
    TransactionModel? existing,
  }) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: TambahTransaksi(
        existing: existing,
        categoryService: env.categoriesService,
        transactionService: env.transactionsService,
      ),
    ));
    await tester.pump();
    await tester.pump();
  }

  Future<void> popup(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('mode tambah: judul, tombol jenis, dan kolom', (tester) async {
    await open(tester, env0());
    expect(find.text('Tambah Transaksi'), findsOneWidget);
    expect(find.text('Pengeluaran'), findsWidgets);
    expect(find.text('Pemasukan'), findsWidgets);
    expect(find.text('Nominal'), findsOneWidget);
    // Label kolom digambar dengan RichText, jadi finder harus ikut mencarinya.
    expect(find.text('Kategori', findRichText: true), findsOneWidget);
  });

  testWidgets('simpan tanpa nominal -> pop-up input tidak valid',
      (tester) async {
    await open(tester, env0());
    await tester.tap(find.textContaining('Simpan'));
    await popup(tester);

    expect(find.text('Input Tidak Valid'), findsOneWidget);
    expect(find.text('Nominal transaksi harus lebih dari 0.'), findsOneWidget);
  });

  testWidgets('mode edit: judul, tombol, dan nama terisi', (tester) async {
    final old = tx(id: 't1', name: 'Warteg', amount: 10000);
    await open(tester, env0(existing: old), existing: old);

    expect(find.text('Edit Transaksi'), findsOneWidget);
    expect(find.text('Simpan Perubahan'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Warteg'), findsOneWidget);
  });

  testWidgets('edit dengan nama dikosongkan -> ditolak', (tester) async {
    final old = tx(id: 't1', name: 'Warteg', amount: 10000);
    final env = env0(existing: old);
    await open(tester, env, existing: old);

    await tester.enterText(find.widgetWithText(TextField, 'Warteg'), '');
    await tester.tap(find.text('Simpan Perubahan'));
    await popup(tester);

    expect(find.text('Nama transaksi belum diisi.'), findsOneWidget);
    expect(env.txRepo.updates, isEmpty);
  });

  testWidgets('edit valid -> data diperbarui dan pop-up berhasil',
      (tester) async {
    final old = tx(
      id: 't1',
      name: 'Warteg',
      amount: 10000,
      nature: TransactionNature.need,
    );
    final env = env0(existing: old);
    await open(tester, env, existing: old);

    await tester.enterText(find.widgetWithText(TextField, 'Warteg'), 'Warung');
    await tester.tap(find.text('Simpan Perubahan'));
    await popup(tester);

    expect(env.txRepo.updates['t1']!['name'], 'Warung');
    expect(find.text('Transaksi Diperbarui!'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
