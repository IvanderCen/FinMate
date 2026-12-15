import 'package:finmate/widgets/app_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

void main() {
  test('path aset sesuai struktur folder', () {
    expect(AppAssets.logo, 'assets/images/logos/main-logo.png');
    expect(AppAssets.splashIllustration, 'assets/images/logos/logo-set.png');
  });

  testWidgets('aset tidak ditemukan -> tampil placeholder berukuran sama', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const AppImage(assetPath: 'assets/images/tidak-ada.png', size: 100)),
    );

    // beri waktu bundel aset gagal memuat lalu memanggil errorBuilder
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byIcon(Icons.image_outlined), findsOneWidget);
    expect(
      tester.getSize(
        find.descendant(
          of: find.byType(AppImage),
          matching: find.byType(Container),
        ),
      ),
      const Size(100, 100),
    );
  });

  testWidgets('ikon placeholder bisa diganti', (tester) async {
    await tester.pumpWidget(
      host(
        const AppImage(
          assetPath: 'assets/images/tidak-ada.png',
          size: 60,
          placeholderIcon: Icons.person,
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byIcon(Icons.person), findsOneWidget);
  });
}
