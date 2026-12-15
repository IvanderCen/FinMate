import 'dart:convert';

import 'package:finmate/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  Widget host(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('tanpa foto: tampil huruf pertama nama, huruf besar', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const UserAvatar(photoBase64: null, name: 'budi', radius: 20)),
    );
    expect(find.text('B'), findsOneWidget);
  });

  testWidgets('nama kosong: tampil F', (tester) async {
    await tester.pumpWidget(
      host(const UserAvatar(photoBase64: null, name: '  ', radius: 20)),
    );
    expect(find.text('F'), findsOneWidget);
  });

  testWidgets('foto rusak: kembali ke inisial', (tester) async {
    await tester.pumpWidget(
      host(const UserAvatar(photoBase64: '%%rusak%%', name: 'Ani', radius: 20)),
    );
    expect(find.text('A'), findsOneWidget);
  });

  testWidgets('foto valid: memakai gambar, tanpa inisial', (tester) async {
    // PNG 1x1 transparan
    const png =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';
    expect(base64Decode(png), isNotEmpty);
    await tester.pumpWidget(
      host(const UserAvatar(photoBase64: png, name: 'Ani', radius: 20)),
    );
    expect(find.text('A'), findsNothing);
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatar.backgroundImage, isA<MemoryImage>());
  });

  testWidgets('initialStyle kustom dipakai', (tester) async {
    await tester.pumpWidget(
      host(
        const UserAvatar(
          photoBase64: null,
          name: 'Ani',
          radius: 20,
          initialStyle: TextStyle(fontSize: 33),
        ),
      ),
    );
    final text = tester.widget<Text>(find.text('A'));
    expect(text.style?.fontSize, 33);
  });
}
