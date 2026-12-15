import 'package:finmate/models/saving_log.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';
import '../helpers/env.dart';

/// Memberi kesempatan pada pekerjaan "fire and forget" (notifikasi) selesai.
Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('addGoal - validasi', () {
    test('nama kosong', () async {
      final env = TestEnv(initialBalance: 1000000);
      await expectLater(
        env.savings.addGoal(title: '  ', targetAmount: 1000, currentAmount: 0),
        throwsAppException('Nama target belum diisi.'),
      );
      expect(env.goalRepo.writeCount, 0);
    });

    test('target <= 0', () async {
      final env = TestEnv(initialBalance: 1000000);
      await expectLater(
        env.savings.addGoal(title: 'A', targetAmount: 0, currentAmount: 0),
        throwsAppException('Nominal target harus lebih dari 0.'),
      );
    });

    test('tabungan awal negatif atau melebihi target', () async {
      final env = TestEnv(initialBalance: 1000000);
      const msg =
          'Tabungan terkumpul tidak boleh negatif atau melebihi target.';
      await expectLater(
        env.savings.addGoal(title: 'A', targetAmount: 1000, currentAmount: -1),
        throwsAppException(msg),
      );
      await expectLater(
        env.savings.addGoal(
          title: 'A',
          targetAmount: 1000,
          currentAmount: 1001,
        ),
        throwsAppException(msg),
      );
    });
  });

  group('addGoal - saldo', () {
    test('saldo 0 menolak tabungan awal', () async {
      final env = TestEnv();
      await expectLater(
        env.savings.addGoal(
          title: 'A',
          targetAmount: 5000,
          currentAmount: 1000,
        ),
        throwsAppException(
          'Saldo kamu Rp 0, jadi belum bisa menyisihkan tabungan. '
          'Tambahkan pemasukan atau atur saldo awal dulu.',
        ),
      );
      expect(env.goalRepo.writeCount, 0);
    });

    test('saldo kurang menyebut sisa saldo dan nominal', () async {
      final env = TestEnv(initialBalance: 100000);
      await expectLater(
        env.savings.addGoal(
          title: 'A',
          targetAmount: 500000,
          currentAmount: 150000,
        ),
        throwsAppException(
          'Saldo tidak cukup. Sisa saldo Rp 100.000, tabungan Rp 150.000.',
        ),
      );
    });

    test('tabungan yang sudah ada mengurangi saldo yang tersedia', () async {
      final env = TestEnv(
        initialBalance: 500000,
        goals: [goal(id: 'lama', current: 400000)],
      );
      await expectLater(
        env.savings.addGoal(
          title: 'Baru',
          targetAmount: 500000,
          currentAmount: 150000,
        ),
        throwsAppException(
          'Saldo tidak cukup. Sisa saldo Rp 100.000, tabungan Rp 150.000.',
        ),
      );
    });

    test('tabungan awal 0 tidak memeriksa saldo dan tanpa log', () async {
      final env = TestEnv(); // saldo 0
      await env.savings.addGoal(
        title: 'Liburan',
        targetAmount: 2000000,
        currentAmount: 0,
      );
      expect(env.goalRepo.setGoal!.title, 'Liburan');
      expect(env.goalRepo.setLog, isNull);
    });
  });

  group('addGoal - berhasil', () {
    test('menyimpan target dan log awal dalam satu operasi', () async {
      final env = TestEnv(initialBalance: 500000);
      await env.savings.addGoal(
        title: '  Laptop  ',
        targetAmount: 1000000,
        currentAmount: 200000,
      );

      final g = env.goalRepo.setGoal!;
      expect(g.id, 'new-goal-id');
      expect(g.userId, 'u1');
      expect(g.title, 'Laptop');
      expect(g.currentAmount, 200000);

      final l = env.goalRepo.setLog!;
      expect(l.kind, SavingLogKind.initial);
      expect(l.amount, 200000);
      expect(l.savedAfter, 200000);
      expect(l.goalId, 'new-goal-id');
      expect(env.goalRepo.writeCount, 1);
    });

    test('memicu pengecekan notifikasi progres', () async {
      final env = TestEnv(initialBalance: 500000);
      await env.savings.addGoal(
        title: 'Laptop',
        targetAmount: 1000000,
        currentAmount: 500000,
      );
      await settle();

      final call = env.notifications.goalCalls.single;
      expect(call['goalId'], 'new-goal-id');
      expect(call['before'], 0.0);
      expect(call['after'], 0.5);
    });
  });

  group('addSavings', () {
    test('nominal harus > 0', () async {
      final env = TestEnv(initialBalance: 100000);
      await expectLater(
        env.savings.addSavings(goal(), amount: 0),
        throwsAppException('Nominal tabungan harus lebih dari 0.'),
      );
    });

    test('target yang sudah tercapai ditolak', () async {
      final env = TestEnv(initialBalance: 100000);
      await expectLater(
        env.savings.addSavings(goal(target: 1000, current: 1000), amount: 10),
        throwsAppException('Target ini sudah tercapai.'),
      );
    });

    test('tidak boleh melebihi sisa target', () async {
      final env = TestEnv(initialBalance: 5000000);
      await expectLater(
        env.savings.addSavings(
          goal(target: 1000000, current: 600000),
          amount: 500000,
        ),
        throwsAppException('Nominal melebihi sisa target (Rp 400.000).'),
      );
    });

    test('ditolak bila saldo tidak cukup', () async {
      final env = TestEnv(initialBalance: 50000);
      await expectLater(
        env.savings.addSavings(goal(target: 1000000), amount: 80000),
        throwsAppException(
          'Saldo tidak cukup. Sisa saldo Rp 50.000, tabungan Rp 80.000.',
        ),
      );
      expect(env.goalRepo.writeCount, 0);
    });

    test('berhasil: menambah jumlah terkumpul dan mencatat setoran', () async {
      final env = TestEnv(initialBalance: 500000);
      final g = goal(target: 1000000, current: 100000);
      await env.savings.addSavings(g, amount: 250000);

      expect(env.goalRepo.updatedId, 'g1');
      expect(env.goalRepo.updatedData!['current_amount'], 350000);
      expect(env.goalRepo.updatedData!.containsKey('update_at'), isTrue);

      final l = env.goalRepo.updatedLog!;
      expect(l.kind, SavingLogKind.deposit);
      expect(l.amount, 250000);
      expect(l.savedAfter, 350000);
      expect(l.goalTitle, 'Laptop');
    });

    test('boleh menabung tepat sebesar sisa target', () async {
      final env = TestEnv(initialBalance: 500000);
      await env.savings.addSavings(
        goal(target: 300000, current: 100000),
        amount: 200000,
      );
      expect(env.goalRepo.updatedData!['current_amount'], 300000);
      await settle();
      expect(env.notifications.goalCalls.single['after'], 1.0);
    });
  });

  group('updateGoal', () {
    test('validasi nama kosong', () async {
      final env = TestEnv(initialBalance: 100000);
      await expectLater(
        env.savings.updateGoal(
          goal(),
          title: '',
          targetAmount: 1000,
          currentAmount: 0,
        ),
        throwsAppException('Nama target belum diisi.'),
      );
    });

    test('menaikkan tabungan memeriksa saldo untuk selisihnya saja', () async {
      final old = goal(target: 1000000, current: 400000);
      final env = TestEnv(initialBalance: 450000, goals: [old]);
      // saldo tersedia = 450.000 - 400.000 = 50.000
      await expectLater(
        env.savings.updateGoal(
          old,
          title: 'Laptop',
          targetAmount: 1000000,
          currentAmount: 500000,
        ),
        throwsAppException(
          'Saldo tidak cukup. Sisa saldo Rp 50.000, tabungan Rp 100.000.',
        ),
      );
    });

    test('menaikkan tabungan mencatat penyesuaian positif', () async {
      final old = goal(target: 1000000, current: 100000);
      final env = TestEnv(initialBalance: 1000000, goals: [old]);
      await env.savings.updateGoal(
        old,
        title: 'Laptop Baru',
        targetAmount: 1000000,
        currentAmount: 300000,
      );

      expect(env.goalRepo.updatedData!['title'], 'Laptop Baru');
      expect(env.goalRepo.updatedData!['current_amount'], 300000);
      final l = env.goalRepo.updatedLog!;
      expect(l.kind, SavingLogKind.adjustment);
      expect(l.amount, 200000);
      expect(l.savedAfter, 300000);
    });

    test('menurunkan tabungan tanpa cek saldo, penyesuaian negatif', () async {
      final old = goal(target: 1000000, current: 300000);
      final env = TestEnv(goals: [old]); // saldo awal 0
      await env.savings.updateGoal(
        old,
        title: 'Laptop',
        targetAmount: 1000000,
        currentAmount: 100000,
      );

      final l = env.goalRepo.updatedLog!;
      expect(l.amount, -200000);
      expect(l.toGoal, isFalse);
    });

    test('tanpa perubahan jumlah tidak membuat log', () async {
      final old = goal(target: 1000000, current: 300000);
      final env = TestEnv(initialBalance: 300000, goals: [old]);
      await env.savings.updateGoal(
        old,
        title: 'Ganti Nama',
        targetAmount: 2000000,
        currentAmount: 300000,
      );

      expect(env.goalRepo.updatedLog, isNull);
      expect(env.goalRepo.updatedData!['target_amount'], 2000000);
    });
  });

  group('deleteGoal', () {
    test('mengembalikan dana: log release bernilai negatif', () async {
      final env = TestEnv();
      await env.savings.deleteGoal(goal(current: 250000));

      expect(env.goalRepo.deletedId, 'g1');
      final l = env.goalRepo.deletedLog!;
      expect(l.kind, SavingLogKind.release);
      expect(l.amount, -250000);
      expect(l.savedAfter, 0);
    });

    test('target kosong dihapus tanpa log', () async {
      final env = TestEnv();
      await env.savings.deleteGoal(goal(current: 0));
      expect(env.goalRepo.deletedId, 'g1');
      expect(env.goalRepo.deletedLog, isNull);
    });
  });

  test('watchGoals dan watchLogs memakai uid pengguna', () async {
    final env = TestEnv(goals: [goal()]);
    expect(await env.savings.watchGoals().first, hasLength(1));
    expect(await env.savings.watchLogs().first, isEmpty);
  });
}
