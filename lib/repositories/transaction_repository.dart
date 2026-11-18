import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/transaction_model.dart';

/// Koleksi `transaksi`. Setiap dokumen punya field `user_id`.
class TransactionRepository {
  TransactionRepository({FirebaseFirestore? firestore})
      : _col = (firestore ?? FirebaseFirestore.instance).collection('transaksi');

  final CollectionReference<Map<String, dynamic>> _col;

  /// GET data (real-time). Hanya transaksi milik user yang belum dihapus.
  /// Pengurutan dilakukan di sisi aplikasi supaya tidak perlu composite index.
  Stream<List<TransactionModel>> watchTransactions(String uid) {
    return _col
        .where('user_id', isEqualTo: uid)
        .where('delete_at', isNull: true)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(TransactionModel.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// TAMBAH data. ID dokumen dibuat otomatis oleh Firestore.
  Future<void> add(TransactionModel tx) => _col.add(tx.toMap());

  /// HAPUS data (soft delete): mengisi `delete_at`, dokumen tetap ada.
  Future<void> softDelete(String id) {
    final now = Timestamp.now();
    return _col.doc(id).update({'delete_at': now, 'update_at': now});
  }
}
