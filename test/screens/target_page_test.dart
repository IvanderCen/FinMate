import 'package:finmate/screens/target_page.dart';
import 'package:finmate/widgets/money_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';
import '../helpers/env.dart';
import '../helpers/keypad.dart';
import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  Future<void> open(WidgetTester tester, TestEnv env) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TargetPage(service: env.savings)),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('tanpa target: tampil ajakan membuat target', (tester) async {
    await open(tester, TestEnv());
    expect(find.text('Wujudkan impianmu satu per satu!'), findsOneWidget);
  });

  testWidgets('dengan target: judul dan total tabungan tampil', (tester) async {
    final env = TestEnv(
      initialBalance: 1000000,
      goals: [goal(title: 'Beli Laptop', target: 5000000, current: 300000)],
    );
    await open(tester, env);

    expect(find.text('Beli Laptop'), findsWidgets);
    expect(find.text('Total Tabungan Terkumpul'), findsOneWidget);
    expect(find.textContaining('300.000'), findsWidgets);
  });

  dialogTests();
}

/// Test dialog & bottom sheet TargetPage (tambah, edit, tabung, hapus, detail).
void dialogTests() {
  Future<void> open(WidgetTester tester, TestEnv env) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TargetPage(service: env.savings)),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> settlePopup(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> closePopup(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }

  group('dialog TargetPage', () {
    testWidgets('tambah target: berhasil menyimpan', (tester) async {
      final env = TestEnv(initialBalance: 1000000);
      await open(tester, env);

      await tester.tap(find.text('Target Baru'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Target Tabungan'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Beli Motor');
      await isiLewatKeypad(
        tester,
        find.widgetWithText(MoneyField, 'Nominal Target (Rp)'),
        5000000,
      );
      expect(find.text('Rp 5.000.000'), findsOneWidget);
      await tester.tap(find.text('Simpan'));
      await settlePopup(tester);

      expect(env.goalRepo.setGoal?.title, 'Beli Motor');
      expect(env.goalRepo.setGoal?.targetAmount, 5000000);
      expect(find.text('Target Ditambahkan!'), findsOneWidget);
      await closePopup(tester);
    });

    testWidgets('tambah target: tabungan terkumpul bisa diisi lewat keypad', (
      tester,
    ) async {
      final env = TestEnv(initialBalance: 1000000);
      await open(tester, env);

      await tester.tap(find.text('Target Baru'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Beli Kamera');
      await isiLewatKeypad(
        tester,
        find.widgetWithText(MoneyField, 'Nominal Target (Rp)'),
        3000000,
      );
      await isiLewatKeypad(
        tester,
        find.widgetWithText(MoneyField, 'Tabungan Terkumpul (Rp)'),
        500000,
      );
      await tester.tap(find.text('Simpan'));
      await settlePopup(tester);

      expect(env.goalRepo.setGoal?.targetAmount, 3000000);
      expect(env.goalRepo.setGoal?.currentAmount, 500000);
      await closePopup(tester);
    });

    testWidgets('tambah target: nama kosong -> pop-up gagal', (tester) async {
      final env = TestEnv(initialBalance: 1000000);
      await open(tester, env);

      await tester.tap(find.text('Target Baru'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await settlePopup(tester);

      expect(find.text('Nama target belum diisi.'), findsOneWidget);
      expect(env.goalRepo.setGoal, isNull);
    });

    testWidgets('tambah target: Batal menutup dialog tanpa menyimpan', (
      tester,
    ) async {
      final env = TestEnv();
      await open(tester, env);

      await tester.tap(find.text('Target Baru'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Tambah Target Tabungan'), findsNothing);
      expect(env.goalRepo.writeCount, 0);
    });

    testWidgets('tambah tabungan: berhasil', (tester) async {
      final env = TestEnv(
        initialBalance: 1000000,
        goals: [goal(title: 'Laptop', target: 1000000, current: 0)],
      );
      await open(tester, env);

      await tester.tap(find.text('Tambah Tabungan'));
      await tester.pumpAndSettle();
      await isiLewatKeypad(tester, find.byType(MoneyField), 250000);
      await tester.tap(find.text('Simpan'));
      await settlePopup(tester);

      expect(env.goalRepo.updatedId, 'g1');
      expect(find.text('Tabungan Berhasil!'), findsOneWidget);
      await closePopup(tester);
    });

    testWidgets('tambah tabungan: "Penuhi sisa target" mengisi nominal', (
      tester,
    ) async {
      final env = TestEnv(
        initialBalance: 1000000,
        goals: [goal(target: 800000, current: 300000)],
      );
      await open(tester, env);

      await tester.tap(find.text('Tambah Tabungan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Penuhi sisa target'));
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(MoneyField),
          matching: find.text('Rp 500.000'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('tambah tabungan: saldo tidak cukup -> pop-up gagal', (
      tester,
    ) async {
      final env = TestEnv(
        initialBalance: 0,
        goals: [goal(target: 1000000, current: 0)],
      );
      await open(tester, env);

      await tester.tap(find.text('Tambah Tabungan'));
      await tester.pumpAndSettle();
      await isiLewatKeypad(tester, find.byType(MoneyField), 100000);
      await tester.tap(find.text('Simpan'));
      await settlePopup(tester);

      expect(find.textContaining('Saldo kamu Rp 0'), findsOneWidget);
      expect(env.goalRepo.updatedId, isNull);
    });

    testWidgets('detail target: tampil rincian lalu Hapus -> konfirmasi', (
      tester,
    ) async {
      final env = TestEnv(
        initialBalance: 1000000,
        goals: [goal(title: 'Laptop', target: 1000000, current: 400000)],
      );
      await open(tester, env);

      await tester.tap(find.text('Detail'));
      await tester.pumpAndSettle();
      expect(find.text('Sisa Tabungan'), findsWidgets);
      expect(find.text('Rp 600.000'), findsWidgets);
      expect(find.text('Progress'), findsOneWidget);

      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus Target?'), findsOneWidget);
      expect(find.textContaining('akan kembali ke saldo'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(env.goalRepo.deletedId, isNull);
    });

    testWidgets('hapus target: dikonfirmasi -> terhapus', (tester) async {
      final env = TestEnv(
        initialBalance: 1000000,
        goals: [goal(title: 'Laptop', target: 1000000, current: 0)],
      );
      await open(tester, env);

      await tester.tap(find.text('Detail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus').last);
      await settlePopup(tester);

      expect(env.goalRepo.deletedId, 'g1');
      expect(find.text('Target Dihapus!'), findsOneWidget);
      await closePopup(tester);
    });

    testWidgets('detail target: Edit membuka form berisi data target', (
      tester,
    ) async {
      final env = TestEnv(
        initialBalance: 1000000,
        goals: [goal(title: 'Laptop', target: 1000000, current: 0)],
      );
      await open(tester, env);

      await tester.tap(find.text('Detail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Target Tabungan'), findsOneWidget);
      final name = tester.widget<TextField>(find.byType(TextField).first);
      expect(name.controller!.text, 'Laptop');
    });
  });
}
