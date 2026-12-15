import 'package:finmate/widgets/money_keypad_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  int? hasil;
  var selesai = false;

  setUp(() {
    hasil = null;
    selesai = false;
  });

  void ukuranLayar(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> buka(
    WidgetTester tester, {
    int initial = 0,
    String? zeroLabel,
  }) async {
    ukuranLayar(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  hasil = await showMoneyKeypad(
                    context,
                    initial: initial,
                    title: 'Nominal Uji',
                    zeroLabel: zeroLabel,
                  );
                  selesai = true;
                },
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
  }

  // Membuka lembar langsung (tanpa modal) untuk menguji batas digit.
  Future<void> bukaLangsung(WidgetTester tester, {int maxDigits = 12}) async {
    ukuranLayar(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MoneyKeypadSheet(maxDigits: maxDigits)),
      ),
    );
  }

  Future<void> ketik(WidgetTester tester, List<String> kunci) async {
    for (final k in kunci) {
      await tester.tap(find.byKey(ValueKey('kunci-$k')));
      await tester.pump();
    }
  }

  testWidgets('tampilan awal kosong dan tombol simpan mati', (tester) async {
    await buka(tester);
    expect(find.text('Nominal Uji'), findsOneWidget);
    expect(find.text('Rp 0'), findsOneWidget);
    expect(find.text('Masukkan nominal'), findsOneWidget);
    expect(find.text('Ketik nominal dengan tombol di bawah'), findsOneWidget);
    final tombol = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Masukkan nominal'),
    );
    expect(tombol.onPressed, isNull);
  });

  testWidgets('nilai awal ditampilkan berformat', (tester) async {
    await buka(tester, initial: 25000);
    expect(find.text('Rp 25.000'), findsOneWidget);
    expect(find.text('Dua puluh lima ribu rupiah'), findsOneWidget);
    expect(find.text('Simpan Nominal'), findsOneWidget);
  });

  testWidgets('mengetik angka memformat titik dan terbilang langsung', (
    tester,
  ) async {
    await buka(tester);
    await ketik(tester, ['5']);
    expect(find.text('Rp 5'), findsOneWidget);
    await ketik(tester, ['0', '000']);
    expect(find.text('Rp 50.000'), findsOneWidget);
    expect(find.text('Lima puluh ribu rupiah'), findsOneWidget);
    await ketik(tester, ['000']);
    expect(find.text('Rp 50.000.000'), findsOneWidget);
    expect(find.text('Lima puluh juta rupiah'), findsOneWidget);
  });

  testWidgets('angka nol di depan diabaikan', (tester) async {
    await buka(tester);
    await ketik(tester, ['0', '000', '0']);
    expect(find.text('Rp 0'), findsOneWidget);
    await ketik(tester, ['7', '0']);
    expect(find.text('Rp 70'), findsOneWidget);
  });

  testWidgets('hapus menghapus satu digit dan aman saat kosong', (
    tester,
  ) async {
    await buka(tester);
    await ketik(tester, ['hapus']);
    expect(find.text('Rp 0'), findsOneWidget);
    await ketik(tester, ['1', '2', '3']);
    expect(find.text('Rp 123'), findsOneWidget);
    await ketik(tester, ['hapus']);
    expect(find.text('Rp 12'), findsOneWidget);
  });

  testWidgets('tekan lama hapus mengosongkan semua', (tester) async {
    await buka(tester);
    await ketik(tester, ['9', '000']);
    expect(find.text('Rp 9.000'), findsOneWidget);
    await tester.longPress(find.byKey(const ValueKey('kunci-hapus')));
    await tester.pump();
    expect(find.text('Rp 0'), findsOneWidget);
  });

  testWidgets('batas digit menolak angka berlebih', (tester) async {
    await bukaLangsung(tester, maxDigits: 3);
    await ketik(tester, ['1', '2', '3', '4']);
    expect(find.text('Rp 123'), findsOneWidget);
    await ketik(tester, ['hapus', 'hapus']);
    await ketik(tester, ['000']);
    // 1000 punya 4 digit, jadi ditolak.
    expect(find.text('Rp 1'), findsOneWidget);
  });

  testWidgets('tombol tambah cepat menjumlah nominal', (tester) async {
    await buka(tester);
    await tester.tap(find.byKey(const ValueKey('tambah-50000')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('tambah-50000')));
    await tester.pump();
    expect(find.text('Rp 100.000'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tambah-10000')));
    await tester.pump();
    expect(find.text('Rp 110.000'), findsOneWidget);
  });

  testWidgets('tambah cepat yang melebihi batas digit ditolak', (tester) async {
    await bukaLangsung(tester, maxDigits: 5);
    await tester.tap(find.byKey(const ValueKey('tambah-100000')));
    await tester.pump();
    expect(find.text('Rp 0'), findsOneWidget);
  });

  testWidgets('simpan mengembalikan nominal', (tester) async {
    await buka(tester);
    await ketik(tester, ['7', '5', '000']);
    await tester.tap(find.text('Simpan Nominal'));
    await tester.pumpAndSettle();
    expect(selesai, isTrue);
    expect(hasil, 75000);
  });

  testWidgets('zeroLabel membuat nominal 0 bisa disimpan', (tester) async {
    await buka(tester, initial: 5000, zeroLabel: 'Tanpa budget');
    await tester.longPress(find.byKey(const ValueKey('kunci-hapus')));
    await tester.pump();

    expect(find.text('Rp 0'), findsOneWidget);
    expect(find.text('Tanpa budget'), findsOneWidget);
    final tombol = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Tanpa budget'),
    );
    expect(tombol.onPressed, isNotNull);

    await tester.tap(find.text('Tanpa budget'));
    await tester.pumpAndSettle();
    expect(hasil, 0);
  });

  testWidgets('menutup lembar tanpa simpan mengembalikan null', (tester) async {
    await buka(tester);
    await ketik(tester, ['9']);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(selesai, isTrue);
    expect(hasil, isNull);
  });

  testWidgets('tombol punya label pembaca layar dan area sentuh cukup besar', (
    tester,
  ) async {
    final semantik = tester.ensureSemantics();
    await buka(tester);
    expect(find.bySemanticsLabel('Hapus'), findsOneWidget);
    expect(find.bySemanticsLabel('Tiga nol'), findsOneWidget);
    for (final k in ['1', '5', '0', '000', 'hapus']) {
      final ukuran = tester.getSize(find.byKey(ValueKey('kunci-$k')));
      expect(ukuran.height, greaterThanOrEqualTo(48), reason: 'tinggi $k');
      expect(ukuran.width, greaterThanOrEqualTo(48), reason: 'lebar $k');
    }
    semantik.dispose();
  });
}
