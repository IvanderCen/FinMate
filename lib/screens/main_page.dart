import 'package:flutter/material.dart';

import '../services/category_service.dart';
import '../widgets/bottom_navbar.dart';
import 'analisis_page.dart';
import 'home_page.dart';
import 'riwayat_transaksi.dart';
import 'target_page.dart';
import 'tambah_transaksi.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    // Siapkan kategori bawaan untuk user baru (dilewati bila sudah ada).
    CategoryService().ensureDefaultCategories().catchError((Object e) {
      debugPrint('Gagal menyiapkan kategori: $e');
    });
  }

  void _handleNavigation(int index) {
    // Indeks 2 adalah tombol tambah, ditangani terpisah oleh onAddTapped.
    if (index == 2) return;
    setState(() => _selectedIndex = index);
  }

  void _handleAddTransaction() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const TambahTransaksi()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomePage(
            onSeeAllTransactions: () => _handleNavigation(1),
            onSeeAllTargets: () => _handleNavigation(4),
            onOpenBudget: () => _handleNavigation(3),
          ),
          const RiwayatTransaksi(),
          const SizedBox.shrink(), // slot tombol tambah (indeks 2)
          const AnalisisPage(),
          const TargetPage(),
        ],
      ),
      bottomNavigationBar: BottomNavbar(
        selectedIndex: _selectedIndex,
        onItemTapped: _handleNavigation,
        onAddTapped: _handleAddTransaction,
      ),
    );
  }
}
