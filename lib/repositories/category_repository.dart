import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/category_model.dart';

/// Koleksi `kategori`. Setiap dokumen punya field `user_id`.
class CategoryRepository {
  CategoryRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('kategori');

  /// Dua filter kesetaraan (==) tidak butuh composite index.
  Query<Map<String, dynamic>> _activeOf(String uid) => _col
      .where('user_id', isEqualTo: uid)
      .where('delete_at', isNull: true);

  Stream<List<CategoryModel>> watchCategories(String uid) {
    return _activeOf(uid).snapshots().map(
          (snap) => snap.docs.map(CategoryModel.fromDoc).toList(),
        );
  }

  Future<bool> hasAny(String uid) async {
    final snap = await _col.where('user_id', isEqualTo: uid).limit(1).get();
    return snap.docs.isNotEmpty;
  }

  /// Menyimpan banyak kategori sekaligus (atomik) dengan ID yang ditentukan.
  Future<void> createMany(List<CategoryModel> categories) {
    final batch = _db.batch();
    for (final c in categories) {
      batch.set(_col.doc(c.id), c.toMap());
    }
    return batch.commit();
  }
}
