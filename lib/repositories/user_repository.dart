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
}
