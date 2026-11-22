import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

/// Koleksi `users`, ID dokumen = UID Firebase Auth.
class UserRepository {
  UserRepository({FirebaseFirestore? firestore})
      : _col = (firestore ?? FirebaseFirestore.instance).collection('users');

  final CollectionReference<Map<String, dynamic>> _col;

  Future<void> createUser(AppUser user) => _col.doc(user.id).set(user.toMap());

  Stream<AppUser?> watchUser(String uid) {
    return _col.doc(uid).snapshots().map(
          (doc) => doc.exists ? AppUser.fromDoc(doc) : null,
        );
  }

  Future<AppUser?> getUser(String uid) async {
    final doc = await _col.doc(uid).get();
    return doc.exists ? AppUser.fromDoc(doc) : null;
  }

  /// Memperbarui sebagian field (merge), dokumen dibuat bila belum ada.
  Future<void> merge(String uid, Map<String, dynamic> data) {
    return _col.doc(uid).set(data, SetOptions(merge: true));
  }
}
