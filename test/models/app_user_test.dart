import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:finmate/models/app_user.dart';
import 'package:flutter_test/flutter_test.dart';


void main() {
  group('AppUser', () {
    test('nilai bawaan konstruktor', () {
      final u = AppUser(
        id: 'u',
        name: 'Ani',
        email: 'a@b.c',
        createdAt: DateTime(2026),
      );
      expect(u.initialBalance, 0);
      expect(u.onboardingDone, isTrue);
      expect(u.wantLimit, isFalse);
    });

    test('dokumen lama tanpa onboarding_done dianggap sudah selesai', () {
      final u = AppUser.fromMap('u', {'name': 'Lama'});
      expect(u.onboardingDone, isTrue);
      expect(u.initialBalance, 0);
    });

    test('onboarding_done false dibaca apa adanya', () {
      final u = AppUser.fromMap('u', {'onboarding_done': false});
      expect(u.onboardingDone, isFalse);
    });

    test('toMap dan fromDoc konsisten', () {
      final u = AppUser(
        id: 'u',
        name: 'Ani',
        email: 'ani@mail.com',
        monthly: 3000000,
        initialBalance: 500000,
        onboardingDone: false,
        createdAt: DateTime(2026, 1, 2),
      );
      final map = u.toMap();
      expect(map['initial_balance'], 500000);
      expect(map['create_at'], Timestamp.fromDate(DateTime(2026, 1, 2)));
      expect(map.containsKey('password'), isFalse);

      final back = AppUser.fromMap('u', map);
      expect(back.name, 'Ani');
      expect(back.email, 'ani@mail.com');
      expect(back.monthly, 3000000);
      expect(back.initialBalance, 500000);
      expect(back.onboardingDone, isFalse);
    });
  });
}
