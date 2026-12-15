import 'package:flutter/material.dart';

import '../models/notification_settings.dart';
import '../services/auth_service.dart';
import '../services/notification_settings_service.dart';
import '../services/reminder_service.dart';

const Color _navy = Color(0xFF153354);
const Color _blue = Color(0xFF4F8BFF);

/// Mengatur jenis notifikasi yang aktif dan jam pengingat harian.
class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({
    super.key,
    this.service,
    this.auth,
    this.reminder,
  });

  /// Opsional, untuk pengujian. Bila null dipakai implementasi sungguhan.
  final NotificationSettingsService? service;
  final AuthService? auth;
  final ReminderService? reminder;

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  late final NotificationSettingsService _service =
      widget.service ?? NotificationSettingsService();
  late final AuthService _auth = widget.auth ?? AuthService();
  late final ReminderService _reminder =
      widget.reminder ?? ReminderService();
  NotificationSettings? _settings;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await _service.load(_auth.uid);
    if (!mounted) return;
    setState(() => _settings = s);
  }

  /// Simpan pengaturan baru lalu sesuaikan jadwal pengingat.
  Future<void> _update(NotificationSettings s) async {
    setState(() => _settings = s);
    try {
      await _service.save(_auth.uid, s);
      await _reminder.sync();
    } catch (e) {
      debugPrint('Gagal menyimpan pengaturan notifikasi: $e');
    }
  }

  Future<void> _pickTime() async {
    final s = _settings!;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute),
    );
    if (picked == null) return;
    await _update(
      s.copyWith(reminderHour: picked.hour, reminderMinute: picked.minute),
    );
  }

  String _timeText(NotificationSettings s) {
    final h = s.reminderHour.toString().padLeft(2, '0');
    final m = s.reminderMinute.toString().padLeft(2, '0');
    return '$h.$m';
  }

  @override
  Widget build(BuildContext context) {
    final s = _settings;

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
                  child: s == null
                      ? const Center(
                          child: CircularProgressIndicator(color: _blue),
                        )
                      : ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            _buildSwitchCard(
                              icon: Icons.warning_amber_rounded,
                              color: Colors.orange,
                              title: 'Peringatan Anggaran',
                              subtitle:
                                  'Saat pengeluaran hampir atau sudah melebihi anggaran.',
                              value: s.budgetEnabled,
                              onChanged: (v) =>
                                  _update(s.copyWith(budgetEnabled: v)),
                            ),
                            _buildSwitchCard(
                              icon: Icons.flag_outlined,
                              color: _blue,
                              title: 'Progres Target Tabungan',
                              subtitle:
                                  'Saat target tabunganmu mencapai 50% dan 100%.',
                              value: s.goalEnabled,
                              onChanged: (v) =>
                                  _update(s.copyWith(goalEnabled: v)),
                            ),
                            _buildSwitchCard(
                              icon: Icons.edit_note,
                              color: Colors.teal,
                              title: 'Pengingat Mencatat',
                              subtitle:
                                  'Diingatkan bila hari ini belum ada transaksi yang dicatat.',
                              value: s.reminderEnabled,
                              onChanged: (v) =>
                                  _update(s.copyWith(reminderEnabled: v)),
                            ),
                            _buildTimeCard(s),
                            const SizedBox(height: 8),
                            const Text(
                              'Jenis yang dimatikan tidak akan muncul di HP '
                              'maupun di halaman notifikasi.',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 11),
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: _navy),
          ),
          const Expanded(
            child: Text(
              'Pengaturan Notifikasi',
              style: TextStyle(
                color: _navy,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F0F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _buildTimeCard(NotificationSettings s) {
    final enabled = s.reminderEnabled;

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: enabled ? _pickTime : null,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF0F0F0)),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Jam pengingat',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                _timeText(s),
                style: const TextStyle(
                  color: _blue,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
