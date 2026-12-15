import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/budget_model.dart';

/// Koleksi `budget`. Setiap dokumen punya field `user_id`.
class BudgetRepository {
  BudgetRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('budget');

  /// Tiga filter kesetaraan (==) tidak butuh composite index.
  Stream<List<BudgetModel>> watchBudgets(String uid, String periodMonth) {
    return _col
        .where('user_id', isEqualTo: uid)
        .where('period_month', isEqualTo: periodMonth)
        .where('delete_at', isNull: true)
        .snapshots()
        .map((snap) => snap.docs.map(BudgetModel.fromDoc).toList());
  }

  /// Budget satu kategori pada satu bulan (null bila belum diatur).
  Future<BudgetModel?> findBudget(
    String uid,
    String categoryId,
    String periodMonth,
  ) async {
    final snap = await _col
        .where('user_id', isEqualTo: uid)
        .where('kategori_id', isEqualTo: categoryId)
        .where('period_month', isEqualTo: periodMonth)
        .where('delete_at', isNull: true)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return BudgetModel.fromDoc(snap.docs.first);
  }

  /// Menyimpan beberapa perubahan sekaligus (atomik):
  /// [upserts] dibuat/diperbarui, [deleteIds] di-soft-delete.
  Future<void> applyChanges({
    required List<BudgetModel> upserts,
    required List<String> deleteIds,
  }) {
    final batch = _db.batch();
    for (final b in upserts) {
      batch.set(_col.doc(b.id), b.toMap(), SetOptions(merge: true));
    }
    final now = Timestamp.now();
    for (final id in deleteIds) {
      batch.update(_col.doc(id), {'delete_at': now, 'update_at': now});
    }
    return batch.commit();
  }
}
