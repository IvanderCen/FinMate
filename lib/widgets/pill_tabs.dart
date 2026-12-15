import 'package:flutter/material.dart';

/// Tab berbentuk pil yang aman untuk ukuran font terbesar.
///
/// - Tinggi mengikuti teks (minimal 48 dp) sehingga teks tidak terpotong.
/// - Bila semua tab muat, lebar diisi penuh. Bila tidak, tab bisa digeser.
/// - Setiap tab punya Semantics (tombol, status terpilih) untuk TalkBack.
class PillTabs extends StatelessWidget {
  const PillTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    required this.textStyle,
    required this.activeColor,
    required this.borderColor,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final TextStyle Function(bool isSelected) textStyle;
  final Color activeColor;
  final Color borderColor;

  static const double minTap = 48;

  static const double _padH = 8;
  static const double _margin = 3;

  // Lebar alami tiap tab (teks + padding + margin), dihitung dari skala font.
  double _lebarAlami(BuildContext context, int i) {
    final tp = TextPainter(
      text: TextSpan(text: labels[i], style: textStyle(true)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = tp.width + 2 * _padH + 2 * _margin;
    tp.dispose();
    return w < minTap ? minTap : w;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final alami = [
            for (var i = 0; i < labels.length; i++) _lebarAlami(context, i),
          ];
          final total = alami.fold<double>(0, (a, b) => a + b);
          final tersedia = constraints.maxWidth;
          // Muat: isi lebar penuh secara proporsional. Tidak muat: geser.
          final faktor = total <= tersedia ? tersedia / total : 1.0;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < labels.length; i++)
                  SizedBox(width: alami[i] * faktor, child: _tab(i)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _tab(int i) {
    final aktif = selected == i;
    return Semantics(
      button: true,
      selected: aktif,
      label: labels[i],
      onTap: () => onChanged(i),
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('tab-$i'),
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(i),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: minTap,
            minWidth: minTap,
          ),
          child: Container(
            margin: const EdgeInsets.all(_margin),
            padding: const EdgeInsets.symmetric(
              horizontal: _padH,
              vertical: 10,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: aktif ? activeColor : Colors.transparent,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              labels[i],
              softWrap: false,
              maxLines: 1,
              style: textStyle(aktif),
            ),
          ),
        ),
      ),
    );
  }
}
