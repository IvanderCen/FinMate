import 'package:flutter/material.dart';
import 'package:finmate/bottom_navbar.dart';
import 'package:finmate/pages/home_page.dart';
import 'package:finmate/pages/login_page.dart'; // BARU
import 'package:finmate/transactions/tambah_transaksi.dart';
import 'package:finmate/transactions/riwayat_transaksi.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp( // BARU: 'const' dihapus
      debugShowCheckedModeBanner: false,
      home: const LoginPage(), // BARU: awalnya MainPage()
      routes: { // BARU
        '/home': (context) => const MainPage(),
      },
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [HomePage(), RiwayatTransaksi()];

  void _handleNavigation(int index) {
    if (index == 0 || index == 1) {
      setState(() {
        _selectedIndex = index;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Halaman ini sedang dalam pengembangan.')),
      );
    }
  }

  void _handleAddTransaction() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (context) => const TambahTransaksi()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: BottomNavbar(
        selectedIndex: _selectedIndex,
        onItemTapped: _handleNavigation,
        onAddTapped: _handleAddTransaction,
      ),
    );
  }
}