import 'package:finmate/screens/ubah_password_page.dart';
import 'package:finmate/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  late FakeAuthRepository authRepo;
  late AuthService auth;

  setUp(() {
    authRepo = FakeAuthRepository();
    auth = AuthService(auth: authRepo, users: FakeUserRepository());
  });

  /// Membuka halaman lewat push supaya `Navigator.pop` setelah sukses bisa
  /// diamati (kembali ke halaman 'asal').
  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => UbahPasswordPage(auth: auth),
                ),
              ),
              child: const Text('asal'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('asal'));
    await tester.pumpAndSettle();
  }

  Future<void> isi(
    WidgetTester tester, {
    String lama = 'lama123',
    String baru = 'baru123',
    String konfirmasi = 'baru123',
  }) async {
    await tester.enterText(find.byType(TextField).at(0), lama);
    await tester.enterText(find.byType(TextField).at(1), baru);
    await tester.enterText(find.byType(TextField).at(2), konfirmasi);
  }

  testWidgets('menampilkan tiga kolom password', (tester) async {
    await open(tester);
    expect(find.text('Ubah Password'), findsOneWidget);
    expect(find.text('Password Lama'), findsOneWidget);
    expect(find.text('Password Baru'), findsOneWidget);
    expect(find.text('Konfirmasi Password Baru'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
  });

  testWidgets('kolom kosong -> snackbar, tidak memanggil Firebase', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(find.text('Semua kolom harus diisi'), findsOneWidget);
    expect(authRepo.reauthEmail, isNull);
  });

  testWidgets('konfirmasi berbeda -> pesan', (tester) async {
    await open(tester);
    await isi(tester, konfirmasi: 'lain123');
    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(find.text('Konfirmasi password baru tidak sama'), findsOneWidget);
  });

  testWidgets('password lama salah -> pesan, tetap di halaman', (tester) async {
    authRepo.reauthError = FirebaseAuthException(code: 'wrong-password');
    await open(tester);
    await isi(tester);
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Password lama salah.'), findsOneWidget);
    expect(find.text('Ubah Password'), findsOneWidget);
  });

  testWidgets('berhasil -> password diganti dan halaman ditutup', (
    tester,
  ) async {
    await open(tester);
    await isi(tester);
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(authRepo.reauthPassword, 'lama123');
    expect(authRepo.newPassword, 'baru123');
    expect(find.text('asal'), findsOneWidget); // kembali ke halaman awal
  });
}
