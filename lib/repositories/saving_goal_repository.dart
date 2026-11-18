import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/saving_goal.dart';

/// Koleksi `saving_goal`. Setiap dokumen punya field `user_id`.
class SavingGoalRepository {
  SavingGoalRepository({FirebaseFirestore? firestore})
      : _col = (firestore ?? FirebaseFirestore.instance).collection('saving_goal');

  final CollectionReference<Map<String, dynamic>> _col;

  Stream<List<SavingGoal>> watchGoals(String uid) {
    return _col
        .where('user_id', isEqualTo: uid)
        .where('delete_at', isNull: true)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(SavingGoal.fromDoc).toList();
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return list;
    });
  }

  /// Semua target aktif (sekali ambil), untuk menghitung saldo tersedia.
  Future<List<SavingGoal>> getActive(String uid) async {
    final snap = await _col
        .where('user_id', isEqualTo: uid)
        .where('delete_at', isNull: true)
        .get();
    return snap.docs.map(SavingGoal.fromDoc).toList();
  }

  /// Membuat dokumen baru. ID dibuat lebih dulu di sisi aplikasi supaya
  /// bisa langsung dipakai tanpa menunggu konfirmasi server.
  String newId() => _col.doc().id;

  Future<void> set(SavingGoal goal) async {
    await _col.doc(goal.id).set(goal.toMap());
  }

  Future<void> update(String id, Map<String, dynamic> data) async {
    await _col.doc(id).update(data);
  }

  Future<void> softDelete(String id) async {
    final now = Timestamp.now();
    await _col.doc(id).update({'delete_at': now, 'update_at': now});
  }
}
