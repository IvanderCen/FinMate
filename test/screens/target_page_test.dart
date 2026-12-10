import 'package:finmate/screens/target_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';
import '../helpers/env.dart';
import '../helpers/pump.dart';

void main() {
  setUpAll(disableFontDownloads);

  Future<void> open(WidgetTester tester, TestEnv env) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: TargetPage(service: env.savings))),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('tanpa target: tampil ajakan membuat target', (tester) async {
    await open(tester, TestEnv());
    expect(find.text('Wujudkan impianmu satu per satu!'), findsOneWidget);
  });

  testWidgets('dengan target: judul dan total tabungan tampil', (tester) async {
    final env = TestEnv(
      initialBalance: 1000000,
      goals: [goal(title: 'Beli Laptop', target: 5000000, current: 300000)],
    );
    await open(tester, env);

    expect(find.text('Beli Laptop'), findsWidgets);
    expect(find.text('Total Tabungan Terkumpul'), findsOneWidget);
    expect(find.textContaining('300.000'), findsWidgets);
  });
}
