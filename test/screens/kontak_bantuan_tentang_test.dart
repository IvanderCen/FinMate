import 'package:finmate/screens/bantuan_page.dart';
import 'package:finmate/screens/kontak_page.dart';
import 'package:finmate/screens/tentang_aplikasi_page.dart';
import 'package:finmate/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('KontakPage', () {
    late FakeSupportService support;
    late AuthService auth;

    setUp(() {
      support = FakeSupportService();
      auth = AuthService(
        auth: FakeAuthRepository(uid: 'budi'),
        users: FakeUserRepository(),
      );
    });

    Future<void> open(WidgetTester tester) async {
      tall(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => KontakPage(auth: auth, support: support),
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

    testWidgets('email terisi otomatis dari akun yang login', (tester) async {
      await open(tester);
      expect(find.text('Hubungi Kami'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'budi@mail.com'), findsOneWidget);
    });

    testWidgets('kategori bawaan adalah yang pertama', (tester) async {
      await open(tester);
      expect(find.text('Pengelolaan Keuangan'), findsOneWidget);
    });

    testWidgets('deskripsi kosong -> pesan dari service', (tester) async {
      support.error = const AppException(
        'Nama, email, dan deskripsi harus diisi',
      );
      await open(tester);
      await tester.tap(find.text('Kirim Pesan'));
      await tester.pump();
      await tester.pump();

      expect(
        find.text('Nama, email, dan deskripsi harus diisi'),
        findsOneWidget,
      );
      expect(support.sent, isNull);
    });

    testWidgets('berhasil -> data terkirim dan halaman ditutup', (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(find.byType(TextField).at(0), 'Budi');
      await tester.enterText(find.byType(TextField).at(2), 'Aplikasi macet');
      await tester.tap(find.text('Kirim Pesan'));
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      expect(support.sent!['nama'], 'Budi');
      expect(support.sent!['email'], 'budi@mail.com');
      expect(support.sent!['kategori'], 'Pengelolaan Keuangan');
      expect(support.sent!['deskripsi'], 'Aplikasi macet');
      expect(find.text('asal'), findsOneWidget);
    });
  });

  group('BantuanPage', () {
    testWidgets('menampilkan kategori bantuan dan kartu Hubungi Kami', (
      tester,
    ) async {
      tall(tester);
      await tester.pumpWidget(const MaterialApp(home: BantuanPage()));

      expect(find.text('Bantuan'), findsOneWidget);
      expect(find.text('Pengelolaan Keuangan'), findsOneWidget);
      expect(find.text('Budget dan Target Tabungan'), findsOneWidget);
      expect(find.text('Analisis Keuangan'), findsOneWidget);
      expect(find.text('Masalah Akun'), findsOneWidget);
      expect(find.text('Hubungi Kami'), findsOneWidget);
    });

    testWidgets('kategori bisa dibuka lalu pertanyaan menampilkan jawaban', (
      tester,
    ) async {
      tall(tester);
      await tester.pumpWidget(const MaterialApp(home: BantuanPage()));

      expect(find.text('Bagaimana cara mengganti password?'), findsNothing);
      await tester.tap(find.text('Masalah Akun'));
      await tester.pumpAndSettle();
      expect(find.text('Bagaimana cara mengganti password?'), findsOneWidget);

      await tester.tap(find.text('Bagaimana cara mengganti password?'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Masukkan password lama'), findsOneWidget);
    });
  });

  group('TentangAplikasiPage', () {
    testWidgets('menampilkan nama, versi, dan fitur utama', (tester) async {
      tall(tester);
      await tester.pumpWidget(const MaterialApp(home: TentangAplikasiPage()));

      expect(find.text('Tentang Aplikasi'), findsOneWidget);
      expect(find.text('FinMate'), findsOneWidget);
      expect(find.textContaining('Versi'), findsOneWidget);
      expect(find.text('Fitur Utama'), findsOneWidget);
      expect(find.text('Target tabungan & progresnya'), findsOneWidget);
    });
  });
}
