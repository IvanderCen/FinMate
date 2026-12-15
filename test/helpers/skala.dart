import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Meniru pengaturan "ukuran font terbesar" di HP pada layar sempit.
void layarSempit(
  WidgetTester tester, {
  double lebar = 360,
  double tinggi = 2400,
}) {
  tester.view.physicalSize = Size(lebar, tinggi);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Membungkus [home] dengan skala teks [skala] (2.0 = font terbesar).
Widget appSkala(Widget home, {double skala = 2.0}) {
  return MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(skala)),
      child: child!,
    ),
    home: home,
  );
}
