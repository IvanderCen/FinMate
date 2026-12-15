import 'package:finmate/widgets/status_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

/// Halaman dengan satu tombol yang membuka pop-up lewat [open].
Widget launcher(Future<void> Function(BuildContext) open) {
  return MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () => open(context),
            child: const Text('buka'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(disableFontDownloads);

  testWidgets('showSuccess: judul bawaan, pesan, dan menutup otomatis', (
    tester,
  ) async {
    await tester.pumpWidget(
      launcher((c) => StatusPopup.showSuccess(c, message: 'Data tersimpan')),
    );

    await tester.tap(find.text('buka'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Berhasil!'), findsOneWidget);
    expect(find.text('Data tersimpan'), findsOneWidget);
    expect(find.text('Oke'), findsOneWidget);

    // durasi bawaan 2 detik
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Berhasil!'), findsNothing);
  });

  testWidgets('showSuccess dengan autoClose false tetap terbuka', (
    tester,
  ) async {
    await tester.pumpWidget(
      launcher(
        (c) => StatusPopup.showSuccess(c, message: 'x', autoClose: false),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 5));

    expect(find.text('Berhasil!'), findsOneWidget);
  });

  testWidgets('tombol Oke menutup pop-up', (tester) async {
    await tester.pumpWidget(
      launcher(
        (c) => StatusPopup.showSuccess(c, message: 'x', autoClose: false),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oke'));
    await tester.pumpAndSettle();

    expect(find.text('Berhasil!'), findsNothing);
  });

  testWidgets('showError: judul bawaan dan tidak menutup otomatis', (
    tester,
  ) async {
    await tester.pumpWidget(
      launcher((c) => StatusPopup.showError(c, message: 'Saldo tidak cukup.')),
    );

    await tester.tap(find.text('buka'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 10));

    expect(find.text('Gagal!'), findsOneWidget);
    expect(find.text('Saldo tidak cukup.'), findsOneWidget);
  });

  testWidgets('judul kustom ditampilkan', (tester) async {
    await tester.pumpWidget(
      launcher((c) => StatusPopup.showError(c, title: 'Oops', message: 'm')),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    expect(find.text('Oops'), findsOneWidget);
  });

  testWidgets('menyentuh area gelap di luar kartu menutup pop-up', (
    tester,
  ) async {
    await tester.pumpWidget(
      launcher((c) => StatusPopup.showError(c, message: 'm')),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Gagal!'), findsNothing);
  });
}
