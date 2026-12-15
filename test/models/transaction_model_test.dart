import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:finmate/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';

void main() {
  group('TransactionModel', () {
    test('isIncome true hanya untuk pemasukan', () {
      expect(tx(type: TransactionType.income).isIncome, isTrue);
      expect(tx(type: TransactionType.expense).isIncome, isFalse);
    });

    test('toMap memakai nama field Firestore yang benar', () {
      final m = tx(
        id: 'x',
        amount: 25000,
        categoryId: 'cat',
        nature: TransactionNature.want,
        name: 'Kopi',
        at: DateTime(2026, 10, 3),
      ).toMap();

      expect(m['user_id'], 'u1');
      expect(m['kategori_id'], 'cat');
      expect(m['name'], 'Kopi');
      expect(m['type'], 'expense');
      expect(m['nature'], 'want');
      expect(m['amount'], 25000);
      expect(m['create_at'], Timestamp.fromDate(DateTime(2026, 10, 3)));
      expect(m['update_at'], isNull);
      expect(m['delete_at'], isNull);
    });

    test('toMap menyimpan nature null untuk pemasukan', () {
      final m = tx(type: TransactionType.income).toMap();
      expect(m['type'], 'income');
      expect(m['nature'], isNull);
    });

    test('fromDoc membaca semua field', () {
      final t = TransactionModel.fromMap('doc1', {
        'user_id': 'u9',
        'kategori_id': 'c9',
        'name': 'Makan siang',
        'type': 'expense',
        'nature': 'need',
        'amount': 18000,
        'note': 'warteg',
        'create_at': Timestamp.fromDate(DateTime(2026, 5, 1)),
      });

      expect(t.id, 'doc1');
      expect(t.userId, 'u9');
      expect(t.categoryId, 'c9');
      expect(t.type, TransactionType.expense);
      expect(t.nature, TransactionNature.need);
      expect(t.amount, 18000);
      expect(t.note, 'warteg');
      expect(t.createdAt, DateTime(2026, 5, 1));
    });

    test('fromDoc memakai nilai bawaan bila field kosong', () {
      final t = TransactionModel.fromMap('d', {});
      expect(t.userId, '');
      expect(t.name, '');
      expect(t.type, TransactionType.expense);
      expect(t.nature, isNull);
      expect(t.amount, 0);
    });

    test('fromDoc mengabaikan nature yang tidak dikenal', () {
      final t = TransactionModel.fromMap('d', {'nature': 'aneh'});
      expect(t.nature, isNull);
    });

    test('fromDoc menerima amount bertipe double', () {
      final t = TransactionModel.fromMap('d', {'amount': 1500.0});
      expect(t.amount, 1500);
    });

    test('toMap lalu fromDoc menghasilkan data yang sama', () {
      final original = tx(
        amount: 7000,
        nature: TransactionNature.need,
        at: DateTime(2026, 2, 2),
      );
      final back = TransactionModel.fromMap('t1', original.toMap());
      expect(back.amount, original.amount);
      expect(back.nature, original.nature);
      expect(back.createdAt, original.createdAt);
      expect(back.type, original.type);
    });
  });
}
