// Uji lapisan repositories terhadap Firestore palsu (fake_cloud_firestore).
// Membutuhkan dev_dependency: fake_cloud_firestore.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:finmate/models/app_user.dart';
import 'package:finmate/models/budget_model.dart';
import 'package:finmate/models/category_model.dart';
import 'package:finmate/models/notification_model.dart';
import 'package:finmate/models/saving_log.dart';
import 'package:finmate/models/transaction_model.dart';
import 'package:finmate/repositories/budget_repository.dart';
import 'package:finmate/repositories/category_repository.dart';
import 'package:finmate/repositories/notification_repository.dart';
import 'package:finmate/repositories/saving_goal_repository.dart';
import 'package:finmate/repositories/transaction_repository.dart';
import 'package:finmate/repositories/user_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/builders.dart';

void main() {
  late FakeFirebaseFirestore db;

  setUp(() => db = FakeFirebaseFirestore());

  group('UserRepository', () {
    late UserRepository repo;
    setUp(() => repo = UserRepository(firestore: db));

    final user = AppUser(
      id: 'u1',
      name: 'Tester',
      email: 't@mail.com',
      initialBalance: 5000,
      createdAt: DateTime(2026),
    );

    test('createUser lalu getUser mengembalikan data yang sama', () async {
      await repo.createUser(user);
      final got = await repo.getUser('u1');
      expect(got?.name, 'Tester');
      expect(got?.initialBalance, 5000);
    });

    test('getUser untuk uid yang tidak ada -> null', () async {
      expect(await repo.getUser('tidak-ada'), isNull);
    });

    test('watchUser mengeluarkan null lalu data setelah dibuat', () async {
      final events = <AppUser?>[];
      final sub = repo.watchUser('u1').listen(events.add);
      await Future<void>.delayed(Duration.zero);
      await repo.createUser(user);
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(events.first, isNull);
      expect(events.last?.email, 't@mail.com');
    });

    test(
      'merge memperbarui sebagian field tanpa menghapus yang lain',
      () async {
        await repo.createUser(user);
        await repo.merge('u1', {'initial_balance': 9000});
        final got = await repo.getUser('u1');
        expect(got?.initialBalance, 9000);
        expect(got?.name, 'Tester');
      },
    );

    test('merge membuat dokumen bila belum ada', () async {
      await repo.merge('baru', {'name': 'Baru'});
      final snap = await db.collection('users').doc('baru').get();
      expect(snap.exists, isTrue);
    });

    test(
      'touchLastActive mengisi last_active_at pada dokumen yang ada',
      () async {
        await repo.createUser(user);
        await repo.touchLastActive('u1', jeda: Duration.zero);
        final snap = await db.collection('users').doc('u1').get();
        expect(snap.data()!.containsKey('last_active_at'), isTrue);
      },
    );

    test('touchLastActive tidak membuat dokumen baru', () async {
      await repo.touchLastActive('hantu', jeda: Duration.zero);
      final snap = await db.collection('users').doc('hantu').get();
      expect(snap.exists, isFalse);
    });

    test('touchLastActive dibatasi jeda untuk uid yang sama', () async {
      await repo.createUser(user.copyIdForTest('throttle'));
      await repo.touchLastActive('throttle', jeda: Duration.zero);
      await db.collection('users').doc('throttle').update({
        'last_active_at': FieldValue.delete(),
      });

      // masih dalam jeda 5 menit -> tidak menulis lagi
      await repo.touchLastActive('throttle');
      final snap = await db.collection('users').doc('throttle').get();
      expect(snap.data()!.containsKey('last_active_at'), isFalse);
    });
  });

  group('TransactionRepository', () {
    late TransactionRepository repo;
    setUp(() => repo = TransactionRepository(firestore: db));

    test(
      'add + getActive hanya mengembalikan milik uid dan belum dihapus',
      () async {
        await repo.add(tx(name: 'A'));
        await repo.add(tx(name: 'B'));
        await db.collection('transaksi').add({
          ...tx(name: 'milik orang lain').toMap(),
          'user_id': 'u2',
        });

        final list = await repo.getActive('u1');
        expect(list.map((t) => t.name), unorderedEquals(['A', 'B']));
      },
    );

    test('softDelete menyembunyikan transaksi dari getActive', () async {
      await repo.add(tx(name: 'A'));
      final id = (await repo.getActive('u1')).single.id;

      await repo.softDelete(id);

      expect(await repo.getActive('u1'), isEmpty);
      final doc = await db.collection('transaksi').doc(id).get();
      expect(doc.exists, isTrue, reason: 'soft delete: dokumen tetap ada');
      expect(doc.data()!['delete_at'], isNotNull);
    });

    test('update mengubah field tertentu', () async {
      await repo.add(tx(amount: 1000));
      final id = (await repo.getActive('u1')).single.id;

      await repo.update(id, {'amount': 2500});

      expect((await repo.getActive('u1')).single.amount, 2500);
    });

    test('watchTransactions terurut dari yang terbaru', () async {
      await repo.add(tx(name: 'lama', at: DateTime(2026, 1, 1)));
      await repo.add(tx(name: 'baru', at: DateTime(2026, 6, 1)));
      await repo.add(tx(name: 'tengah', at: DateTime(2026, 3, 1)));

      final list = await repo.watchTransactions('u1').first;
      expect(list.map((t) => t.name), ['baru', 'tengah', 'lama']);
    });

    test(
      'sumExpenseInMonth: hanya pengeluaran kategori & bulan terkait',
      () async {
        await repo.add(tx(amount: 10000, at: DateTime(2026, 10, 5)));
        await repo.add(tx(amount: 5000, at: DateTime(2026, 10, 20)));
        await repo.add(tx(amount: 7000, at: DateTime(2026, 9, 30)));
        await repo.add(
          tx(amount: 9999, categoryId: 'lain', at: DateTime(2026, 10, 5)),
        );
        await repo.add(
          tx(
            type: TransactionType.income,
            amount: 50000,
            at: DateTime(2026, 10, 5),
          ),
        );

        final total = await repo.sumExpenseInMonth(
          'u1',
          'c1',
          DateTime(2026, 10),
        );
        expect(total, 15000);
      },
    );

    test('sumExpenseInMonth tanpa data -> 0', () async {
      expect(await repo.sumExpenseInMonth('u1', 'c1', DateTime(2026, 10)), 0);
    });
  });

  group('SavingGoalRepository', () {
    late SavingGoalRepository repo;
    setUp(() => repo = SavingGoalRepository(firestore: db));

    SavingLog log0(String goalId) => SavingLog(
      id: '',
      userId: 'u1',
      goalId: goalId,
      goalTitle: 'Laptop',
      kind: SavingLogKind.deposit,
      amount: 1000,
      savedAfter: 1000,
      createdAt: DateTime(2026, 10, 1),
    );

    test('newId menghasilkan ID unik non-kosong', () {
      final a = repo.newId();
      final b = repo.newId();
      expect(a, isNotEmpty);
      expect(a, isNot(b));
    });

    test('set + getActive', () async {
      await repo.set(goal(id: 'g1', title: 'Laptop'));
      final list = await repo.getActive('u1');
      expect(list.single.title, 'Laptop');
    });

    test('update mengubah dokumen', () async {
      await repo.set(goal(id: 'g1', current: 0));
      await repo.update('g1', {'current_amount': 300});
      expect((await repo.getActive('u1')).single.currentAmount, 300);
    });

    test('setWithLog menulis target sekaligus riwayatnya', () async {
      await repo.setWithLog(goal(id: 'g1', current: 1000), log0('g1'));

      expect((await repo.getActive('u1')).single.id, 'g1');
      final logs = await repo.watchLogs('u1').first;
      expect(logs.single.goalId, 'g1');
    });

    test('setWithLog tanpa log hanya menulis target', () async {
      await repo.setWithLog(goal(id: 'g1'), null);
      expect(await repo.watchLogs('u1').first, isEmpty);
      expect(await repo.getActive('u1'), hasLength(1));
    });

    test('updateWithLog memperbarui target dan menambah riwayat', () async {
      await repo.set(goal(id: 'g1', current: 0));
      await repo.updateWithLog('g1', {'current_amount': 1000}, log0('g1'));

      expect((await repo.getActive('u1')).single.currentAmount, 1000);
      expect(await repo.watchLogs('u1').first, hasLength(1));
    });

    test(
      'softDeleteWithLog menyembunyikan target dan mencatat riwayat',
      () async {
        await repo.set(goal(id: 'g1', current: 500));
        await repo.softDeleteWithLog('g1', log0('g1'));

        expect(await repo.getActive('u1'), isEmpty);
        expect(await repo.watchLogs('u1').first, hasLength(1));
      },
    );

    test('softDelete tanpa log', () async {
      await repo.set(goal(id: 'g1'));
      await repo.softDelete('g1');
      expect(await repo.getActive('u1'), isEmpty);
    });

    test('watchGoals terurut menurut waktu dibuat (terlama dulu)', () async {
      await repo.set(goal(id: 'b', createdAt: DateTime(2026, 5, 1)));
      await repo.set(goal(id: 'a', createdAt: DateTime(2026, 2, 1)));

      final list = await repo.watchGoals('u1').first;
      expect(list.map((g) => g.id), ['a', 'b']);
    });
  });

  group('BudgetRepository', () {
    late BudgetRepository repo;
    setUp(() => repo = BudgetRepository(firestore: db));

    BudgetModel budget(String cat, String period, int limit) => BudgetModel(
      id: BudgetModel.idFor(cat, period),
      userId: 'u1',
      categoryId: cat,
      amountLimit: limit,
      periodMonth: period,
      createdAt: DateTime(2026, 10, 1),
    );

    test('applyChanges menyimpan budget baru', () async {
      await repo.applyChanges(
        upserts: [budget('c1', '2026-10', 100000)],
        deleteIds: const [],
      );
      final got = await repo.findBudget('u1', 'c1', '2026-10');
      expect(got?.amountLimit, 100000);
    });

    test('applyChanges dengan ID yang sama memperbarui (merge)', () async {
      await repo.applyChanges(
        upserts: [budget('c1', '2026-10', 100000)],
        deleteIds: const [],
      );
      await repo.applyChanges(
        upserts: [budget('c1', '2026-10', 250000)],
        deleteIds: const [],
      );
      final snap = await db.collection('budget').get();
      expect(snap.docs, hasLength(1));
      expect(snap.docs.single.data()['amount_limit'], 250000);
    });

    test('deleteIds melakukan soft delete', () async {
      final b = budget('c1', '2026-10', 100000);
      await repo.applyChanges(upserts: [b], deleteIds: const []);
      await repo.applyChanges(upserts: const [], deleteIds: [b.id]);

      expect(await repo.findBudget('u1', 'c1', '2026-10'), isNull);
      expect((await db.collection('budget').doc(b.id).get()).exists, isTrue);
    });

    test('findBudget null bila belum diatur', () async {
      expect(await repo.findBudget('u1', 'c1', '2026-10'), isNull);
    });

    test('watchBudgets menyaring per bulan', () async {
      await repo.applyChanges(
        upserts: [
          budget('c1', '2026-10', 1),
          budget('c2', '2026-10', 2),
          budget('c1', '2026-11', 3),
        ],
        deleteIds: const [],
      );
      final list = await repo.watchBudgets('u1', '2026-10').first;
      expect(list.map((b) => b.categoryId), unorderedEquals(['c1', 'c2']));
    });
  });

  group('CategoryRepository', () {
    late CategoryRepository repo;
    setUp(() => repo = CategoryRepository(firestore: db));

    test('hasAny false saat kosong, true setelah createMany', () async {
      expect(await repo.hasAny('u1'), isFalse);
      await repo.createMany([category(id: 'c1'), category(id: 'c2')]);
      expect(await repo.hasAny('u1'), isTrue);
    });

    test('createMany menyimpan semua dengan ID yang ditentukan', () async {
      await repo.createMany([
        category(id: 'c1', name: 'Makanan'),
        category(id: 'c2', name: 'Transport'),
      ]);
      final list = await repo.watchCategories('u1').first;
      expect(list.map((c) => c.id), unorderedEquals(['c1', 'c2']));
    });

    test('watchCategories mengabaikan kategori yang sudah dihapus', () async {
      await repo.createMany([
        category(id: 'c1'),
        CategoryModel(
          id: 'c2',
          userId: 'u1',
          name: 'Dihapus',
          type: TransactionType.expense,
          createdAt: DateTime(2026),
          deletedAt: DateTime(2026, 2),
        ),
      ]);
      final list = await repo.watchCategories('u1').first;
      expect(list.map((c) => c.id), ['c1']);
    });

    test('data milik uid lain tidak ikut', () async {
      await repo.createMany([category(id: 'c1')]);
      expect(await repo.hasAny('u2'), isFalse);
      expect(await repo.watchCategories('u2').first, isEmpty);
    });
  });

  group('NotificationRepository', () {
    late NotificationRepository repo;
    setUp(() => repo = NotificationRepository(firestore: db));

    NotificationModel notif(String id, DateTime date) => NotificationModel(
      id: id,
      userId: 'u1',
      title: 'Judul $id',
      message: 'Pesan',
      type: NotificationType.budget,
      date: date,
    );

    test('createIfAbsent: pertama true, kedua (ID sama) false', () async {
      expect(
        await repo.createIfAbsent(notif('n1', DateTime(2026, 10, 1))),
        isTrue,
      );
      expect(
        await repo.createIfAbsent(notif('n1', DateTime(2026, 10, 2))),
        isFalse,
      );
      final snap = await db.collection('notifikasi').get();
      expect(snap.docs, hasLength(1));
    });

    test('watchNotifications terurut dari yang terbaru', () async {
      await repo.createIfAbsent(notif('a', DateTime(2026, 1, 1)));
      await repo.createIfAbsent(notif('b', DateTime(2026, 5, 1)));
      final list = await repo.watchNotifications('u1').first;
      expect(list.map((n) => n.id), ['b', 'a']);
    });

    test('hanya notifikasi milik uid yang tampil', () async {
      await repo.createIfAbsent(notif('a', DateTime(2026, 1, 1)));
      expect(await repo.watchNotifications('u2').first, isEmpty);
    });
  });
}

extension on AppUser {
  AppUser copyIdForTest(String newId) => AppUser(
    id: newId,
    name: name,
    email: email,
    initialBalance: initialBalance,
    createdAt: createdAt,
  );
}
