import 'package:finmate/widgets/form_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  group('KolomInput', () {
    testWidgets('menampilkan label, hint, dan ikon', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);

      await tester.pumpWidget(
        host(
          KolomInput(
            label: 'Email',
            hint: 'Masukkan email',
            ikon: Icons.email_outlined,
            controller: c,
          ),
        ),
      );

      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Masukkan email'), findsOneWidget);
      expect(find.byIcon(Icons.email_outlined), findsOneWidget);
    });

    testWidgets('teks yang diketik masuk ke controller', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);

      await tester.pumpWidget(
        host(
          KolomInput(
            label: 'Nama',
            hint: 'Nama lengkap',
            ikon: Icons.person_outline,
            controller: c,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Budi');
      expect(c.text, 'Budi');
    });

    testWidgets('kolom biasa tidak punya tombol lihat password', (
      tester,
    ) async {
      final c = TextEditingController();
      addTearDown(c.dispose);

      await tester.pumpWidget(
        host(
          KolomInput(
            label: 'Email',
            hint: 'x',
            ikon: Icons.email_outlined,
            controller: c,
          ),
        ),
      );

      expect(find.byIcon(Icons.visibility_outlined), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isFalse,
      );
    });

    testWidgets('kolom password tersembunyi lalu bisa ditampilkan', (
      tester,
    ) async {
      final c = TextEditingController();
      addTearDown(c.dispose);

      await tester.pumpWidget(
        host(
          KolomInput(
            label: 'Password',
            hint: 'x',
            ikon: Icons.lock_outline,
            controller: c,
            password: true,
          ),
        ),
      );

      TextField field() => tester.widget<TextField>(find.byType(TextField));
      expect(field().obscureText, isTrue);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();
      expect(field().obscureText, isFalse);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();
      expect(field().obscureText, isTrue);
    });

    testWidgets('tipe keyboard diteruskan', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);

      await tester.pumpWidget(
        host(
          KolomInput(
            label: 'Email',
            hint: 'x',
            ikon: Icons.email_outlined,
            controller: c,
            tipe: TextInputType.emailAddress,
          ),
        ),
      );

      expect(
        tester.widget<TextField>(find.byType(TextField)).keyboardType,
        TextInputType.emailAddress,
      );
    });
  });

  group('TombolUtama', () {
    testWidgets('menampilkan teks dan memanggil onPressed', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        host(TombolUtama(teks: 'Masuk', onPressed: () => taps++)),
      );

      expect(find.text('Masuk'), findsOneWidget);
      await tester.tap(find.byType(ElevatedButton));
      expect(taps, 1);
    });

    testWidgets('lebar penuh dengan tinggi 46', (tester) async {
      await tester.pumpWidget(
        host(
          SizedBox(
            width: 300,
            child: TombolUtama(teks: 'Masuk', onPressed: () {}),
          ),
        ),
      );
      final size = tester.getSize(find.byType(TombolUtama));
      expect(size.width, 300);
      expect(size.height, 46);
    });
  });

  group('appBarKembali', () {
    testWidgets('menampilkan judul dan tombol kembali menutup halaman', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (ctx) => Scaffold(
                        appBar: appBarKembali(ctx, 'Lupa Password'),
                        body: const Text('halaman kedua'),
                      ),
                    ),
                  ),
                  child: const Text('buka'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      expect(find.text('Lupa Password'), findsOneWidget);
      expect(find.text('halaman kedua'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();
      expect(find.text('halaman kedua'), findsNothing);
      expect(find.text('buka'), findsOneWidget);
    });
  });

  test('authStyle memakai ukuran, bobot, dan warna yang diminta', () {
    final style = authStyle(
      size: 18,
      weight: FontWeight.w700,
      color: Colors.red,
    );
    expect(style.fontSize, 18);
    expect(style.fontWeight, FontWeight.w700);
    expect(style.color, Colors.red);
  });

  test('palet warna konsisten', () {
    expect(warnaUtama, const Color(0xFF153354));
    expect(warnaJudul, warnaUtama);
  });
}
