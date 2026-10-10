import 'package:finmate/bottom_navbar.dart';
import 'package:finmate/home.dart';
import 'package:flutter/material.dart';
import 'package:finmate/Profil.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MainPageState();
}

class _MainPageState extends State<MyApp> {
  int _selectedindex = 0;

  final List<Widget> _pages = const [
    Home(),
    ProfileScreen(),
  ];
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: IndexedStack(
          index: _selectedindex,
          children: _pages,
        ),
        bottomNavigationBar: BottomNavbar(
          selectedIndex: _selectedindex,
          onItemTapped: (index) {
            setState(() {
              _selectedindex = index;
            });
          },
        ),
      ),
      );
  }
}