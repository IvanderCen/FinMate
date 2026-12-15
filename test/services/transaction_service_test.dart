import 'package:finmate/models/transaction_model.dart';
import 'package:finmate/services/transaction_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';
import '../helpers/env.dart';

/// Menguji jalur penolakan (validasi + aturan saldo), jalur berhasil
/// (ReminderService palsu disuntikkan), dan fungsi murni `summarize`.
void main() {
  final food = category();

  group('addTransaction - validasi', () {
    test('nominal harus > 0', () async {
      final env = TestEnv(initialBalance: 100000);
      await expectLater(
        env.transactionsService.addTransaction(
          type: TransactionType.expense,
          amount: 0,
          name: 'Kopi',
          category: food,
          time: DateTime(2026, 10, 1),
        ),
        throwsAppException('Nominal transaksi harus lebih dari 0.'),
      );
    });

    test('nama tidak boleh kosong', () async {
      final env = TestEnv(initialBalance: 100000);
      await expectLater(
        env.transactionsService.addTransaction(
          type: TransactionType.expense,
          amount: 1000,
          name: '   ',
          category: food,
          time: DateTime(2026, 10, 1),
        ),
        throwsAppException('Nama transaksi belum diisi.'),
      );
    });
  });

  group('addTransaction - aturan saldo', () {
    test('pengeluaran melebihi saldo ditolak', () async {
      final env = TestEnv(initialBalance: 50000);
      await expectLater(
        env.transactionsService.addTransaction(
          type: TransactionType.expense,
          amount: 60000,
          name: 'Sepatu',
          category: food,
          time: DateTime(2026, 10, 1),
        ),
        throwsAppException(
          'Saldo tidak cukup. Sisa saldo Rp 50.000, pengeluaran Rp 60.000.',
        ),
      );
      expect(env.txRepo.added, isEmpty);
    });

    test('saldo 0 memberi pesan khusus', () async {
      final env = TestEnv();
      await expectLater(
        env.transactionsService.addTransaction(
          type: TransactionType.expense,
          amount: 1000,
          name: 'Permen',
          category: food,
          time: DateTime(2026, 10, 1),
        ),
        throwsAppException(
          'Saldo kamu Rp 0, jadi pengeluaran belum bisa dicatat. '
          'Tambahkan pemasukan dulu.',
        ),
      );
    });

    test('uang yang ditabung ke target ikut mengurangi saldo', () async {
      final env = TestEnv(
        initialBalance: 100000,
        goals: [goal(current: 90000)],
      );
      await expectLater(
        env.transactionsService.addTransaction(
          type: TransactionType.expense,
          amount: 20000,
          name: 'Makan',
          category: food,
          time: DateTime(2026, 10, 1),
        ),
        throwsAppException(
          'Saldo tidak cukup. Sisa saldo Rp 10.000, pengeluaran Rp 20.000.',
        ),
      );
    });
  });

  group('updateTransaction - penolakan', () {
    test('validasi nominal dan nama', () async {
      final env = TestEnv(initialBalance: 100000);
      final old = tx(amount: 10000);
      await expectLater(
        env.transactionsService.updateTransaction(
          old,
          amount: 0,
          name: 'x',
          category: food,
          time: DateTime(2026, 10, 1),
        ),
        throwsAppException('Nominal transaksi harus lebih dari 0.'),
      );
      await expectLater(
        env.transactionsService.updateTransaction(
          old,
          amount: 5000,
          name: ' ',
          category: food,
          time: DateTime(2026, 10, 1),
        ),
        throwsAppException('Nama transaksi belum diisi.'),
      );
    });

    test('menaikkan pengeluaran melebihi saldo ditolak', () async {
      final old = tx(amount: 10000);
      final env = TestEnv(initialBalance: 30000, transactions: [old]);
      // saldo = 30.000 - 10.000 = 20.000; tambahan 50.000
      await expectLater(
        env.transactionsService.updateTransaction(
          old,
          amount: 60000,
          name: 'Makan',
          category: food,
          time: DateTime(2026, 10, 1),
        ),
        throwsAppException(
          'Saldo tidak cukup. Sisa saldo Rp 20.000, tambahan pengeluaran Rp 50.000.',
        ),
      );
      expect(env.txRepo.updates, isEmpty);
    });

    test('menurunkan pemasukan sampai saldo negatif ditolak', () async {
      final income = tx(id: 'in', type: TransactionType.income, amount: 100000);
      final env = TestEnv(
        transactions: [
          income,
          tx(id: 'out', amount: 50000),
        ],
      );
      // saldo = 100.000 - 50.000 = 50.000; turun 90.000
      await expectLater(
        env.transactionsService.updateTransaction(
          income,
          amount: 10000,
          name: 'Gaji',
          category: category(
            id: 'g',
            name: 'Gaji',
            type: TransactionType.income,
            nature: null,
          ),
          time: DateTime(2026, 10, 1),
        ),
        throwsAppException(
          'Nominal pemasukan tidak bisa diturunkan ke Rp 10.000 karena saldo '
          'akan menjadi negatif (saldo Rp 50.000).',
        ),
      );
    });
  });

  group('deleteTransaction - penolakan', () {
    test('menghapus pemasukan yang membuat saldo negatif ditolak', () async {
      final income = tx(id: 'in', type: TransactionType.income, amount: 100000);
      final env = TestEnv(
        transactions: [
          income,
          tx(id: 'out', amount: 50000),
        ],
      );
      await expectLater(
        env.transactionsService.deleteTransaction(income),
        throwsAppException(
          'Pemasukan ini tidak bisa dihapus karena saldo akan menjadi negatif '
          '(saldo Rp 50.000, pemasukan Rp 100.000). '
          'Hapus pengeluaran terkait terlebih dahulu.',
        ),
      );
      expect(env.txRepo.deleted, isEmpty);
    });
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  group('addTransaction - berhasil', () {
    test(
      'pengeluaran: sifat bawaan kategori dipakai, nama dan catatan dipangkas',
      () async {
        final env = TestEnv(initialBalance: 100000);
        await env.transactionsService.addTransaction(
          type: TransactionType.expense,
          amount: 25000,
          name: '  Makan siang ',
          category: food, // bawaan: kebutuhan
          time: DateTime(2026, 10, 2),
          note: '  warteg ',
        );

        final t = env.txRepo.added.single;
        expect(t.userId, 'u1');
        expect(t.categoryId, 'c1');
        expect(t.name, 'Makan siang');
        expect(t.note, 'warteg');
        expect(t.amount, 25000);
        expect(t.nature, TransactionNature.need);
        expect(t.createdAt, DateTime(2026, 10, 2));
      },
    );

    test(
      'sifat yang dipilih pengguna mengalahkan sifat bawaan kategori',
      () async {
        final env = TestEnv(initialBalance: 100000);
        await env.transactionsService.addTransaction(
          type: TransactionType.expense,
          amount: 5000,
          name: 'Boba',
          category: food,
          time: DateTime(2026, 10, 2),
          nature: TransactionNature.want,
        );
        expect(env.txRepo.added.single.nature, TransactionNature.want);
      },
    );

    test('catatan kosong disimpan sebagai null', () async {
      final env = TestEnv(initialBalance: 100000);
      await env.transactionsService.addTransaction(
        type: TransactionType.expense,
        amount: 5000,
        name: 'Air',
        category: food,
        time: DateTime(2026, 10, 2),
        note: '   ',
      );
      expect(env.txRepo.added.single.note, isNull);
    });

    test('pemasukan: tanpa cek saldo dan tanpa sifat', () async {
      final env = TestEnv(); // saldo 0
      await env.transactionsService.addTransaction(
        type: TransactionType.income,
        amount: 3000000,
        name: 'Gaji',
        category: category(
          id: 'g',
          name: 'Gaji',
          type: TransactionType.income,
          nature: null,
        ),
        time: DateTime(2026, 10, 1),
        nature: TransactionNature.want, // harus diabaikan
      );
      final t = env.txRepo.added.single;
      expect(t.type, TransactionType.income);
      expect(t.nature, isNull);
      expect(env.notifications.budgetCalls, isEmpty);
    });

    test('pengeluaran memicu cek budget; pengingat disinkronkan', () async {
      final env = TestEnv(initialBalance: 100000);
      await env.transactionsService.addTransaction(
        type: TransactionType.expense,
        amount: 5000,
        name: 'Air',
        category: food,
        time: DateTime(2026, 10, 2),
      );
      await settle();

      expect(env.notifications.budgetCalls.single['categoryId'], 'c1');
      expect(env.notifications.budgetCalls.single['categoryName'], 'Makanan');
      expect(env.reminder.syncCount, 1);
    });

    test('pengeluaran tepat sebesar saldo diperbolehkan', () async {
      final env = TestEnv(initialBalance: 50000);
      await env.transactionsService.addTransaction(
        type: TransactionType.expense,
        amount: 50000,
        name: 'Habis',
        category: food,
        time: DateTime(2026, 10, 2),
      );
      expect(env.txRepo.added, hasLength(1));
    });
  });

  group('updateTransaction - berhasil', () {
    test('menyimpan field yang diubah saja', () async {
      final old = tx(id: 'tx9', amount: 10000);
      final env = TestEnv(initialBalance: 100000, transactions: [old]);
      await env.transactionsService.updateTransaction(
        old,
        amount: 15000,
        name: ' Makan malam ',
        category: food,
        time: DateTime(2026, 10, 5),
        nature: TransactionNature.want,
      );

      final data = env.txRepo.updates['tx9']!;
      expect(data['amount'], 15000);
      expect(data['name'], 'Makan malam');
      expect(data['nature'], 'want');
      expect(data['kategori_id'], 'c1');
      expect(data.containsKey('user_id'), isFalse);
      expect(data.containsKey('type'), isFalse);
      expect(env.reminder.syncCount, 1);
    });

    test('menaikkan pengeluaran memicu cek budget, menurunkan tidak', () async {
      final old = tx(id: 'tx9', amount: 10000);
      final env = TestEnv(initialBalance: 100000, transactions: [old]);

      await env.transactionsService.updateTransaction(
        old,
        amount: 5000,
        name: 'x',
        category: food,
        time: DateTime(2026, 10, 5),
      );
      await settle();
      expect(env.notifications.budgetCalls, isEmpty);

      await env.transactionsService.updateTransaction(
        old,
        amount: 20000,
        name: 'x',
        category: food,
        time: DateTime(2026, 10, 5),
      );
      await settle();
      expect(env.notifications.budgetCalls, hasLength(1));
    });

    test('mengganti kategori memicu cek budget', () async {
      final old = tx(id: 'tx9', amount: 10000, categoryId: 'lama');
      final env = TestEnv(initialBalance: 100000, transactions: [old]);
      await env.transactionsService.updateTransaction(
        old,
        amount: 10000,
        name: 'x',
        category: food,
        time: DateTime(2026, 10, 5),
      );
      await settle();
      expect(env.notifications.budgetCalls.single['categoryId'], 'c1');
    });

    test('pemasukan boleh dinaikkan dan nature tetap null', () async {
      final income = tx(id: 'in', type: TransactionType.income, amount: 1000);
      final env = TestEnv(transactions: [income]);
      await env.transactionsService.updateTransaction(
        income,
        amount: 5000,
        name: 'Gaji',
        category: category(id: 'g', type: TransactionType.income, nature: null),
        time: DateTime(2026, 10, 1),
      );
      expect(env.txRepo.updates['in']!['amount'], 5000);
      expect(env.txRepo.updates['in']!['nature'], isNull);
    });
  });

  group('deleteTransaction - berhasil', () {
    test('menghapus pengeluaran (soft delete) dan sinkron pengingat', () async {
      final expense = tx(id: 'ex', amount: 20000);
      final env = TestEnv(initialBalance: 50000, transactions: [expense]);
      await env.transactionsService.deleteTransaction(expense);
      expect(env.txRepo.deleted, ['ex']);
      expect(env.reminder.syncCount, 1);
    });

    test('pemasukan boleh dihapus selama saldo tetap >= 0', () async {
      final income = tx(id: 'in', type: TransactionType.income, amount: 40000);
      final env = TestEnv(initialBalance: 10000, transactions: [income]);
      await env.transactionsService.deleteTransaction(income);
      expect(env.txRepo.deleted, ['in']);
    });
  });

  group('summarize', () {
    test('list kosong: saldo = saldo awal - tabungan', () {
      final s = TransactionService.summarize(
        const [],
        initialBalance: 300000,
        savedInGoals: 100000,
      );
      expect(s.balance, 200000);
      expect(s.monthIncome, 0);
      expect(s.monthExpense, 0);
    });

    test('hanya transaksi bulan berjalan masuk ringkasan bulanan', () {
      final now = DateTime.now();
      final s = TransactionService.summarize([
        tx(type: TransactionType.income, amount: 1000000, at: now),
        tx(id: '2', amount: 200000, at: now),
        tx(id: '3', amount: 50000, at: DateTime(2000, 1, 1)),
      ]);
      expect(s.monthIncome, 1000000);
      expect(s.monthExpense, 200000);
      // saldo menghitung semua transaksi
      expect(s.balance, 1000000 - 200000 - 50000);
    });
  });
}
