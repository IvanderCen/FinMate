import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Notifikasi yang muncul di bar atas HP (di luar aplikasi).
///
/// Hanya jalan di Android dan iOS. Di web/desktop semua fungsi di sini
/// dilewati begitu saja, jadi aplikasi tetap bisa dijalankan di Chrome.
class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  final StreamController<String> _taps = StreamController<String>.broadcast();
  String? _launchPayload;

  /// Muncul setiap kali pengguna mengetuk notifikasi saat aplikasi berjalan.
  /// Isinya jenis notifikasi (budget, goal, atau reminder).
  Stream<String> get taps => _taps.stream;

  /// Jenis notifikasi yang diketuk untuk MEMBUKA aplikasi dari keadaan mati
  /// (null bila aplikasi dibuka biasa). Hanya bisa diambil satu kali.
  String? takeLaunchPayload() {
    final payload = _launchPayload;
    _launchPayload = null;
    return payload;
  }

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'finmate_pengingat',
      'Pengingat FinMate',
      channelDescription:
          'Peringatan anggaran dan pengingat mencatat transaksi',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Dipanggil sekali saat aplikasi mulai (aman dipanggil berulang).
  Future<void> init() async {
    if (!_supported || _ready) return;

    tzdata.initializeTimeZones();
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final payload = response.payload;
        if (payload != null) _taps.add(payload);
      },
    );

    // Aplikasi dibuka dengan mengetuk notifikasi (saat sebelumnya mati).
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _launchPayload = launch?.notificationResponse?.payload;
    }

    // Android 13 ke atas: pengguna harus mengizinkan notifikasi.
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    _ready = true;
  }

  /// Menampilkan notifikasi sekarang juga. [payload] menentukan halaman yang
  /// dibuka saat notifikasi diketuk.
  Future<void> show({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_ready) return;
    await _plugin.show(id, title, body, _details, payload: payload);
  }

  /// Menjadwalkan satu notifikasi pada waktu [when] (waktu HP).
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    String? payload,
  }) async {
    if (!_ready) return;
    // Yang dipakai hanya waktu pastinya, jadi cukup dinyatakan dalam UTC.
    // Dengan begitu tidak perlu mendeteksi zona waktu HP.
    final time = tz.TZDateTime.from(when, tz.getLocation('UTC'));
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      time,
      _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  Future<void> cancel(int id) async {
    if (!_ready) return;
    await _plugin.cancel(id);
  }

  Future<void> cancelAll() async {
    if (!_ready) return;
    await _plugin.cancelAll();
  }
}
