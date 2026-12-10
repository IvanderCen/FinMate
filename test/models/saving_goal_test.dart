import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:finmate/models/saving_goal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';

void main() {
  group('SavingGoal.progress', () {
    test('0 saat belum ada tabungan', () {
      expect(goal(current: 0).progress, 0);
    });

    test('proporsional terhadap target', () {
      expect(goal(target: 1000, current: 250).progress, 0.25);
    });

    test('dibatasi maksimal 1.0', () {
      expect(goal(target: 1000, current: 5000).progress, 1.0);
    });

    test('0 bila target tidak valid (<= 0)', () {
      expect(goal(target: 0, current: 100).progress, 0);
    });
  });

  group('SavingGoal.isCompleted / completedAt', () {
    test('selesai bila terkumpul >= target', () {
      expect(goal(target: 1000, current: 1000).isCompleted, isTrue);
      expect(goal(target: 1000, current: 999).isCompleted, isFalse);
    });

    test('target 0 tidak dianggap selesai', () {
      expect(goal(target: 0, current: 0).isCompleted, isFalse);
    });

    test('completedAt memakai updatedAt, atau createdAt bila kosong', () {
      final done = goal(
        target: 10,
        current: 10,
        updatedAt: DateTime(2026, 3, 3),
      );
      expect(done.completedAt, DateTime(2026, 3, 3));
      expect(goal(target: 10, current: 10).completedAt, DateTime(2026, 1, 1));
      expect(goal(target: 10, current: 1).completedAt, isNull);
    });
  });

  group('SavingGoal.icon', () {
    final cases = <String, IconData>{
      'Beli Laptop': Icons.laptop_mac,
      'Liburan Bali': Icons.flight_takeoff,
      'Dana Darurat': Icons.savings_outlined,
      'UKT Semester 5': Icons.school_outlined,
      'Motor baru': Icons.directions_car_outlined,
      'HP baru': Icons.smartphone,
      'Sesuatu lain': Icons.flag_outlined,
    };
    cases.forEach((title, icon) {
      test('"$title" -> ikon yang sesuai', () {
        expect(goal(title: title).icon, icon);
      });
    });
  });

  group('SavingGoal map', () {
    test('toMap memakai nama field Firestore', () {
      final m = goal(title: 'Laptop', target: 5000, current: 1000).toMap();
      expect(m['user_id'], 'u1');
      expect(m['title'], 'Laptop');
      expect(m['target_amount'], 5000);
      expect(m['current_amount'], 1000);
      expect(m['deadline'], isNull);
      expect(m['create_at'], isA<Timestamp>());
    });

    test('fromDoc memakai nilai bawaan bila kosong', () {
      final g = SavingGoal.fromMap('g', {});
      expect(g.title, 'Target Tabungan');
      expect(g.targetAmount, 0);
      expect(g.currentAmount, 0);
      expect(g.deadline, isNull);
    });

    test('fromDoc membaca deadline', () {
      final g = SavingGoal.fromMap('g', {
        'title': 'X',
        'target_amount': 100,
        'current_amount': 40,
        'deadline': Timestamp.fromDate(DateTime(2027, 1, 1)),
      });
      expect(g.deadline, DateTime(2027, 1, 1));
      expect(g.progress, 0.4);
    });
  });
}
