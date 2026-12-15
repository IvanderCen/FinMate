import 'package:finmate/widgets/money_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/keypad.dart';
import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  late TextEditingController controller;

  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  Future<void> tampil(
    WidgetTester tester, {
    bool enabled = true,
    String? zeroLabel,
    String hint = 'Ketuk untuk mengisi',
  }) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: MoneyField(
              controller: controller,
              label: 'Saldo Awal (Rp)',
              sheetTitle: 'Judul Keypad',
              icon: Icons.savings_outlined,
              enabled: enabled,
              zeroLabel: zeroLabel,
              hint: hint,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('kosong: label dan petunjuk tampil', (tester) async {
    await tampil(tester);
    expect(find.text('Saldo Awal (Rp)'), findsOneWidget);
    expect(find.text('Ketuk untuk mengisi'), findsOneWidget);
  });

  testWidgets('petunjuk bisa diganti', (tester) async {
    await tampil(tester, hint: 'Tanpa budget');
    expect(find.text('Tanpa budget'), findsOneWidget);
  });

  testWidgets('nilai di controller tampil berformat rupiah', (tester) async {
    controller.text = '1500000';
    await tampil(tester);
    expect(find.text('Rp 1.500.000'), findsOneWidget);
    expect(find.text('Ketuk untuk mengisi'), findsNothing);
  });

  testWidgets('berubah mengikuti controller yang diisi dari luar', (
    tester,
  ) async {
    await tampil(tester);
    controller.text = '250000';
    await tester.pump();
    expect(find.text('Rp 250.000'), findsOneWidget);
    controller.text = '';
    await tester.pump();
    expect(find.text('Ketuk untuk mengisi'), findsOneWidget);
  });

  testWidgets('diketuk: keypad terbuka dan hasilnya masuk ke controller', (
    tester,
  ) async {
    await tampil(tester);
    await tester.tap(find.byType(MoneyField));
    await tester.pumpAndSettle();
    expect(find.text('Judul Keypad'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('kunci-8')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('kunci-000')));
    await tester.pump();
    await tester.tap(find.text('Simpan Nominal'));
    await tester.pumpAndSettle();

    expect(controller.text, '8000');
    expect(find.text('Rp 8.000'), findsOneWidget);
  });

  testWidgets('keypad memuat nilai yang sudah ada', (tester) async {
    controller.text = '40000';
    await tampil(tester);
    await tester.tap(find.byType(MoneyField));
    await tester.pumpAndSettle();
    expect(find.text('Rp 40.000'), findsWidgets);
  });

  testWidgets('menutup keypad tanpa simpan tidak mengubah nilai', (
    tester,
  ) async {
    controller.text = '40000';
    await tampil(tester);
    await tester.tap(find.byType(MoneyField));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('kunci-9')));
    await tester.pump();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(controller.text, '40000');
  });

  testWidgets('zeroLabel memungkinkan nilai dikembalikan ke 0', (tester) async {
    controller.text = '40000';
    await tampil(tester, zeroLabel: 'Setel ke Rp 0');
    await tester.tap(find.byType(MoneyField));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('kunci-hapus')));
    await tester.pump();
    await tester.tap(find.text('Setel ke Rp 0'));
    await tester.pumpAndSettle();
    expect(controller.text, '0');
    expect(find.text('Ketuk untuk mengisi'), findsOneWidget);
  });

  testWidgets('dinonaktifkan: ketukan tidak membuka keypad', (tester) async {
    await tampil(tester, enabled: false);
    await tester.tap(find.byType(MoneyField));
    await tester.pumpAndSettle();
    expect(find.text('Judul Keypad'), findsNothing);
  });

  testWidgets('label pembaca layar menyebut nominal', (tester) async {
    final semantik = tester.ensureSemantics();
    controller.text = '75000';
    await tampil(tester);
    expect(
      find.bySemanticsLabel('Saldo Awal (Rp), Rp 75.000, ketuk untuk mengubah'),
      findsOneWidget,
    );
    semantik.dispose();
  });

  testWidgets('helper isiLewatKeypad mengisi angka apa pun', (tester) async {
    await tampil(tester);
    await isiLewatKeypad(tester, find.byType(MoneyField), 1234567);
    expect(controller.text, '1234567');
  });
}
