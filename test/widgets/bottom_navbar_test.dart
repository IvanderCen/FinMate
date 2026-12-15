import 'package:finmate/widgets/bottom_navbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget app({
  int selected = 0,
  ValueChanged<int>? onItem,
  VoidCallback? onAdd,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: BottomNavbar(
          selectedIndex: selected,
          onItemTapped: onItem ?? (_) {},
          onAddTapped: onAdd ?? () {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('memiliki 4 menu dan tombol tambah', (tester) async {
    await tester.pumpWidget(app());
    expect(find.byType(InkWell), findsNWidgets(4));
    expect(find.byIcon(Icons.add), findsOneWidget);
  });

  testWidgets('menu dipetakan ke indeks 0, 1, 3, 4 (2 dipakai tombol tambah)',
      (tester) async {
    final tapped = <int>[];
    await tester.pumpWidget(app(onItem: tapped.add));

    final items = find.byType(InkWell);
    for (var i = 0; i < 4; i++) {
      await tester.tap(items.at(i));
    }
    expect(tapped, [0, 1, 3, 4]);
  });

  testWidgets('tombol tambah memanggil onAddTapped, bukan onItemTapped',
      (tester) async {
    var adds = 0;
    final items = <int>[];
    await tester.pumpWidget(app(onAdd: () => adds++, onItem: items.add));

    await tester.tap(find.byIcon(Icons.add));
    expect(adds, 1);
    expect(items, isEmpty);
  });

  testWidgets('hanya menu terpilih yang berwarna aktif', (tester) async {
    await tester.pumpWidget(app(selected: 1));

    final filters = tester
        .widgetList<ColorFiltered>(find.byType(ColorFiltered))
        .map((w) => w.colorFilter)
        .toList();

    const active = ColorFilter.mode(BottomNavbar.activeColor, BlendMode.srcIn);
    const inactive =
        ColorFilter.mode(BottomNavbar.inactiveColor, BlendMode.srcIn);

    expect(filters, [inactive, active, inactive, inactive]);
  });

  testWidgets('tinggi total = tinggi bar + tonjolan tombol', (tester) async {
    await tester.pumpWidget(app());
    expect(
      tester.getSize(find.byType(BottomNavbar)).height,
      BottomNavbar.navHeight + BottomNavbar.fabOverflow,
    );
  });
}
