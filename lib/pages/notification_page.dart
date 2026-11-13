
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color notificationNavy = Color(0xFF153354);
const Color notificationBlue = Color(0xFF4F8BFF);

class NotificationItem {
  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final String time;
  final bool unread;

  const NotificationItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    required this.time,
    required this.unread,
  });
}

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  static const String _readStorageKey =
      'finmate_notifications_all_read';

  bool _allRead = false;
  bool _isLoading = true;

  final List<NotificationItem> todayNotifications = [
    const NotificationItem(
      icon: Icons.account_balance_wallet,
      color: Colors.green,
      title: 'Pemasukan Berhasil',
      description: 'Kamu menerima pemasukan sebesar Rp150.000.',
      time: '08:30',
      unread: true,
    ),
    const NotificationItem(
      icon: Icons.warning_amber_rounded,
      color: Colors.orange,
      title: 'Peringatan Anggaran',
      description:
      'Pengeluaran kategori Makan sudah mencapai 85% dari anggaran.',
      time: '09:15',
      unread: true,
    ),
  ];

  final List<NotificationItem> yesterdayNotifications = [
    const NotificationItem(
      icon: Icons.flag_outlined,
      color: notificationBlue,
      title: 'Progress Target Tabungan',
      description:
      'Target Laptop ROG kamu sudah mencapai 50%. Terus semangat!',
      time: '14:20',
      unread: false,
    ),
    const NotificationItem(
      icon: Icons.receipt_long,
      color: Colors.purple,
      title: 'Transaksi Tercatat',
      description:
      'Transaksi pengeluaran sebesar Rp20.000 berhasil dicatat.',
      time: '11:00',
      unread: false,
    ),
  ];

  final List<NotificationItem> olderNotifications = [
    const NotificationItem(
      icon: Icons.savings_outlined,
      color: Colors.teal,
      title: 'Pengingat Menabung',
      description:
      'Jangan lupa sisihkan uang untuk mencapai target tabunganmu.',
      time: 'Kemarin',
      unread: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadReadStatus();
  }

  Future<void> _loadReadStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedStatus = prefs.getBool(_readStorageKey) ?? false;

      if (!mounted) return;

      setState(() {
        _allRead = savedStatus;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setBool(_readStorageKey, true);

      if (!mounted) return;

      setState(() {
        _allRead = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua notifikasi sudah dibaca.'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Status notifikasi gagal disimpan.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: _isLoading
                      ? const Center(
                    child: CircularProgressIndicator(
                      color: notificationBlue,
                    ),
                  )
                      : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _buildDateTitle('Hari Ini'),
                      ...todayNotifications.map(_buildNotification),
                      const SizedBox(height: 20),

                      _buildDateTitle('Kemarin'),
                      ...yesterdayNotifications.map(
                        _buildNotification,
                      ),
                      const SizedBox(height: 20),

                      _buildDateTitle('Sebelumnya'),
                      ...olderNotifications.map(
                        _buildNotification,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 16,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back,
              color: notificationNavy,
            ),
          ),
          const Expanded(
            child: Text(
              'Riwayat Notifikasi',
              style: TextStyle(
                color: notificationNavy,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: _isLoading || _allRead
                ? null
                : _markAllAsRead,
            child: Text(
              _allRead ? 'Sudah dibaca' : 'Baca semua',
              style: const TextStyle(
                color: notificationBlue,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: notificationNavy,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildNotification(NotificationItem notification) {
    final bool unread = notification.unread && !_allRead;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: unread ? const Color(0xFFEEF4FF) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: unread
              ? const Color(0xFFDCE8FF)
              : const Color(0xFFF0F0F0),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: notification.color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              notification.icon,
              color: notification.color,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        notification.title,
                        style: const TextStyle(
                          color: notificationNavy,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (unread)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: notificationBlue,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  notification.description,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  notification.time,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
   }
}
