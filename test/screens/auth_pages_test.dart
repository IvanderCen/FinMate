import 'package:finmate/screens/login_page.dart';
import 'package:finmate/screens/lupa_password_page.dart';
import 'package:finmate/screens/register_page.dart';
import 'package:finmate/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  late FakeAuthRepository authRepo;
  late FakeUserRepository userRepo;
  late AuthService auth;

  setUp(() {
    authRepo = FakeAuthRepository();
    userRepo = FakeUserRepository();
    auth = AuthService(auth: authRepo, users: userRepo);
  });

  void tallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> settlePopup(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('LoginPage', () {
    testWidgets('menampilkan judul dan dua kolom', (tester) async {
      tallScreen(tester);
      await tester.pumpWidget(MaterialApp(home: LoginPage(auth: auth)));

      expect(find.text('FinMate'), findsOneWidget);
      expect(find.text('Masuk untuk melanjutkan'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text('Login'), findsOneWidget);
    });

    testWidgets('kolom kosong -> pop-up gagal, tidak memanggil Firebase', (
      tester,
    ) async {
      tallScreen(tester);
      await tester.pumpWidget(MaterialApp(home: LoginPage(auth: auth)));

      await tester.tap(find.text('Login'));
      await settlePopup(tester);

      expect(find.text('Login Gagal'), findsOneWidget);
      expect(find.text('Email dan password harus diisi'), findsOneWidget);
      expect(authRepo.lastSignInEmail, isNull);
    });

    testWidgets('mengirim email dan password yang diketik', (tester) async {
      tallScreen(tester);
      await tester.pumpWidget(MaterialApp(home: LoginPage(auth: auth)));

      await tester.enterText(find.byType(TextField).at(0), 'a@b.c');
      await tester.enterText(find.byType(TextField).at(1), 'rahasia');
      await tester.tap(find.text('Login'));
      await settlePopup(tester);

      expect(authRepo.lastSignInEmail, 'a@b.c');
      expect(authRepo.lastSignInPassword, 'rahasia');
      expect(find.text('Login Gagal'), findsNothing);
    });

    testWidgets('kredensial salah -> pesan ramah di pop-up', (tester) async {
      tallScreen(tester);
      authRepo.signInError = FirebaseAuthException(code: 'wrong-password');
      await tester.pumpWidget(MaterialApp(home: LoginPage(auth: auth)));

      await tester.enterText(find.byType(TextField).at(0), 'a@b.c');
      await tester.enterText(find.byType(TextField).at(1), 'salah');
      await tester.tap(find.text('Login'));
      await settlePopup(tester);

      expect(find.text('Email atau password salah.'), findsOneWidget);

      await tester.tap(find.text('Oke'));
      await tester.pumpAndSettle();
      expect(find.text('Login Gagal'), findsNothing);
    });
  });

  group('RegisterPage', () {
    testWidgets('menampilkan empat kolom', (tester) async {
      tallScreen(tester);
      await tester.pumpWidget(MaterialApp(home: RegisterPage(auth: auth)));

      expect(find.text('Daftar Akun'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(4));
    });

    testWidgets('konfirmasi password beda -> pop-up gagal', (tester) async {
      tallScreen(tester);
      await tester.pumpWidget(MaterialApp(home: RegisterPage(auth: auth)));

      await tester.enterText(find.byType(TextField).at(0), 'Budi');
      await tester.enterText(find.byType(TextField).at(1), 'b@mail.com');
      await tester.enterText(find.byType(TextField).at(2), 'abcdef');
      await tester.enterText(find.byType(TextField).at(3), 'abcxyz');
      await tester.tap(find.text('Daftar'));
      await settlePopup(tester);

      expect(find.text('Pendaftaran Gagal'), findsOneWidget);
      expect(find.text('Konfirmasi password tidak sama'), findsOneWidget);
      expect(userRepo.created, isNull);
    });

    testWidgets('data valid -> akun dibuat dan pop-up berhasil', (
      tester,
    ) async {
      tallScreen(tester);
      await tester.pumpWidget(MaterialApp(home: RegisterPage(auth: auth)));

      await tester.enterText(find.byType(TextField).at(0), 'Budi');
      await tester.enterText(find.byType(TextField).at(1), 'b@mail.com');
      await tester.enterText(find.byType(TextField).at(2), 'abcdef');
      await tester.enterText(find.byType(TextField).at(3), 'abcdef');
      await tester.tap(find.text('Daftar'));
      await settlePopup(tester);

      expect(find.text('Pendaftaran Berhasil!'), findsOneWidget);
      expect(find.textContaining('Budi'), findsWidgets);
      expect(userRepo.created!.email, 'b@mail.com');
      expect(userRepo.created!.onboardingDone, isFalse);

      // habiskan timer tutup-otomatis pop-up
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    });
  });

  group('LupaPasswordPage', () {
    testWidgets('menampilkan form awal', (tester) async {
      tallScreen(tester);
      await tester.pumpWidget(MaterialApp(home: LupaPasswordPage(auth: auth)));

      expect(find.text('Lupa Password'), findsOneWidget);
      expect(find.text('Kirim Link'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('email kosong -> pop-up gagal', (tester) async {
      tallScreen(tester);
      await tester.pumpWidget(MaterialApp(home: LupaPasswordPage(auth: auth)));

      await tester.tap(find.text('Kirim Link'));
      await settlePopup(tester);

      expect(find.text('Gagal Mengirim Link'), findsOneWidget);
      expect(find.text('Email harus diisi'), findsOneWidget);
    });

    testWidgets('berhasil -> pop-up, layar "Cek email", dan hitung mundur', (
      tester,
    ) async {
      tallScreen(tester);
      await tester.pumpWidget(MaterialApp(home: LupaPasswordPage(auth: auth)));

      await tester.enterText(find.byType(TextField), 'a@b.c');
      await tester.tap(find.text('Kirim Link'));
      await settlePopup(tester);

      expect(authRepo.lastResetEmail, 'a@b.c');
      expect(find.text('Link Terkirim!'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3)); // pop-up menutup sendiri
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      expect(find.text('Cek email kamu'), findsOneWidget);
      expect(find.textContaining('Kirim ulang dalam'), findsOneWidget);

      // lepas halaman supaya timer hitung mundur dibatalkan
      await tester.pumpWidget(const SizedBox());
    });
  });
}
