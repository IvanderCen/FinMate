import '../models/budget_model.dart';
import '../repositories/budget_repository.dart';
import 'auth_service.dart';

class BudgetService {
  BudgetService({BudgetRepository? repo, AuthService? auth})
    : _repo = repo ?? BudgetRepository(),
      _auth = auth ?? AuthService();

  final BudgetRepository _repo;
  final AuthService _auth;

  static const _writeTimeout = Duration(seconds: 8);

  Stream<List<BudgetModel>> watchBudgets(DateTime month) {
    return _repo.watchBudgets(_auth.uid, BudgetModel.periodOf(month));
  }

  /// [limits]: ID kategori -> batas (Rp). Nilai <= 0 berarti budget dihapus.
  /// [existing]: budget yang sudah ada pada bulan tersebut.
  Future<void> saveBudgets({
    required DateTime month,
    required Map<String, int> limits,
    required List<BudgetModel> existing,
  }) async {
    final uid = _auth.uid;
    final period = BudgetModel.periodOf(month);
    final now = DateTime.now();

    final upserts = <BudgetModel>[];
    final deleteIds = <String>[];

    limits.forEach((categoryId, amount) {
      BudgetModel? old;
      for (final b in existing) {
        if (b.categoryId == categoryId) old = b;
      }

      if (amount <= 0) {
        if (old != null) deleteIds.add(old.id);
        return;
      }
      if (old != null && old.amountLimit == amount) return; // tidak berubah

      upserts.add(
        BudgetModel(
          id: BudgetModel.idFor(categoryId, period),
          userId: uid,
          categoryId: categoryId,
          amountLimit: amount,
          periodMonth: period,
          createdAt: old?.createdAt ?? now,
          updatedAt: now,
        ),
      );
    });

    if (upserts.isEmpty && deleteIds.isEmpty) return;

    await _repo
        .applyChanges(upserts: upserts, deleteIds: deleteIds)
        .timeout(_writeTimeout, onTimeout: () {});
  }
}
