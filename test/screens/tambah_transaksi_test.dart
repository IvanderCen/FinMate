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
    await tester.pumpWidget(
      MaterialApp(
        home: TambahTransaksi(
          existing: existing,
          categoryService: env.categoriesService,
          transactionService: env.transactionsService,
        ),
      ),
    );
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

  testWidgets('simpan tanpa nominal -> pop-up input tidak valid', (
    tester,
  ) async {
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

  testWidgets('edit valid -> data diperbarui dan pop-up berhasil', (
    tester,
  ) async {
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

  // --- Keypad nominal ---

  Future<void> ketik(WidgetTester tester, List<String> kunci) async {
    for (final k in kunci) {
      await tester.tap(find.byKey(ValueKey('kunci-$k')));
      await tester.pump();
    }
  }

  Future<void> isiNominal(WidgetTester tester, List<String> kunci) async {
    await tester.tap(find.byKey(const Key('nominal')));
    await tester.pumpAndSettle();
    await ketik(tester, kunci);
    await tester.tap(find.text('Simpan Nominal'));
    await tester.pumpAndSettle();
  }

  Future<void> pilihKategori(WidgetTester tester, String nama) async {
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(nama).last);
    await tester.pumpAndSettle();
  }

  Future<void> tutupPopupBerhasil(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }

  TestEnv envKategori() => TestEnv(
    initialBalance: 100000,
    categories: [
      category(
        id: 'k1',
        name: 'Gaji',
        type: TransactionType.income,
        nature: null,
      ),
      category(id: 'c1', name: 'Makanan'),
    ],
  );

  group('keypad nominal', () {
    testWidgets('ketuk nominal membuka keypad dan hasilnya tampil berformat', (
      tester,
    ) async {
      await open(tester, env0());
      expect(find.text('Rp0'), findsOneWidget);
      expect(find.text('Ketuk untuk mengubah'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nominal')));
      await tester.pumpAndSettle();
      expect(find.text('Nominal Pemasukan'), findsOneWidget);

      await ketik(tester, ['2', '5', '000']);
      expect(find.text('Rp 25.000'), findsOneWidget);
      await tester.tap(find.text('Simpan Nominal'));
      await tester.pumpAndSettle();

      expect(find.text('Rp25.000'), findsOneWidget);
      expect(find.text('Dua puluh lima ribu rupiah'), findsOneWidget);
      expect(find.text('Ketuk untuk mengubah'), findsNothing);
    });

    testWidgets('judul keypad mengikuti tab pengeluaran', (tester) async {
      await open(tester, env0());
      await tester.tap(find.text('Pengeluaran').first);
      await tester.pump();
      await tester.tap(find.byKey(const Key('nominal')));
      await tester.pumpAndSettle();
      expect(find.text('Nominal Pengeluaran'), findsOneWidget);
    });

    testWidgets('menutup keypad tanpa simpan tidak mengubah nominal', (
      tester,
    ) async {
      await open(tester, env0());
      await tester.tap(find.byKey(const Key('nominal')));
      await tester.pumpAndSettle();
      await ketik(tester, ['9']);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Rp0'), findsOneWidget);
    });

    testWidgets('mode edit: nominal lama tampil dan terisi di keypad', (
      tester,
    ) async {
      final old = tx(id: 't1', name: 'Warteg', amount: 10000);
      await open(tester, env0(existing: old), existing: old);
      expect(find.text('Rp10.000'), findsOneWidget);
      expect(find.text('Sepuluh ribu rupiah'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nominal')));
      await tester.pumpAndSettle();
      expect(find.text('Rp 10.000'), findsOneWidget);
    });

    testWidgets('alur pemasukan lengkap dengan keypad', (tester) async {
      final env = envKategori();
      await open(tester, env);

      await isiNominal(tester, ['5', '0', '000']);
      await tester.enterText(find.byType(TextField).first, 'Gaji bulanan');
      await pilihKategori(tester, 'Gaji');
      await tester.tap(find.text('Simpan Pemasukan'));
      await popup(tester);

      final tersimpan = env.txRepo.added.single;
      expect(tersimpan.amount, 50000);
      expect(tersimpan.type, TransactionType.income);
      expect(tersimpan.name, 'Gaji bulanan');
      expect(find.text('Pemasukan Tersimpan!'), findsOneWidget);
      expect(
        find.text(
          'Pemasukan "Gaji bulanan" sebesar Rp50.000 berhasil disimpan.',
        ),
        findsOneWidget,
      );
      await tutupPopupBerhasil(tester);
    });

    testWidgets('alur pengeluaran lengkap dengan keypad', (tester) async {
      final env = envKategori();
      await open(tester, env);

      await tester.tap(find.text('Pengeluaran').first);
      await tester.pump();
      await isiNominal(tester, ['2', '5', '000']);
      await tester.enterText(find.byType(TextField).first, 'Makan siang');
      await pilihKategori(tester, 'Makanan');
      await tester.tap(find.text('Simpan Pengeluaran'));
      await popup(tester);

      final tersimpan = env.txRepo.added.single;
      expect(tersimpan.amount, 25000);
      expect(tersimpan.type, TransactionType.expense);
      expect(tersimpan.nature, TransactionNature.need);
      expect(find.text('Pengeluaran Tersimpan!'), findsOneWidget);
      await tutupPopupBerhasil(tester);
    });
  });
}
