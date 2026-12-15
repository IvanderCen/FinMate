import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Panggil di `setUpAll` pada file widget test yang memakai GoogleFonts,
/// supaya test tidak mencoba mengunduh font dari internet.
void disableFontDownloads() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
}

/// Membungkus [child] dengan MaterialApp + Scaffold.
Widget host(Widget child) {
  return MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );
}
