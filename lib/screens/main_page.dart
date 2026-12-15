import 'dart:async';

import 'package:flutter/material.dart';

import '../models/notification_model.dart';

import '../services/category_service.dart';
import '../services/local_notification_service.dart';
import '../services/reminder_service.dart';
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

class _MainPageState extends State<MainPage> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  StreamSubscription<String>? _tapSub;

  @override
  void initState() {
    super.initState();
    // Siapkan kategori bawaan untuk user baru (dilewati bila sudah ada).
    CategoryService().ensureDefaultCategories().catchError((Object e) {
      debugPrint('Gagal menyiapkan kategori: $e');
    });

    WidgetsBinding.instance.addObserver(this);
    _tapSub = LocalNotificationService.instance.taps.listen(
      _openFromNotification,
    );
    _setupReminders();
  }

  @override
  void dispose() {
    _tapSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Membuka halaman yang sesuai dengan jenis notifikasi yang diketuk.
  void _openFromNotification(String payload) {
    if (!mounted) return;

    // Tutup halaman yang sedang terbuka di atas halaman utama (misalnya
    // form tambah transaksi) sebelum pindah.
    final current = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == current);

    switch (payload) {
      case NotificationType.reminder:
        _handleAddTransaction();
        break;
      case NotificationType.budget:
        _handleNavigation(3);
        break;
      case NotificationType.goal:
        _handleNavigation(4);
        break;
    }
  }

  /// Dipanggil saat aplikasi dibuka lagi dari latar belakang.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _setupReminders();
  }

  /// Menyiapkan notifikasi HP lalu menyesuaikan jadwal pengingat harian.
  Future<void> _setupReminders() async {
    try {
      await LocalNotificationService.instance.init();

      // Aplikasi dibuka dari keadaan mati dengan mengetuk notifikasi.
      final launch = LocalNotificationService.instance.takeLaunchPayload();
      if (launch != null) _openFromNotification(launch);

      await ReminderService().sync();
    } catch (e) {
      debugPrint('Gagal menyiapkan pengingat: $e');
    }
  }

  void _handleNavigation(int index) {
    // Indeks 2 adalah tombol tambah, ditangani terpisah oleh onAddTapped.
    if (index == 2) return;
    setState(() => _selectedIndex = index);
  }

  void _handleAddTransaction() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (context) => const TambahTransaksi()));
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
