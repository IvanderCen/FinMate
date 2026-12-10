import 'package:finmate/models/notification_settings.dart';
import 'package:finmate/services/notification_settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = NotificationSettingsService();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('load tanpa data tersimpan memakai nilai bawaan', () async {
    final s = await service.load('u1');
    expect(s.budgetEnabled, isTrue);
    expect(s.goalEnabled, isTrue);
    expect(s.reminderEnabled, isTrue);
    expect(s.reminderHour, 20);
    expect(s.reminderMinute, 0);
  });

  test('save lalu load mengembalikan nilai yang sama', () async {
    await service.save(
      'u1',
      const NotificationSettings(
        budgetEnabled: false,
        goalEnabled: true,
        reminderEnabled: false,
        reminderHour: 7,
        reminderMinute: 45,
      ),
    );
    final s = await service.load('u1');
    expect(s.budgetEnabled, isFalse);
    expect(s.goalEnabled, isTrue);
    expect(s.reminderEnabled, isFalse);
    expect(s.reminderHour, 7);
    expect(s.reminderMinute, 45);
  });

  test('pengaturan terpisah untuk tiap akun', () async {
    await service.save(
      'u1',
      const NotificationSettings(budgetEnabled: false),
    );
    expect((await service.load('u1')).budgetEnabled, isFalse);
    expect((await service.load('u2')).budgetEnabled, isTrue);
  });

  test('menyimpan di kunci per akun', () async {
    await service.save('abc', const NotificationSettings(reminderHour: 9));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('finmate_notif_hour_abc'), 9);
  });
}
