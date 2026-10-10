import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BottomNavbar extends StatelessWidget{
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;

  BottomNavbar({
    required this.selectedIndex,
    required this.onItemTapped,
    super.key,
  });
  
  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      selectedItemColor: Color(0xFF0B6B59),
      selectedLabelStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold),
      unselectedLabelStyle: GoogleFonts.inter(fontSize: 12),
      currentIndex: selectedIndex,
      onTap: onItemTapped,
      items: [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_filled),
          label: 'Beranda',
        ),
        // BottomNavigationBarItem(
        //   icon: Icon(Icons.receipt_long_outlined),
        //   label: 'Transaksi',
        // ),
        // BottomNavigationBarItem(
        //   icon: Icon(Icons.account_balance_wallet_outlined),
        //   label: 'Budget',
        // ),
        // BottomNavigationBarItem(
        //   icon: Icon(Icons.track_changes),
        //   label: 'Target',
        // ),
        BottomNavigationBarItem(
          icon: Icon(Icons.account_box_outlined),
          label: 'Profil',
        ),
      ],
    );   
  }

}