import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/notification_model.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/notification_settings_service.dart';
import '../services/reminder_service.dart';
import '../widgets/status_popup.dart';
import 'notification_settings_page.dart';

const Color notificationNavy = Color(0xFF153354);
const Color notificationBlue = Color(0xFF4F8BFF);

/// Model tampilan satu kartu notifikasi.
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
  const NotificationPage({
    super.key,
    this.service,
    this.auth,
    this.settingsService,
    this.reminder,
  });

  /// Opsional, untuk pengujian. Bila null dipakai implementasi sungguhan.
  final NotificationService? service;
  final AuthService? auth;
  final NotificationSettingsService? settingsService;
  final ReminderService? reminder;

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  late final NotificationService _service =
      widget.service ?? NotificationService();
  StreamSubscription<List<NotificationModel>>? _sub;

  List<NotificationModel> _items = [];
  DateTime? _lastReadAt; // semua notifikasi sebelum waktu ini dianggap dibaca
  bool _isLoading = true;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  String get _readKey =>
      'finmate_notif_last_read_${(widget.auth ?? AuthService()).uid}';

  @override
  void initState() {
    super.initState();
    _loadLastRead();
    _sub = _service.watchNotifications().listen(
      (data) {
        if (!mounted) return;
        setState(() {
          _items = data;
          _isLoading = false;
        });
      },
      onError: (Object e) {
        debugPrint('Gagal memuat notifikasi: $e');
        if (!mounted) return;
        setState(() => _isLoading = false);
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _loadLastRead() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final millis = prefs.getInt(_readKey);
      if (!mounted) return;
      setState(() {
        _lastReadAt = millis == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(millis);
      });
    } catch (e) {
      debugPrint('Gagal membaca status notifikasi: $e');
    }
  }

  bool _isUnread(NotificationModel n) =>
      _lastReadAt == null || n.date.isAfter(_lastReadAt!);

  bool get _allRead => !_items.any(_isUnread);

  Future<void> _markAllAsRead() async {
    final now = DateTime.now();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_readKey, now.millisecondsSinceEpoch);

      if (!mounted) return;
      setState(() => _lastReadAt = now);

      await StatusPopup.showSuccess(
        context,
        title: 'Semua Dibaca!',
        message: 'Semua notifikasi sudah ditandai sebagai dibaca.',
      );
    } catch (e) {
      debugPrint('Gagal menyimpan status notifikasi: $e');
      if (!mounted) return;
      await StatusPopup.showError(
        context,
        title: 'Gagal Memperbarui',
        message: 'Status notifikasi gagal disimpan.',
      );
    }
  }

  int _daysAgo(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.difference(DateTime(d.year, d.month, d.day)).inDays;
  }

  String _timeLabel(DateTime d) {
    if (_daysAgo(d) <= 1) {
      return '${d.hour.toString().padLeft(2, '0')}:'
          '${d.minute.toString().padLeft(2, '0')}';
    }
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  NotificationItem _toItem(NotificationModel n) {
    IconData icon;
    Color color;
    switch (n.type) {
      case NotificationType.budget:
        icon = Icons.warning_amber_rounded;
        color = Colors.orange;
        break;
      case NotificationType.goal:
        icon = Icons.flag_outlined;
        color = notificationBlue;
        break;
      case NotificationType.reminder:
        icon = Icons.edit_note;
        color = Colors.teal;
        break;
      default:
        icon = Icons.notifications_none;
        color = Colors.grey;
    }

    return NotificationItem(
      icon: icon,
      color: color,
      title: n.title,
      description: n.message,
      time: _timeLabel(n.date),
      unread: _isUnread(n),
    );
  }

  List<Widget> _section(String title, List<NotificationModel> list) {
    if (list.isEmpty) return const [];
    return [
      _buildDateTitle(title),
      ...list.map((n) => _buildNotification(_toItem(n))),
      const SizedBox(height: 20),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final today = _items.where((n) => _daysAgo(n.date) <= 0).toList();
    final yesterday = _items.where((n) => _daysAgo(n.date) == 1).toList();
    final older = _items.where((n) => _daysAgo(n.date) >= 2).toList();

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
                      : _items.isEmpty
                      ? _buildEmptyState()
                      : ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            ..._section('Hari Ini', today),
                            ..._section('Kemarin', yesterday),
                            ..._section('Sebelumnya', older),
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

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_none, size: 56, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'Belum ada notifikasi',
              style: TextStyle(
                color: notificationNavy,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Peringatan anggaran, progres target tabungan, dan pengingat mencatat transaksi akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: notificationNavy),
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
          IconButton(
            tooltip: 'Pengaturan notifikasi',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => NotificationSettingsPage(
                    service: widget.settingsService,
                    auth: widget.auth,
                    reminder: widget.reminder,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.settings_outlined, color: notificationNavy),
          ),
          TextButton(
            onPressed: _isLoading || _allRead ? null : _markAllAsRead,
            child: Text(
              _allRead ? 'Sudah dibaca' : 'Baca semua',
              style: const TextStyle(color: notificationBlue, fontSize: 12),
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
    final bool unread = notification.unread;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: unread ? const Color(0xFFEEF4FF) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: unread ? const Color(0xFFDCE8FF) : const Color(0xFFF0F0F0),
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
            child: Icon(notification.icon, color: notification.color, size: 23),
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
                  style: const TextStyle(color: Colors.grey, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
