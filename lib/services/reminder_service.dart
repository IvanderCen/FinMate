import 'package:flutter/foundation.dart';

import '../models/notification_model.dart';
import '../repositories/notification_repository.dart';
import '../repositories/transaction_repository.dart';
import '../repositories/user_repository.dart';
import 'auth_service.dart';
import 'local_notification_service.dart';
import 'notification_settings_service.dart';

/// Pengingat harian: "apakah hari ini ada belanja yang lupa tercatat?"
///
/// Aturannya: tiap hari pada jam yang dipilih pengguna (bawaan pukul 20.00)
/// pengguna diingatkan, KECUALI hari itu sudah ada transaksi yang tercatat.
/// Pengingat dijadwalkan untuk beberapa hari ke depan di HP, lalu dihitung
/// ulang setiap kali aplikasi dibuka, transaksi berubah, atau pengaturan
/// notifikasi diubah.
///
/// Isi pesan ada dua macam dan bergantian per tanggal, jadi pesan di bar atas
/// HP dan pesan di halaman notifikasi (ikon lonceng) selalu sama.
class ReminderService {
  ReminderService({
    NotificationRepository? notifications,
    TransactionRepository? transactions,
    UserRepository? users,
    NotificationSettingsService? settings,
    AuthService? auth,
  }) : _notifications = notifications ?? NotificationRepository(),
       _transactions = transactions ?? TransactionRepository(),
       _users = users ?? UserRepository(),
       _settings = settings ?? NotificationSettingsService(),
       _auth = auth ?? AuthService();

  final NotificationRepository _notifications;
  final TransactionRepository _transactions;
  final UserRepository _users;
  final NotificationSettingsService _settings;
  final AuthService _auth;

  static const int _baseId = 9000; // ID notifikasi HP: 9000 - 9006
  static const int _daysAhead = 7;

  static String _title(DateTime day) {
    return day.day % 2 == 0
        ? 'Ada belanja yang lupa dicatat?'
        : 'Jangan lupa catat keuanganmu';
  }

  static String _message(DateTime day, String name) {
    if (day.day % 2 == 0) {
      return 'Halo $name, apakah hari ini sudah ada belanja yang lupa '
          'tercatat? Yuk catat sekarang sebelum terlupa.';
    }
    return 'Hai $name, hari ini belum ada transaksi yang kamu catat. '
        'Kalau tadi ada pengeluaran atau pemasukan, catat sekarang ya!';
  }

  static String _dayKey(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}'
      '${d.day.toString().padLeft(2, '0')}';

  static String _firstName(String? name) {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) return 'teman';
    return trimmed.split(' ').first;
  }

  /// Menyesuaikan pengingat dengan keadaan sekarang.
  Future<void> sync() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final settings = await _settings.load(uid);
    final local = LocalNotificationService.instance;

    // Pengingat dimatikan: batalkan semua jadwal lalu berhenti.
    if (!settings.reminderEnabled) {
      for (var i = 0; i < _daysAhead; i++) {
        await local.cancel(_baseId + i);
      }
      return;
    }

    final user = await _users.getUser(uid);
    final name = _firstName(user?.name);
    final transactions = await _transactions.getActive(uid);
    final daysWithRecord = {for (final t in transactions) _dayKey(t.createdAt)};

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    DateTime fireTimeOf(DateTime day) => DateTime(
      day.year,
      day.month,
      day.day,
      settings.reminderHour,
      settings.reminderMinute,
    );

    // 1. Jadwal di HP: 7 hari ke depan, hari yang sudah ada catatannya
    //    dilewati.
    for (var i = 0; i < _daysAhead; i++) {
      await local.cancel(_baseId + i);

      final day = DateTime(today.year, today.month, today.day + i);
      final fireAt = fireTimeOf(day);
      if (fireAt.isBefore(now)) continue;
      if (daysWithRecord.contains(_dayKey(day))) continue;

      await local.schedule(
        id: _baseId + i,
        title: _title(day),
        body: _message(day, name),
        when: fireAt,
        payload: NotificationType.reminder,
      );
    }

    // 2. Riwayat di halaman notifikasi: kemarin dan hari ini yang waktu
    //    pengingatnya sudah lewat dan tidak ada catatan sama sekali.
    for (final offset in [-1, 0]) {
      final day = DateTime(today.year, today.month, today.day + offset);
      final fireAt = fireTimeOf(day);
      if (fireAt.isAfter(now)) continue;
      if (user != null && fireAt.isBefore(user.createdAt)) continue;
      if (daysWithRecord.contains(_dayKey(day))) continue;

      try {
        await _notifications.createIfAbsent(
          NotificationModel(
            id: 'reminder_${uid}_${_dayKey(day)}',
            userId: uid,
            title: _title(day),
            message: _message(day, name),
            type: NotificationType.reminder,
            date: fireAt,
          ),
        );
      } catch (e) {
        debugPrint('Gagal menyimpan pengingat: $e');
      }
    }
  }
}
