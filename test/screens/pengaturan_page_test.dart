import 'package:finmate/models/app_user.dart';
import 'package:finmate/screens/pengaturan_page.dart';
import 'package:finmate/screens/ubah_password_page.dart';
import 'package:finmate/widgets/money_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/builders.dart';
import '../helpers/env.dart';
import '../helpers/keypad.dart';
import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(WidgetTester tester, TestEnv env) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: PengaturanPage(authService: env.auth, userService: env.users),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('menampilkan semua bagian dan saldo awal saat ini', (
    tester,
  ) async {
    await open(tester, TestEnv(initialBalance: 500000));

    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Ubah Saldo Awal'), findsOneWidget);
    expect(find.text('Saat ini: Rp 500.000'), findsOneWidget);
    expect(find.text('Mode Tampilan'), findsOneWidget);
    expect(find.text('Bahasa'), findsOneWidget);
    expect(find.text('Keamanan Akun'), findsOneWidget);
    expect(find.text('Hapus Data Aplikasi'), findsOneWidget);
    expect(find.text('Reset Data Keuangan'), findsOneWidget);
    expect(find.text('Hapus Akun'), findsOneWidget);
  });

  testWidgets('saldo awal 0 ditampilkan sebagai Rp 0', (tester) async {
    await open(tester, TestEnv());
    expect(find.text('Saat ini: Rp 0'), findsOneWidget);
  });

  testWidgets('Keamanan Akun membuka halaman Ubah Password', (tester) async {
    await open(tester, TestEnv());
    await tester.tap(find.text('Keamanan Akun'));
    await tester.pumpAndSettle();
    expect(find.byType(UbahPasswordPage), findsOneWidget);
  });

  testWidgets('ubah saldo awal: nominal kosong -> pop-up gagal', (
    tester,
  ) async {
    final env = TestEnv(initialBalance: 0);
    await open(tester, env);

    await tester.tap(find.text('Ubah Saldo Awal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Isi nominal saldo awal.'), findsOneWidget);
    expect(env.userRepo.merges, isEmpty);
  });

  testWidgets('ubah saldo awal: berhasil menyimpan dan menampilkan pop-up', (
    tester,
  ) async {
    final env = TestEnv(initialBalance: 100000);
    await open(tester, env);

    await tester.tap(find.text('Ubah Saldo Awal'));
    await tester.pumpAndSettle();
    await isiLewatKeypad(tester, find.byType(MoneyField), 750000);
    await tester.tap(find.text('Simpan'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(env.userRepo.merges.single['initial_balance'], 750000);
    expect(find.text('Saldo Awal Disimpan!'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('ubah saldo awal: bisa disetel ke Rp 0 lewat keypad', (
    tester,
  ) async {
    final env = TestEnv(initialBalance: 100000);
    await open(tester, env);

    await tester.tap(find.text('Ubah Saldo Awal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MoneyField));
    await tester.pumpAndSettle();
    expect(find.text('Rp 100.000'), findsWidgets);

    await tester.longPress(find.byKey(const ValueKey('kunci-hapus')));
    await tester.pump();
    await tester.tap(find.text('Setel ke Rp 0'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(env.userRepo.merges.single['initial_balance'], 0);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('ubah saldo awal ditolak bila saldo jadi negatif', (
    tester,
  ) async {
    final env = TestEnv(
      initialBalance: 500000,
      transactions: [tx(amount: 300000)],
      goals: [goal(current: 100000)],
    );
    await open(tester, env);

    await tester.tap(find.text('Ubah Saldo Awal'));
    await tester.pumpAndSettle();
    await isiLewatKeypad(tester, find.byType(MoneyField), 150000);
    await tester.tap(find.text('Simpan'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('Saldo awal terlalu kecil'), findsOneWidget);
    expect(env.userRepo.merges, isEmpty);
  });

  testWidgets('Hapus Data Aplikasi: batal tidak menghapus apa pun', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'kunci': 'nilai'});
    await open(tester, TestEnv());

    await tester.tap(find.text('Hapus Data Aplikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Data Aplikasi?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('kunci'), 'nilai');
  });

  testWidgets('Hapus Data Aplikasi: konfirmasi mengosongkan preferensi lokal', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'kunci': 'nilai'});
    await open(tester, TestEnv());

    await tester.tap(find.text('Hapus Data Aplikasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Data Lokal Dihapus'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('Mode Tampilan: hanya Terang yang tersedia', (tester) async {
    await open(tester, TestEnv());
    await tester.tap(find.text('Mode Tampilan'));
    await tester.pumpAndSettle();

    expect(find.text('Terang'), findsWidgets);
    expect(find.text('Gelap'), findsOneWidget);
    expect(find.text('Segera hadir'), findsWidgets);
  });

  test('AppUser dipakai dengan benar oleh fake', () {
    // Pengaman kecil: TestEnv menyiapkan AppUser dengan saldo awal diminta.
    final env = TestEnv(initialBalance: 42);
    expect(env.userRepo.user, isA<AppUser>());
    expect(env.userRepo.user!.initialBalance, 42);
  });
}
