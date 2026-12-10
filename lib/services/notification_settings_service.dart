import 'package:shared_preferences/shared_preferences.dart';

import '../models/notification_settings.dart';

/// Membaca dan menyimpan pengaturan notifikasi per akun di perangkat.
class NotificationSettingsService {
  String _key(String uid, String name) => 'finmate_notif_${name}_$uid';

  Future<NotificationSettings> load(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const d = NotificationSettings();
      return NotificationSettings(
        budgetEnabled: prefs.getBool(_key(uid, 'budget')) ?? d.budgetEnabled,
        goalEnabled: prefs.getBool(_key(uid, 'goal')) ?? d.goalEnabled,
        reminderEnabled:
            prefs.getBool(_key(uid, 'reminder')) ?? d.reminderEnabled,
        reminderHour: prefs.getInt(_key(uid, 'hour')) ?? d.reminderHour,
        reminderMinute: prefs.getInt(_key(uid, 'minute')) ?? d.reminderMinute,
      );
    } catch (_) {
      // Bila penyimpanan gagal dibaca, pakai pengaturan bawaan.
      return const NotificationSettings();
    }
  }

  Future<void> save(String uid, NotificationSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key(uid, 'budget'), s.budgetEnabled);
    await prefs.setBool(_key(uid, 'goal'), s.goalEnabled);
    await prefs.setBool(_key(uid, 'reminder'), s.reminderEnabled);
    await prefs.setInt(_key(uid, 'hour'), s.reminderHour);
    await prefs.setInt(_key(uid, 'minute'), s.reminderMinute);
  }
}
