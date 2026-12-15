import 'package:finmate/models/transaction_model.dart';
import 'package:finmate/services/balance_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';
import '../helpers/env.dart';

void main() {
  group('BalanceService.compute', () {
    test('tanpa data, saldo = saldo awal', () {
      expect(
        BalanceService.compute(
          initialBalance: 500000,
          transactions: const [],
          goals: const [],
        ),
        500000,
      );
    });

    test('saldo = awal + pemasukan - pengeluaran - tabungan', () {
      final result = BalanceService.compute(
        initialBalance: 100000,
        transactions: [
          tx(type: TransactionType.income, amount: 400000),
          tx(type: TransactionType.expense, amount: 150000),
          tx(type: TransactionType.expense, amount: 50000),
        ],
        goals: [
          goal(current: 100000),
          goal(id: 'g2', current: 20000),
        ],
      );
      // 100.000 + 400.000 - 200.000 - 120.000
      expect(result, 180000);
    });

    test('menabung memindahkan uang: saldo turun sebesar tabungan', () {
      final before = BalanceService.compute(
        initialBalance: 1000000,
        transactions: const [],
        goals: [goal(current: 0)],
      );
      final after = BalanceService.compute(
        initialBalance: 1000000,
        transactions: const [],
        goals: [goal(current: 300000)],
      );
      expect(before - after, 300000);
    });

    test('bisa bernilai negatif bila data tidak konsisten', () {
      expect(
        BalanceService.compute(
          initialBalance: 0,
          transactions: [tx(amount: 5000)],
          goals: const [],
        ),
        -5000,
      );
    });
  });

  group('BalanceService.available', () {
    test('memakai saldo awal pengguna dari repository', () async {
      final env = TestEnv(
        initialBalance: 200000,
        transactions: [tx(amount: 50000)],
        goals: [goal(current: 30000)],
      );
      expect(await env.balance.available(), 120000);
    });

    test('initialBalance eksplisit menggantikan saldo tersimpan', () async {
      final env = TestEnv(
        initialBalance: 200000,
        transactions: [tx(amount: 50000)],
      );
      expect(await env.balance.available(initialBalance: 80000), 30000);
    });

    test('pengguna tanpa dokumen dianggap saldo awal 0', () async {
      final env = TestEnv(
        transactions: [tx(type: TransactionType.income, amount: 70000)],
      );
      env.userRepo.user = null;
      expect(await env.balance.available(), 70000);
    });
  });
}
