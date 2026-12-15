import 'package:finmate/models/saving_log.dart';
import 'package:flutter_test/flutter_test.dart';

SavingLog log(int amount, {SavingLogKind kind = SavingLogKind.deposit}) {
  return SavingLog(
    id: 'l1',
    userId: 'u1',
    goalId: 'g1',
    goalTitle: 'Laptop',
    kind: kind,
    amount: amount,
    savedAfter: 500,
    createdAt: DateTime(2026, 10, 1),
  );
}

void main() {
  group('SavingLog', () {
    test('toGoal true bila uang masuk ke target', () {
      expect(log(100).toGoal, isTrue);
      expect(log(-100, kind: SavingLogKind.release).toGoal, isFalse);
    });

    test('toMap menyimpan kind sebagai nama enum', () {
      final m = log(100, kind: SavingLogKind.adjustment).toMap();
      expect(m['kind'], 'adjustment');
      expect(m['goal_id'], 'g1');
      expect(m['goal_title'], 'Laptop');
      expect(m['amount'], 100);
      expect(m['saved_after'], 500);
    });

    test('fromDoc membaca kind yang dikenal', () {
      final l = SavingLog.fromMap('x', {'kind': 'release'});
      expect(l.kind, SavingLogKind.release);
    });

    test('fromDoc memakai deposit bila kind tidak dikenal / kosong', () {
      expect(
        SavingLog.fromMap('x', {'kind': 'aneh'}).kind,
        SavingLogKind.deposit,
      );
      expect(SavingLog.fromMap('x', {}).kind, SavingLogKind.deposit);
    });

    test('fromDoc memakai judul bawaan', () {
      expect(SavingLog.fromMap('x', {}).goalTitle, 'Target Tabungan');
    });
  });
}
