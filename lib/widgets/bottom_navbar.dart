import 'package:flutter/material.dart';

class BottomNavbar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;
  final VoidCallback onAddTapped;

  const BottomNavbar({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
    required this.onAddTapped,
  });

  static const Color activeColor = Color(0xFF153354);
  static const Color inactiveColor = Color(0xFF9E9E9E);

  static const double navHeight = 76;
  static const double fabSize = 72;
  static const double fabOverflow = 24;

  Widget _navItem({
    required String asset,
    required int index,
    required String label,
  }) {
    final bool isActive = selectedIndex == index;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: label,
        onTap: () => onItemTapped(index),
        excludeSemantics: true,
        child: InkWell(
          onTap: () => onItemTapped(index),
          child: Center(
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                isActive ? activeColor : inactiveColor,
                BlendMode.srcIn,
              ),
              child: Image.asset(
                asset,
                width: 42,
                height: 42,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: navHeight + fabOverflow,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: navHeight,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Color(0xFFEAEAEA), width: 0.5),
              ),
            ),
            child: Row(
              children: [
                _navItem(
                  asset: 'assets/images/navbar/Home.png',
                  index: 0,
                  label: 'Beranda',
                ),
                _navItem(
                  asset: 'assets/images/navbar/Riwayat.png',
                  index: 1,
                  label: 'Riwayat',
                ),
                const Expanded(child: SizedBox()),
                _navItem(
                  asset: 'assets/images/navbar/Analisis.png',
                  index: 3,
                  label: 'Analisis',
                ),
                _navItem(
                  asset: 'assets/images/navbar/Target.png',
                  index: 4,
                  label: 'Target',
                ),
              ],
            ),
          ),

          Positioned(
            top: 0,
            child: Semantics(
              button: true,
              label: 'Tambah transaksi',
              onTap: onAddTapped,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onAddTapped,
                child: Container(
                  width: fabSize,
                  height: fabSize,
                  decoration: BoxDecoration(
                    color: activeColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 32),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
