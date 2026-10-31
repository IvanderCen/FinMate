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

  Widget _navItem({required String asset, required int index}) {
    final bool isActive = selectedIndex == index;

    return Expanded(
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
              width: 48,
              height: 48,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEAEAEA), width: 0.5)),
      ),
      child: Row(
        children: [
          _navItem(asset: 'assets/images/navbar/Home.png', index: 0),
          _navItem(asset: 'assets/images/navbar/Riwayat.png', index: 1),

          // Tombol tambah transaksi
          Expanded(
            child: Center(
              child: GestureDetector(
                onTap: onAddTapped,
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        'assets/images/navbar/Tambah riwayat transaksi.png',
                        width: 52,
                        height: 52,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                      const Icon(Icons.add, color: Colors.white, size: 30),
                    ],
                  ),
                ),
              ),
            ),
          ),

          _navItem(asset: 'assets/images/navbar/Analisis.png', index: 3),
          _navItem(asset: 'assets/images/navbar/Target.png', index: 4),
        ],
      ),
    );
  }
}
