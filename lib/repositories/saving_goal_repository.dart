import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/saving_goal.dart';
import '../models/saving_log.dart';

class SavingGoalRepository {
  SavingGoalRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  late final CollectionReference<Map<String, dynamic>> _col = _db.collection(
    'saving_goal',
  );
  late final CollectionReference<Map<String, dynamic>> _logCol = _db.collection(
    'riwayat_tabungan',
  );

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

  Stream<List<SavingLog>> watchLogs(String uid) {
    return _logCol.where('user_id', isEqualTo: uid).snapshots().map((snap) {
      final list = snap.docs.map(SavingLog.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> setWithLog(SavingGoal goal, SavingLog? log) {
    final batch = _db.batch();
    batch.set(_col.doc(goal.id), goal.toMap());
    if (log != null) batch.set(_logCol.doc(), log.toMap());
    return batch.commit();
  }

  Future<void> updateWithLog(
    String id,
    Map<String, dynamic> data,
    SavingLog? log,
  ) {
    final batch = _db.batch();
    batch.update(_col.doc(id), data);
    if (log != null) batch.set(_logCol.doc(), log.toMap());
    return batch.commit();
  }

  Future<void> softDeleteWithLog(String id, SavingLog? log) {
    final now = Timestamp.now();
    final batch = _db.batch();
    batch.update(_col.doc(id), {'delete_at': now, 'update_at': now});
    if (log != null) batch.set(_logCol.doc(), log.toMap());
    return batch.commit();
  }

  Future<void> softDelete(String id) async {
    final now = Timestamp.now();
    await _col.doc(id).update({'delete_at': now, 'update_at': now});
  }
}
