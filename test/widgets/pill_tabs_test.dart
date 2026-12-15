import 'dart:ui' show SemanticsAction;

import 'package:finmate/widgets/pill_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump.dart';
import '../helpers/skala.dart';

void main() {
  setUpAll(disableFontDownloads);

  const labels = ['Rangkuman', 'Budget', 'Need vs Wants'];

  Widget tabs({int selected = 0, ValueChanged<int>? onChanged}) => PillTabs(
    labels: labels,
    selected: selected,
    onChanged: onChanged ?? (_) {},
    activeColor: Colors.blue,
    borderColor: Colors.blue,
    textStyle: (aktif) =>
        TextStyle(fontSize: 12, color: aktif ? Colors.white : Colors.blue),
  );

  testWidgets('menampilkan semua label', (tester) async {
    layarSempit(tester);
    await tester.pumpWidget(appSkala(Scaffold(body: tabs()), skala: 1));
    for (final l in labels) {
      expect(find.text(l), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('mengetuk tab memanggil onChanged dengan indeks', (tester) async {
    layarSempit(tester);
    final dipilih = <int>[];
    await tester.pumpWidget(
      appSkala(Scaffold(body: tabs(onChanged: dipilih.add)), skala: 1),
    );
    await tester.tap(find.text('Budget'));
    await tester.ensureVisible(find.byKey(const ValueKey('tab-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Need vs Wants'));
    expect(dipilih, [1, 2]);
  });

  testWidgets('semua tab muat: lebar penuh dan tidak perlu digeser', (
    tester,
  ) async {
    layarSempit(tester, lebar: 800);
    await tester.pumpWidget(appSkala(Scaffold(body: tabs()), skala: 1));
    var total = 0.0;
    for (var i = 0; i < 3; i++) {
      total += tester.getSize(find.byKey(ValueKey('tab-$i'))).width;
    }
    expect(total, closeTo(800 - 2, 2));
    final gulir = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(gulir.position.maxScrollExtent, 0);
  });

  testWidgets('font terbesar: teks utuh, tidak overflow, tab bisa digeser', (
    tester,
  ) async {
    layarSempit(tester);
    await tester.pumpWidget(appSkala(Scaffold(body: tabs())));
    expect(tester.takeException(), isNull);

    final gulir = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(gulir.position.maxScrollExtent, greaterThan(0));

    final terakhir = find.byKey(const ValueKey('tab-2'));
    await tester.ensureVisible(terakhir);
    await tester.pumpAndSettle();
    expect(find.text('Need vs Wants'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'font terbesar: tab terakhir tetap bisa dipilih setelah digeser',
    (tester) async {
      layarSempit(tester);
      final dipilih = <int>[];
      await tester.pumpWidget(
        appSkala(Scaffold(body: tabs(onChanged: dipilih.add))),
      );
      await tester.ensureVisible(find.byKey(const ValueKey('tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Need vs Wants'));
      expect(dipilih, [2]);
    },
  );

  testWidgets('tinggi tab minimal 48 dp pada font normal', (tester) async {
    layarSempit(tester);
    await tester.pumpWidget(appSkala(Scaffold(body: tabs()), skala: 1));
    for (var i = 0; i < 3; i++) {
      final ukuran = tester.getSize(find.byKey(ValueKey('tab-$i')));
      expect(ukuran.height, greaterThanOrEqualTo(48), reason: 'tab $i');
    }
  });

  testWidgets('tab punya label dan aksi ketuk untuk pembaca layar', (
    tester,
  ) async {
    final semantik = tester.ensureSemantics();
    layarSempit(tester, lebar: 800);
    await tester.pumpWidget(
      appSkala(Scaffold(body: tabs(selected: 1)), skala: 1),
    );
    final data = tester
        .getSemantics(find.bySemanticsLabel('Budget'))
        .getSemanticsData();
    expect(data.label, 'Budget');
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    semantik.dispose();
  });

  testWidgets('memenuhi pedoman area sentuh dan label', (tester) async {
    final semantik = tester.ensureSemantics();
    layarSempit(tester, lebar: 800);
    await tester.pumpWidget(appSkala(Scaffold(body: tabs()), skala: 1));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantik.dispose();
  });
}
