import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mengisi nominal lewat keypad: ketuk [field], kosongkan isi lama, ketik tiap
/// digit, lalu simpan.
Future<void> isiLewatKeypad(
  WidgetTester tester,
  Finder field,
  int nominal,
) async {
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.longPress(find.byKey(const ValueKey('kunci-hapus')));
  await tester.pump();
  for (final digit in nominal.toString().split('')) {
    await tester.tap(find.byKey(ValueKey('kunci-$digit')));
    await tester.pump();
  }
  await tester.tap(find.text('Simpan Nominal'));
  await tester.pumpAndSettle();
}
