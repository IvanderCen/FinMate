import 'package:flutter/material.dart';

import '../services/category_service.dart';
import '../widgets/bottom_navbar.dart';
import 'home_page.dart';
import 'riwayat_transaksi.dart';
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
    if (index == 0 || index == 1) {
      setState(() => _selectedIndex = index);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Halaman ini sedang dalam pengembangan.')),
      );
    }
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
          HomePage(onSeeAllTransactions: () => _handleNavigation(1)),
          const RiwayatTransaksi(),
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
