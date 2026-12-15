import 'package:finmate/models/budget_model.dart';
import 'package:finmate/models/transaction_model.dart';
import 'package:finmate/services/budget_service.dart';
import 'package:finmate/services/category_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/env.dart';
import '../helpers/fakes.dart';

BudgetModel existing(String categoryId, int limit) => BudgetModel(
  id: BudgetModel.idFor(categoryId, '2026-10'),
  userId: 'u1',
  categoryId: categoryId,
  amountLimit: limit,
  periodMonth: '2026-10',
  createdAt: DateTime(2026, 10, 1),
);

void main() {
  final october = DateTime(2026, 10, 12);

  group('BudgetService.saveBudgets', () {
    late TestEnv env;
    late FakeBudgetRepository repo;
    late BudgetService service;

    setUp(() {
      env = TestEnv();
      repo = FakeBudgetRepository();
      service = BudgetService(repo: repo, auth: env.auth);
    });

    test('budget baru dibuat dengan id deterministik', () async {
      await service.saveBudgets(
        month: october,
        limits: {'c1': 300000},
        existing: const [],
      );
      final b = repo.upserts!.single;
      expect(b.id, 'c1_2026-10');
      expect(b.userId, 'u1');
      expect(b.amountLimit, 300000);
      expect(b.periodMonth, '2026-10');
      expect(repo.deleteIds, isEmpty);
    });

    test('limit <= 0 menghapus budget yang sudah ada', () async {
      await service.saveBudgets(
        month: october,
        limits: {'c1': 0},
        existing: [existing('c1', 100000)],
      );
      expect(repo.deleteIds, ['c1_2026-10']);
      expect(repo.upserts, isEmpty);
    });

    test('limit <= 0 tanpa budget lama tidak melakukan apa pun', () async {
      await service.saveBudgets(
        month: october,
        limits: {'c1': 0},
        existing: const [],
      );
      expect(repo.applyCount, 0);
    });

    test('nilai tidak berubah dilewati', () async {
      await service.saveBudgets(
        month: october,
        limits: {'c1': 100000},
        existing: [existing('c1', 100000)],
      );
      expect(repo.applyCount, 0);
    });

    test('mengubah nilai mempertahankan createdAt lama', () async {
      await service.saveBudgets(
        month: october,
        limits: {'c1': 150000},
        existing: [existing('c1', 100000)],
      );
      final b = repo.upserts!.single;
      expect(b.amountLimit, 150000);
      expect(b.createdAt, DateTime(2026, 10, 1));
      expect(b.updatedAt, isNotNull);
    });

    test('campuran: tambah, ubah, hapus dalam satu operasi', () async {
      await service.saveBudgets(
        month: october,
        limits: {'baru': 50000, 'ubah': 200000, 'hapus': 0, 'tetap': 70000},
        existing: [
          existing('ubah', 100000),
          existing('hapus', 90000),
          existing('tetap', 70000),
        ],
      );
      expect(repo.applyCount, 1);
      expect(repo.upserts!.map((b) => b.categoryId).toSet(), {'baru', 'ubah'});
      expect(repo.deleteIds, ['hapus_2026-10']);
    });
  });

  group('CategoryService.ensureDefaultCategories', () {
    test('tidak membuat apa pun bila kategori sudah ada', () async {
      final env = TestEnv();
      final repo = FakeCategoryRepository(hasData: true);
      await CategoryService(
        repo: repo,
        auth: env.auth,
      ).ensureDefaultCategories();
      expect(repo.createCount, 0);
    });

    test('membuat 11 kategori bawaan untuk pengguna baru', () async {
      final env = TestEnv();
      final repo = FakeCategoryRepository();
      await CategoryService(
        repo: repo,
        auth: env.auth,
      ).ensureDefaultCategories();

      final list = repo.created!;
      expect(list, hasLength(11));
      expect(list.where((c) => c.type == TransactionType.income), hasLength(5));
      expect(
        list.where((c) => c.type == TransactionType.expense),
        hasLength(6),
      );
      expect(list.every((c) => c.userId == 'u1'), isTrue);
      expect(list.every((c) => c.id.startsWith('u1_')), isTrue);
      expect(list.map((c) => c.id).toSet(), hasLength(11)); // unik
    });

    test('sifat bawaan: makanan = kebutuhan, belanja = keinginan', () async {
      final env = TestEnv();
      final repo = FakeCategoryRepository();
      await CategoryService(
        repo: repo,
        auth: env.auth,
      ).ensureDefaultCategories();

      final byId = {for (final c in repo.created!) c.id: c};
      expect(byId['u1_ex_makanan']!.defaultNature, TransactionNature.need);
      expect(byId['u1_ex_belanja']!.defaultNature, TransactionNature.want);
      expect(byId['u1_in_gaji']!.defaultNature, isNull);
    });
  });
}
