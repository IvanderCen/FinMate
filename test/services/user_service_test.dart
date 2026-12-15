import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:finmate/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';
import '../helpers/env.dart';

void main() {
  group('completeOnboarding', () {
    test('menolak saldo awal negatif', () async {
      final env = TestEnv();
      await expectLater(
        env.users.completeOnboarding(initialBalance: -1),
        throwsAppException('Saldo awal tidak boleh negatif.'),
      );
      expect(env.userRepo.merges, isEmpty);
    });

    test('menyimpan saldo awal dan menandai selesai', () async {
      final env = TestEnv();
      await env.users.completeOnboarding(initialBalance: 750000);

      final data = env.userRepo.merges.single;
      expect(data['initial_balance'], 750000);
      expect(data['onboarding_done'], isTrue);
      expect(data['updated_at'], isA<Timestamp>());
    });

    test('saldo 0 diperbolehkan', () async {
      final env = TestEnv();
      await env.users.completeOnboarding(initialBalance: 0);
      expect(env.userRepo.merges.single['initial_balance'], 0);
    });
  });

  group('skipOnboarding', () {
    test('hanya menandai selesai, saldo awal tidak disentuh', () async {
      final env = TestEnv();
      await env.users.skipOnboarding();

      final data = env.userRepo.merges.single;
      expect(data['onboarding_done'], isTrue);
      expect(data.containsKey('initial_balance'), isFalse);
    });
  });

  group('updateInitialBalance', () {
    test('menolak nilai negatif', () async {
      final env = TestEnv();
      await expectLater(
        env.users.updateInitialBalance(-5),
        throwsAppException('Saldo awal tidak boleh negatif.'),
      );
    });

    test('menolak bila saldo tersisa akan negatif', () async {
      final env = TestEnv(
        initialBalance: 500000,
        transactions: [tx(amount: 300000)],
        goals: [goal(current: 100000)],
      );
      // 150.000 - 300.000 - 100.000 < 0
      await expectLater(
        env.users.updateInitialBalance(150000),
        throwsAppException(
          'Saldo awal terlalu kecil: pengeluaran dan tabungan yang sudah '
          'tercatat akan membuat saldo menjadi negatif.',
        ),
      );
      expect(env.userRepo.merges, isEmpty);
    });

    test('boleh tepat sampai saldo tersisa 0', () async {
      final env = TestEnv(
        initialBalance: 500000,
        transactions: [tx(amount: 300000)],
        goals: [goal(current: 100000)],
      );
      await env.users.updateInitialBalance(400000);
      expect(env.userRepo.merges.single['initial_balance'], 400000);
    });

    test('pemasukan ikut dihitung saat validasi', () async {
      final env = TestEnv(
        transactions: [
          tx(type: TransactionType.income, amount: 200000),
          tx(id: 't2', amount: 250000),
        ],
      );
      await env.users.updateInitialBalance(50000);
      expect(env.userRepo.merges, hasLength(1));
    });
  });
}
