import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:finmate/models/budget_model.dart';
import 'package:finmate/models/category_model.dart';
import 'package:finmate/models/notification_model.dart';
import 'package:finmate/models/notification_settings.dart';
import 'package:finmate/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';


void main() {
  group('BudgetModel', () {
    test('periodOf memberi format yyyy-MM dengan nol di depan', () {
      expect(BudgetModel.periodOf(DateTime(2026, 3, 9)), '2026-03');
      expect(BudgetModel.periodOf(DateTime(2026, 12, 31)), '2026-12');
    });

    test('idFor deterministik per kategori dan bulan', () {
      expect(BudgetModel.idFor('c1', '2026-10'), 'c1_2026-10');
    });

    test('fromDoc membaca field dan memakai bawaan', () {
      final b = BudgetModel.fromMap('b', {
        'user_id': 'u',
        'kategori_id': 'c1',
        'amount_limit': 400000,
        'period_month': '2026-10',
      });
      expect(b.amountLimit, 400000);
      expect(b.periodMonth, '2026-10');
      expect(BudgetModel.fromMap('b', {}).amountLimit, 0);
    });

    test('toMap memakai nama field Firestore', () {
      final m = BudgetModel(
        id: 'i',
        userId: 'u',
        categoryId: 'c',
        amountLimit: 10,
        periodMonth: '2026-01',
        createdAt: DateTime(2026),
      ).toMap();
      expect(m['kategori_id'], 'c');
      expect(m['amount_limit'], 10);
      expect(m['period_month'], '2026-01');
    });
  });

  group('CategoryModel', () {
    test('fromDoc membaca default_nature', () {
      final c = CategoryModel.fromMap('c', {
        'name': 'Makanan',
        'type': 'expense',
        'default_nature': 'need',
      });
      expect(c.defaultNature, TransactionNature.need);
      expect(c.type, TransactionType.expense);
    });

    test('fromDoc: default_nature tidak dikenal menjadi null', () {
      final c = CategoryModel.fromMap('c', {'default_nature': 'x'});
      expect(c.defaultNature, isNull);
    });

    test('toMap menyimpan type dan default_nature', () {
      final m = CategoryModel(
        id: 'c',
        userId: 'u',
        name: 'Gaji',
        type: TransactionType.income,
        createdAt: DateTime(2026),
      ).toMap();
      expect(m['type'], 'income');
      expect(m['default_nature'], isNull);
    });
  });

  group('NotificationModel', () {
    test('fromDoc membaca field dan toMap konsisten', () {
      final n = NotificationModel.fromMap('n', {
        'user_id': 'u',
        'title': 'Judul',
        'message': 'Pesan',
        'type': NotificationType.budget,
        'date': Timestamp.fromDate(DateTime(2026, 4, 4)),
      });
      expect(n.title, 'Judul');
      expect(n.type, 'budget');
      expect(n.date, DateTime(2026, 4, 4));
      expect(n.toMap()['type'], 'budget');
    });

    test('konstanta tipe notifikasi', () {
      expect(NotificationType.budget, 'budget');
      expect(NotificationType.goal, 'goal');
      expect(NotificationType.reminder, 'reminder');
    });
  });

  group('NotificationSettings', () {
    test('nilai bawaan', () {
      const s = NotificationSettings();
      expect(s.budgetEnabled, isTrue);
      expect(s.goalEnabled, isTrue);
      expect(s.reminderEnabled, isTrue);
      expect(s.reminderHour, 20);
      expect(s.reminderMinute, 0);
    });

    test('copyWith hanya mengubah field yang diberikan', () {
      final s = const NotificationSettings().copyWith(
        budgetEnabled: false,
        reminderHour: 7,
      );
      expect(s.budgetEnabled, isFalse);
      expect(s.reminderHour, 7);
      expect(s.goalEnabled, isTrue);
      expect(s.reminderMinute, 0);
    });
  });
}
