import 'package:finmate/screens/bantuan_page.dart';
import 'package:finmate/screens/profile_screen.dart';
import 'package:finmate/screens/tentang_aplikasi_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/env.dart';
import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  Future<void> open(
    WidgetTester tester, {
    Stream<Map<String, dynamic>?>? stream,
    TestEnv? env,
    String? name,
    String? email,
  }) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileScreen(
            profileStream: stream ?? Stream.value(null),
            initialName: name,
            initialEmail: email,
            auth: (env ?? TestEnv()).auth,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('menampilkan semua menu profil', (tester) async {
    await open(tester);
    for (final label in [
      'Profil',
      'Edit Profil',
      'Ubah Password',
      'Notifikasi',
      'Pengaturan',
      'Bantuan',
      'Tentang Aplikasi',
      'Logout',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
  });

  testWidgets('tanpa data: nama dan email bawaan', (tester) async {
    await open(tester);
    expect(find.text('Pengguna FinMate'), findsOneWidget);
    expect(find.text('Akun FinMate'), findsOneWidget);
  });

  testWidgets('nama & email dari dokumen profil menimpa nilai awal', (
    tester,
  ) async {
    await open(
      tester,
      name: 'Nama Lama',
      email: 'lama@mail.com',
      stream: Stream.value({'name': 'Januar', 'email': 'januar@mail.com'}),
    );
    expect(find.text('Januar'), findsOneWidget);
    expect(find.text('januar@mail.com'), findsOneWidget);
    expect(find.text('Nama Lama'), findsNothing);
  });

  testWidgets('menampilkan "Memuat..." selama belum ada data pertama', (
    tester,
  ) async {
    await open(tester, stream: const Stream<Map<String, dynamic>?>.empty());
    expect(find.text('Memuat...'), findsOneWidget);
  });

  testWidgets('setelah data pertama tiba, "Memuat..." hilang', (tester) async {
    await open(tester, stream: Stream.value({'name': 'Budi'}));
    expect(find.text('Memuat...'), findsNothing);
    expect(find.text('Budi'), findsOneWidget);
  });

  testWidgets('galat pada aliran profil tidak membuat halaman crash', (
    tester,
  ) async {
    await open(
      tester,
      stream: Stream<Map<String, dynamic>?>.error(Exception('putus')),
    );
    expect(find.text('Memuat...'), findsNothing);
    expect(find.text('Pengguna FinMate'), findsOneWidget);
  });

  testWidgets('Bantuan dan Tentang Aplikasi membuka halamannya', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('Bantuan'));
    await tester.pumpAndSettle();
    expect(find.byType(BantuanPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(BantuanPage))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tentang Aplikasi'));
    await tester.pumpAndSettle();
    expect(find.byType(TentangAplikasiPage), findsOneWidget);
  });

  testWidgets('Edit Profil membuka lembar edit berisi nama saat ini', (
    tester,
  ) async {
    await open(tester, stream: Stream.value({'name': 'Januar'}));
    await tester.tap(find.text('Edit Profil'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller!.text, 'Januar');
  });

  testWidgets('Logout: pop-up berhasil lalu keluar dari akun', (tester) async {
    final env = TestEnv();
    await open(tester, env: env);

    await tester.tap(find.text('Logout'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Logout Berhasil!'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(env.authRepo.signedOut, isTrue);
  });
}
