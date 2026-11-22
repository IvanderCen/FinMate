import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/notification_model.dart';

/// Koleksi `notifikasi`. Setiap dokumen punya field `user_id`.
class NotificationRepository {
  NotificationRepository({FirebaseFirestore? firestore})
      : _col = (firestore ?? FirebaseFirestore.instance).collection('notifikasi');

  final CollectionReference<Map<String, dynamic>> _col;

  Stream<List<NotificationModel>> watchNotifications(String uid) {
    return _col.where('user_id', isEqualTo: uid).snapshots().map((snap) {
      final list = snap.docs.map(NotificationModel.fromDoc).toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }

  /// Membuat notifikasi hanya bila ID tersebut belum ada, sehingga peringatan
  /// yang sama (misalnya budget 80% bulan ini) tidak muncul berulang.
  /// Mengembalikan true bila notifikasi baru dibuat.
  Future<bool> createIfAbsent(NotificationModel n) async {
    final ref = _col.doc(n.id);
    final snap = await ref.get();
    if (snap.exists) return false;
    await ref.set(n.toMap());
    return true;
  }
}
