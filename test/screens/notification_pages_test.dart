import 'package:finmate/models/notification_model.dart';
import 'package:finmate/screens/notification_page.dart';
import 'package:finmate/screens/notification_settings_page.dart';
import 'package:finmate/services/notification_settings_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/env.dart';
import '../helpers/pump.dart';

NotificationModel notif(
  String id,
  String type,
  DateTime date, {
  String? title,
}) {
  return NotificationModel(
    id: id,
    userId: 'u1',
    title: title ?? 'Judul $id',
    message: 'Pesan $id',
    type: type,
    date: date,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(disableFontDownloads);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('NotificationPage', () {
    Future<void> open(WidgetTester tester, TestEnv env) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: NotificationPage(
            service: env.notifications,
            auth: env.auth,
            settingsService: NotificationSettingsService(),
            reminder: env.reminder,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('tanpa notifikasi: tampil keadaan kosong', (tester) async {
      await open(tester, TestEnv());
      expect(find.text('Riwayat Notifikasi'), findsOneWidget);
      expect(find.text('Belum ada notifikasi'), findsOneWidget);
    });

    testWidgets('dikelompokkan: Hari Ini, Kemarin, Sebelumnya', (tester) async {
      final now = DateTime.now();
      final env = TestEnv(
        notificationItems: [
          notif('a', NotificationType.budget, now),
          notif(
            'b',
            NotificationType.goal,
            now.subtract(const Duration(days: 1)),
          ),
          notif(
            'c',
            NotificationType.reminder,
            now.subtract(const Duration(days: 5)),
          ),
        ],
      );
      await open(tester, env);

      expect(find.text('Hari Ini'), findsOneWidget);
      expect(find.text('Kemarin'), findsOneWidget);
      expect(find.text('Sebelumnya'), findsOneWidget);
      expect(find.text('Judul a'), findsOneWidget);
      expect(find.text('Pesan b'), findsOneWidget);
    });

    testWidgets('ikon sesuai jenis notifikasi', (tester) async {
      final now = DateTime.now();
      final env = TestEnv(
        notificationItems: [
          notif('a', NotificationType.budget, now),
          notif('b', NotificationType.goal, now),
          notif('c', NotificationType.reminder, now),
          notif('d', 'lain', now),
        ],
      );
      await open(tester, env);

      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.byIcon(Icons.flag_outlined), findsOneWidget);
      expect(find.byIcon(Icons.edit_note), findsOneWidget);
      // satu di kartu "lain", satu di keadaan kosong tidak ada
      expect(find.byIcon(Icons.notifications_none), findsOneWidget);
    });

    testWidgets('notifikasi lama menampilkan tanggal, bukan jam', (
      tester,
    ) async {
      final env = TestEnv(
        notificationItems: [
          notif('c', NotificationType.budget, DateTime(2026, 3, 7, 9, 5)),
        ],
      );
      await open(tester, env);
      expect(find.text('7 Mar 2026'), findsOneWidget);
    });

    testWidgets('notifikasi hari ini menampilkan jam', (tester) async {
      final env = TestEnv(
        notificationItems: [
          notif('a', NotificationType.budget, DateTime.now()),
        ],
      );
      await open(tester, env);
      expect(find.textContaining(RegExp(r'^\d{2}:\d{2}$')), findsOneWidget);
    });

    testWidgets('Baca semua: pop-up lalu tombol menjadi "Sudah dibaca"', (
      tester,
    ) async {
      final env = TestEnv(
        notificationItems: [
          notif('a', NotificationType.budget, DateTime.now()),
        ],
      );
      await open(tester, env);

      expect(find.text('Baca semua'), findsOneWidget);
      await tester.tap(find.text('Baca semua'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Semua Dibaca!'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.text('Sudah dibaca'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('finmate_notif_last_read_u1'), isNotNull);
    });

    testWidgets('status baca tersimpan dibaca saat halaman dibuka', (
      tester,
    ) async {
      final future = DateTime.now().add(const Duration(hours: 1));
      SharedPreferences.setMockInitialValues({
        'finmate_notif_last_read_u1': future.millisecondsSinceEpoch,
      });
      final env = TestEnv(
        notificationItems: [
          notif('a', NotificationType.budget, DateTime.now()),
        ],
      );
      await open(tester, env);

      expect(find.text('Sudah dibaca'), findsOneWidget);
    });

    testWidgets('ikon pengaturan membuka halaman Pengaturan Notifikasi', (
      tester,
    ) async {
      await open(tester, TestEnv());
      await tester.tap(find.byTooltip('Pengaturan notifikasi'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationSettingsPage), findsOneWidget);
      expect(find.text('Pengaturan Notifikasi'), findsOneWidget);
    });
  });

  group('NotificationSettingsPage', () {
    Future<TestEnv> open(WidgetTester tester) async {
      final env = TestEnv();
      await tester.pumpWidget(
        MaterialApp(
          home: NotificationSettingsPage(
            service: NotificationSettingsService(),
            auth: env.auth,
            reminder: env.reminder,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      return env;
    }

    testWidgets('menampilkan tiga saklar dan jam pengingat bawaan', (
      tester,
    ) async {
      await open(tester);
      expect(find.byType(Switch), findsNWidgets(3));
      expect(find.text('Peringatan Anggaran'), findsOneWidget);
      expect(find.text('Progres Target Tabungan'), findsOneWidget);
      expect(find.text('Pengingat Mencatat'), findsOneWidget);
      expect(find.text('20.00'), findsOneWidget);
    });

    testWidgets(
      'mematikan Peringatan Anggaran menyimpan dan sinkron pengingat',
      (tester) async {
        final env = await open(tester);

        await tester.tap(find.byType(Switch).at(0));
        await tester.pump();
        await tester.pump();

        final saved = await NotificationSettingsService().load('u1');
        expect(saved.budgetEnabled, isFalse);
        expect(saved.goalEnabled, isTrue);
        expect(env.reminder.syncCount, 1);
      },
    );

    testWidgets('mematikan Progres Target menyimpan', (tester) async {
      await open(tester);
      await tester.tap(find.byType(Switch).at(1));
      await tester.pump();
      await tester.pump();
      expect(
        (await NotificationSettingsService().load('u1')).goalEnabled,
        isFalse,
      );
    });

    testWidgets('pengaturan tersimpan dimuat saat halaman dibuka', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'finmate_notif_budget_u1': false,
        'finmate_notif_hour_u1': 7,
        'finmate_notif_minute_u1': 30,
      });
      await open(tester);

      expect(find.text('07.30'), findsOneWidget);
      final switches = tester.widgetList<Switch>(find.byType(Switch)).toList();
      expect(switches[0].value, isFalse);
      expect(switches[1].value, isTrue);
    });

    testWidgets('jam pengingat: pilih waktu lalu OK menyimpan & sinkron', (
      tester,
    ) async {
      final env = await open(tester);

      await tester.tap(find.text('Jam pengingat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(env.reminder.syncCount, 1);
      final saved = await NotificationSettingsService().load('u1');
      expect(saved.reminderHour, 20);
    });

    testWidgets('pengingat dimatikan: kartu jam tidak bisa dibuka', (
      tester,
    ) async {
      final env = await open(tester);

      await tester.tap(find.byType(Switch).at(2));
      await tester.pump();
      await tester.pump();
      expect(env.reminder.syncCount, 1);

      await tester.tap(find.text('Jam pengingat'));
      await tester.pumpAndSettle();
      expect(find.text('OK'), findsNothing);
    });

    testWidgets('tombol kembali menutup halaman', (tester) async {
      final env = TestEnv();
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NotificationSettingsPage(
                      service: NotificationSettingsService(),
                      auth: env.auth,
                      reminder: env.reminder,
                    ),
                  ),
                ),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationSettingsPage), findsNothing);
    });
  });
}
