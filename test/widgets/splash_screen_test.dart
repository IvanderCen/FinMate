import 'package:finmate/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  Widget app() => const MaterialApp(
    home: SplashScreen(next: Scaffold(body: Text('HALAMAN BERIKUTNYA'))),
  );

  testWidgets('menampilkan nama aplikasi, slogan, dan progress', (
    tester,
  ) async {
    await tester.pumpWidget(app());

    expect(find.text('FinMate'), findsOneWidget);
    expect(find.textContaining('Kelola Keuangan'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('HALAMAN BERIKUTNYA'), findsNothing);

    // habiskan timer animasi agar tidak ada yang tersisa
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
  });

  testWidgets('progress bertambah seiring waktu', (tester) async {
    await tester.pumpWidget(app());

    double value() => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value!;

    final start = value();
    await tester.pump(const Duration(milliseconds: 1200));
    expect(value(), greaterThan(start));

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
  });

  testWidgets('setelah ~2,4 detik pindah ke halaman berikutnya', (
    tester,
  ) async {
    await tester.pumpWidget(app());

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.text('HALAMAN BERIKUTNYA'), findsOneWidget);
    expect(find.text('FinMate'), findsNothing);
  });
}
